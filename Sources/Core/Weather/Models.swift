import Foundation

// MARK: - Saved Location (multi-city support)

struct SavedLocation: Identifiable, Codable, Equatable {
    let id: UUID
    let name: String
    let latitude: Double
    let longitude: Double

    private static let defaultsKey = "WeatherOverlay.savedLocations"

    static func loadAll() -> [SavedLocation] {
        guard let data = UserDefaults.standard.data(forKey: defaultsKey) else { return [] }
        return (try? JSONDecoder().decode([SavedLocation].self, from: data)) ?? []
    }

    static func saveAll(_ locations: [SavedLocation]) {
        let defaults = UserDefaults.standard
        if let data = try? JSONEncoder().encode(locations) {
            defaults.set(data, forKey: defaultsKey)
        }
    }
}

// MARK: - JSON Structures for Decoding

struct GeoResponse: Codable {
    let latitude: Double
    let longitude: Double
    let city: String?
}

struct FreeGeoResponse: Codable {
    let latitude: Double
    let longitude: Double
    let cityName: String?
}

/// A city search result: the location to save, and a longer title for telling same-named cities apart.
struct CityMatch: Equatable {
    let location: SavedLocation
    let pickerTitle: String
}

struct GeocodingResponse: Codable {
    let results: [Result]?
    struct Result: Codable {
        let name: String
        let latitude: Double
        let longitude: Double
        let country: String?
        let admin1: String?
    }
}

struct WeatherResponse: Codable {
    let current: CurrentWeather
    let hourly: HourlyWeather
    let utc_offset_seconds: Int?
    let timezone: String?

    struct CurrentWeather: Codable {
        let temperature_2m: Double
        let weather_code: Int
        let is_day: Int
        let wind_speed_10m: Double?
        let wind_direction_10m: Double?
    }

    struct HourlyWeather: Codable {
        let time: [String]
        let temperature_2m: [Double]
        let weather_code: [Int]
        let precipitation: [Double]?
    }
}

// MARK: - Air Quality

struct AirQualityResponse: Codable {
    let current: CurrentAirQuality

    struct CurrentAirQuality: Codable {
        let europeanAqi: Double?

        enum CodingKeys: String, CodingKey {
            case europeanAqi = "european_aqi"
        }
    }
}

enum AQICategory: String, CaseIterable {
    case good
    case fair
    case moderate
    case poor
    case veryPoor
    case extremelyPoor

    var label: String {
        switch self {
        case .good: return "Good"
        case .fair: return "Fair"
        case .moderate: return "Moderate"
        case .poor: return "Poor"
        case .veryPoor: return "Very Poor"
        case .extremelyPoor: return "Extremely Poor"
        }
    }

    static func from(europeanAqi: Double) -> AQICategory {
        switch europeanAqi {
        case ..<20:  return .good
        case ..<40:  return .fair
        case ..<60:  return .moderate
        case ..<80:  return .poor
        case ..<100: return .veryPoor
        default:     return .extremelyPoor
        }
    }
}

import SwiftUI

func getTemperatureColor(_ tempC: Double) -> Color {
    let temp = tempC
    if temp < 0 {
        return Color(red: 0.0, green: 0.8, blue: 1.0)
    } else if temp < 15 {
        return Color(red: 0.2, green: 0.6, blue: 0.9)
    } else if temp < 22 {
        return Color(red: 0.3, green: 0.8, blue: 0.5)
    } else if temp < 30 {
        return Color(red: 0.95, green: 0.7, blue: 0.1)
    } else {
        return Color(red: 0.9, green: 0.2, blue: 0.1)
    }
}

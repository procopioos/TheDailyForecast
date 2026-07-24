import SwiftUI

struct WeatherBackground: View {
    let condition: WeatherCondition
    let isDaytime: Bool

    var body: some View {
        ZStack {
            ProceduralSky(condition: condition, isDaytime: isDaytime)
            SkyParticles(condition: condition, isDaytime: isDaytime)
        }
        .ignoresSafeArea()
    }
}

#Preview {
    WeatherBackground(condition: .sunny, isDaytime: true)
        .frame(width: 800, height: 600)
}

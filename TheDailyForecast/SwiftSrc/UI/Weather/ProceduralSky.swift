import SwiftUI

struct ProceduralSky: View {
    let condition: WeatherCondition
    let isDaytime: Bool

    private let stars = StarField(count: 120)

    var body: some View {
        TimelineView(.animation) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate

            Canvas { ctx, size in
                drawSkyGradient(in: &ctx, size: size)
            }
            .overlay {
                switch condition {
                case .sunny where isDaytime:
                    sunGlow
                case .sunny:
                    moonView
                default:
                    EmptyView()
                }
            }
            .overlay {
                if !isDaytime {
                    starsView(time: time)
                }
            }
            .overlay {
                cloudLayers(time: time)
            }
        }
    }

    // MARK: - Sky Gradients

    private func drawSkyGradient(in ctx: inout GraphicsContext, size: CGSize) {
        let gradient = Gradient(colors: skyColors)
        let shading = GraphicsContext.Shading.linearGradient(
            gradient,
            startPoint: CGPoint(x: 0, y: 0),
            endPoint: CGPoint(x: 0, y: size.height)
        )
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: shading)
    }

    private var skyColors: [Color] {
        isDaytime ? condition.theme.skyColors : condition.theme.nightSkyColors
    }

    // MARK: - Sun

    private var sunGlow: some View {
        GeometryReader { geo in
            let cx = geo.size.width * 0.78
            let cy = geo.size.height * 0.22
            let size = min(geo.size.width, geo.size.height) * 0.5

            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                .white,
                                .white.opacity(0.9),
                                Color(red: 1, green: 0.95, blue: 0.7).opacity(0.6),
                                Color(red: 1, green: 0.85, blue: 0.4).opacity(0.2),
                                .clear,
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: size * 0.5
                        )
                    )
                    .frame(width: size * 0.12, height: size * 0.12)
                    .position(x: cx, y: cy)

                ForEach(0 ..< 4) { i in
                    let raySize = size * (0.3 + Double(i) * 0.15)
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color(red: 1, green: 0.95, blue: 0.7).opacity(0.15),
                                    .clear,
                                ],
                                center: .center,
                                startRadius: 0,
                                endRadius: raySize * 0.5
                            )
                        )
                        .frame(width: raySize, height: raySize)
                        .position(x: cx, y: cy)
                }
            }
            .allowsHitTesting(false)
        }
    }

    // MARK: - Moon

    private var moonView: some View {
        GeometryReader { geo in
            let cx = geo.size.width * 0.75
            let cy = geo.size.height * 0.18
            let moonSize = min(geo.size.width, geo.size.height) * 0.08

            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                .white,
                                Color(red: 0.9, green: 0.92, blue: 0.98),
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: moonSize * 0.5
                        )
                    )
                    .frame(width: moonSize, height: moonSize)
                    .position(x: cx, y: cy)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(red: 0.85, green: 0.88, blue: 0.95).opacity(0.3),
                                .clear,
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: moonSize * 2
                        )
                    )
                    .frame(width: moonSize * 4, height: moonSize * 4)
                    .position(x: cx, y: cy)
            }
            .allowsHitTesting(false)
        }
    }

    // MARK: - Stars

    private func starsView(time: TimeInterval) -> some View {
        GeometryReader { _ in
            Canvas { ctx, size in
                for star in stars.points {
                    let twinkle = sin(time * star.speed + star.phase) * 0.3 + 0.7
                    let opacity = star.brightness * twinkle
                    let rect = CGRect(
                        x: star.x * size.width - star.size / 2,
                        y: star.y * size.height - star.size / 2,
                        width: star.size,
                        height: star.size
                    )
                    ctx.opacity = opacity
                    ctx.fill(
                        Path(ellipseIn: rect),
                        with: .color(.white)
                    )
                }
            }
        }
        .allowsHitTesting(false)
    }

    // MARK: - Clouds

    @ViewBuilder
    private func cloudLayers(time: TimeInterval) -> some View {
        switch condition {
        case .sunny where isDaytime:
            sparseClouds(time: time, opacity: 0.6)
        case .sunny:
            EmptyView()
        case .cloudy where isDaytime:
            denseClouds(time: time, opacity: 0.85, yOffset: -0.1)
        case .cloudy:
            denseClouds(time: time, opacity: 0.75, yOffset: -0.1)
        case .drizzle where isDaytime:
            denseClouds(time: time, opacity: 0.85, yOffset: 0.05)
        case .drizzle:
            denseClouds(time: time, opacity: 0.8, yOffset: 0.05)
        case .rainy where isDaytime:
            denseClouds(time: time, opacity: 0.95, yOffset: 0.05)
        case .rainy:
            denseClouds(time: time, opacity: 0.9, yOffset: 0.05)
        case .snowy where isDaytime:
            sparseClouds(time: time, opacity: 0.7)
        case .snowy:
            sparseClouds(time: time, opacity: 0.5)
        case .stormy:
            stormClouds(time: time, opacity: 0.95)
        }
    }

    private func sparseClouds(time: TimeInterval, opacity: Double) -> some View {
        GeometryReader { geo in
            let drift = (time * 2).truncatingRemainder(dividingBy: Double(geo.size.width + 400)) - 200

            ZStack {
                cloudShape(width: 180, height: 60)
                    .fill(.white.opacity(opacity * 0.7))
                    .blur(radius: 8)
                    .position(x: CGFloat(drift + 100), y: geo.size.height * 0.25)

                cloudShape(width: 140, height: 45)
                    .fill(.white.opacity(opacity * 0.5))
                    .blur(radius: 10)
                    .position(x: CGFloat(drift + 500), y: geo.size.height * 0.35)

                cloudShape(width: 200, height: 55)
                    .fill(.white.opacity(opacity * 0.6))
                    .blur(radius: 12)
                    .position(x: CGFloat(drift + 800), y: geo.size.height * 0.18)
            }
            .allowsHitTesting(false)
        }
    }

    private func denseClouds(time: TimeInterval, opacity: Double, yOffset: CGFloat) -> some View {
        GeometryReader { geo in
            let drift = (time * 1.5).truncatingRemainder(dividingBy: Double(geo.size.width + 600)) - 300
            let totalWidth = geo.size.width + 600

            ZStack {
                ForEach(0 ..< 8, id: \.self) { i in
                    let iVal = CGFloat(i)
                    let xPos = CGFloat(drift) + iVal * geo.size.width * 0.25
                    let yPos = geo.size.height * (0.15 + yOffset) + CGFloat(i % 3) * geo.size.height * 0.08
                    let cloudWidth = 160 + CGFloat(i % 3) * 40
                    let cloudHeight = 50 + CGFloat(i % 2) * 15
                    let fillOpacity = opacity * (0.5 + Double(i % 3) * 0.15)

                    cloudShape(width: cloudWidth, height: cloudHeight)
                        .fill(.white.opacity(fillOpacity))
                        .blur(radius: 10)
                        .position(x: xPos.truncatingRemainder(dividingBy: totalWidth) + 300, y: yPos)
                }
            }
            .allowsHitTesting(false)
        }
    }

    private func stormClouds(time: TimeInterval, opacity: Double) -> some View {
        GeometryReader { geo in
            let drift = (time * 0.8).truncatingRemainder(dividingBy: Double(geo.size.width + 600)) - 300
            let totalWidth = geo.size.width + 600

            ZStack {
                ForEach(0 ..< 10, id: \.self) { i in
                    let iVal = CGFloat(i)
                    let xPos = CGFloat(drift) + iVal * geo.size.width * 0.2
                    let yPos = geo.size.height * 0.1 + CGFloat(i % 4) * geo.size.height * 0.06
                    let cloudWidth = 200 + CGFloat(i % 3) * 60
                    let cloudHeight = 65 + CGFloat(i % 2) * 20
                    let fillOpacity = opacity * (0.6 + Double(i % 3) * 0.1)

                    cloudShape(width: cloudWidth, height: cloudHeight)
                        .fill(conditionDarkColor.opacity(fillOpacity))
                        .blur(radius: 12)
                        .position(x: xPos.truncatingRemainder(dividingBy: totalWidth) + 300, y: yPos)
                }
            }
            .allowsHitTesting(false)
        }
    }

    private var conditionDarkColor: Color {
        condition.theme.conditionDarkColor
    }

    private func cloudShape(width: CGFloat, height: CGFloat) -> CloudShape {
        CloudShape(width: width, height: height)
    }
}

// MARK: - Cloud Shape

private struct CloudShape: Shape {
    let width: CGFloat
    let height: CGFloat

    func path(in rect: CGRect) -> Path {
        let w = width
        let h = height
        let cx = rect.midX
        let cy = rect.midY

        var path = Path()

        path.addEllipse(in: CGRect(
            x: cx - w * 0.28, y: cy - h * 0.35,
            width: w * 0.45, height: h * 0.65
        ))
        path.addEllipse(in: CGRect(
            x: cx + w * 0.02, y: cy - h * 0.5,
            width: w * 0.35, height: h * 0.7
        ))
        path.addEllipse(in: CGRect(
            x: cx - w * 0.35, y: cy - h * 0.15,
            width: w * 0.5, height: h * 0.5
        ))
        path.addEllipse(in: CGRect(
            x: cx + w * 0.15, y: cy - h * 0.2,
            width: w * 0.4, height: h * 0.55
        ))
        path.addEllipse(in: CGRect(
            x: cx - w * 0.15, y: cy - h * 0.05,
            width: w * 0.55, height: h * 0.4
        ))

        return path
    }
}

// MARK: - Star Field

private struct StarField {
    struct Star {
        let x: Double
        let y: Double
        let size: CGFloat
        let brightness: Double
        let speed: Double
        let phase: Double
    }

    let points: [Star]

    init(count: Int) {
        var rng = SeededRandomNumberGenerator(seed: 42)
        points = (0 ..< count).map { _ in
            Star(
                x: Double.random(in: 0 ... 1, using: &rng),
                y: Double.random(in: 0 ... 0.7, using: &rng),
                size: CGFloat.random(in: 1 ... 3, using: &rng),
                brightness: Double.random(in: 0.3 ... 1.0, using: &rng),
                speed: Double.random(in: 1.5 ... 3.5, using: &rng),
                phase: Double.random(in: 0 ... (.pi * 2), using: &rng)
            )
        }
    }
}

#Preview {
    ProceduralSky(condition: .sunny, isDaytime: true)
        .frame(width: 800, height: 600)
}

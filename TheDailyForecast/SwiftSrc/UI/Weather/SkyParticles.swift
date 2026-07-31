import SwiftUI

struct SkyParticles: View {
    let condition: WeatherCondition
    let isDaytime: Bool

    private let rainSystem = ParticleSystem(count: 350)
    private let rainBackSystem = ParticleSystem(count: 100)
    private let snowSystem = ParticleSystem(count: 100)
    private let fogSystem = ParticleSystem(count: 15)

    @State private var lightningFlash = false
    @State private var lightningOpacity: Double = 0
    @State private var lightningStrike = false

    var body: some View {
        TimelineView(.animation) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate

            Canvas { ctx, size in
                switch condition {
                case .rainy:
                    drawRain(in: &ctx, size: size, time: time, system: rainBackSystem, opacity: 0.2, speed: 400, angleMultiplier: 1.2, widthMultiplier: 1.5, lengthMultiplier: 1.4)
                    drawRain(in: &ctx, size: size, time: time, system: rainSystem, opacity: 0.6, speed: 600, angleMultiplier: 1.0, widthMultiplier: 1.0, lengthMultiplier: 1.0)
                    drawSplashes(in: &ctx, size: size, time: time)
                case .drizzle:
                    drawRain(in: &ctx, size: size, time: time, system: rainBackSystem, opacity: 0.15, speed: 350, angleMultiplier: 1.2, widthMultiplier: 1.4, lengthMultiplier: 1.2)
                    drawRain(in: &ctx, size: size, time: time, system: rainSystem, opacity: 0.4, speed: 500, angleMultiplier: 1.0, widthMultiplier: 1.0, lengthMultiplier: 1.0)
                    drawSplashes(in: &ctx, size: size, time: time)
                case .snowy:
                    drawSnow(in: &ctx, size: size, time: time)
                case .stormy:
                    drawRain(in: &ctx, size: size, time: time, system: rainBackSystem, opacity: 0.25, speed: 500, angleMultiplier: 1.3, widthMultiplier: 1.8, lengthMultiplier: 1.6)
                    drawRain(in: &ctx, size: size, time: time, system: rainSystem, opacity: 0.7, speed: 750, angleMultiplier: 1.0, widthMultiplier: 1.0, lengthMultiplier: 1.0)
                    drawSplashes(in: &ctx, size: size, time: time)
                default:
                    break
                }
            }
            .overlay {
                switch condition {
                case .rainy, .stormy, .drizzle:
                    fogOverlay(time: time)
                default:
                    EmptyView()
                }
            }
            .overlay {
                if case .sunny = condition, isDaytime {
                    sunRays(time: time)
                }
            }
            .overlay {
                if case .stormy = condition {
                    lightningView
                }
            }
        }
        .onAppear {
            if case .stormy = condition {
                startLightningLoop()
            }
        }
        .onChange(of: condition) { _, newCondition in
            if case .stormy = newCondition {
                startLightningLoop()
            } else {
                lightningOpacity = 0
            }
        }
        .allowsHitTesting(false)
    }

    // MARK: - Rain

    private func drawRain(
        in ctx: inout GraphicsContext,
        size: CGSize,
        time: TimeInterval,
        system: ParticleSystem,
        opacity: Double,
        speed: Double,
        angleMultiplier: Double,
        widthMultiplier: Double,
        lengthMultiplier: Double
    ) {
        let angle = 0.15 * angleMultiplier

        for particle in system.particles {
            let t = time * speed * particle.speed + particle.phase
            let rawY = t.truncatingRemainder(dividingBy: Double(size.height + 40))
            let y = CGFloat(rawY - 20)
            let x = CGFloat(particle.x) * size.width + y * CGFloat(angle)

            let dropLength = CGFloat((12 + particle.size * 8) * lengthMultiplier)
            let dropWidth = CGFloat((1 + particle.brightness * 0.5) * widthMultiplier)

            let start = CGPoint(x: x, y: y)
            let end = CGPoint(x: x - dropWidth * 2, y: y + dropLength)

            var path = Path()
            path.move(to: start)
            path.addLine(to: end)

            ctx.opacity = Double(particle.brightness) * opacity
            ctx.stroke(path, with: .color(.white), lineWidth: dropWidth)
        }
    }

    // MARK: - Splashes

    private func drawSplashes(in ctx: inout GraphicsContext, size: CGSize, time: TimeInterval) {
        let groundY = size.height * 0.88
        let splashCount = 12
        let cycleDuration = 0.8

        for i in 0 ..< splashCount {
            var rng = SeededRandomNumberGenerator(seed: UInt64(700 + i))
            let xBase = Double.random(in: 0.05 ... 0.95, using: &rng)
            let phase = Double.random(in: 0 ... cycleDuration, using: &rng)
            let yVariation = Double.random(in: -20 ... 10, using: &rng)

            let t = (time.truncatingRemainder(dividingBy: cycleDuration) + phase)
                .truncatingRemainder(dividingBy: cycleDuration)
            let progress = t / cycleDuration

            let splashY = groundY + CGFloat(yVariation)
            let x = CGFloat(xBase) * size.width

            let maxRadius = CGFloat(4 + Double(i % 3) * 2)
            let radius = maxRadius * CGFloat(progress)

            let fadeOut = 1.0 - progress

            ctx.opacity = fadeOut * 0.35
            ctx.stroke(
                Path(ellipseIn: CGRect(
                    x: x - radius,
                    y: splashY - radius * 0.4,
                    width: radius * 2,
                    height: radius * 0.8
                )),
                with: .color(.white),
                lineWidth: CGFloat(0.8 * (1.0 - progress))
            )

            if progress < 0.3 {
                let dropProgress = progress / 0.3
                let dropH = CGFloat(3 * (1.0 - dropProgress))
                let dropW: CGFloat = 1.2
                ctx.opacity = (1.0 - dropProgress) * 0.5
                ctx.fill(
                    Path(ellipseIn: CGRect(
                        x: x - dropW / 2,
                        y: splashY - dropH - 4,
                        width: dropW,
                        height: dropH
                    )),
                    with: .color(.white)
                )
            }
        }
    }

    // MARK: - Snow

    private func drawSnow(in ctx: inout GraphicsContext, size: CGSize, time: TimeInterval) {
        for particle in snowSystem.particles {
            let t = time * particle.speed * 0.5
            let rawY = (t + particle.phase * 200).truncatingRemainder(dividingBy: Double(size.height + 40))
            let y = CGFloat(rawY - 20)
            let wobbleX = sin(t * particle.speed * 1.5 + particle.phase) * 15
            let x = CGFloat(particle.x) * size.width + wobbleX

            let radius = CGFloat(1.5 + particle.size * 2.5)

            let rect = CGRect(
                x: x - radius / 2,
                y: y - radius / 2,
                width: radius,
                height: radius
            )

            ctx.opacity = Double(particle.brightness) * 0.8
            ctx.fill(Path(ellipseIn: rect), with: .color(.white))
        }
    }

    // MARK: - Fog / Mist

    private func fogOverlay(time: TimeInterval) -> some View {
        GeometryReader { geo in
            ZStack {
                ForEach(0 ..< 10, id: \.self) { i in
                    let drift = (time * (6 + Double(i) * 2.5)).truncatingRemainder(dividingBy: Double(geo.size.width + 600)) - 300
                    let y = geo.size.height * (0.25 + Double(i % 5) * 0.14)
                    let w = CGFloat(280 + (i % 3) * 120)
                    let h = CGFloat(90 + (i % 2) * 35)
                    let fogColor = condition.theme.fogColor
                    let baseOpacity = condition.theme.fogBaseOpacity

                    Ellipse()
                        .fill(fogColor.opacity(baseOpacity))
                        .frame(width: w, height: h)
                        .blur(radius: 30)
                        .position(x: CGFloat(drift + 300), y: y)
                }
            }
            .allowsHitTesting(false)
        }
    }

    // MARK: - Sun Rays

    private func sunRays(time: TimeInterval) -> some View {
        GeometryReader { geo in
            let cx = geo.size.width * 0.78
            let cy = geo.size.height * 0.22
            let rotation = time * 0.02

            Canvas { ctx, size in
                let rayCount = 8
                let maxLength = max(size.width, size.height) * 1.2

                for i in 0 ..< rayCount {
                    let angle = (Double(i) / Double(rayCount)) * .pi * 2 + rotation
                    let wobble = sin(time * 0.5 + Double(i) * 0.8) * 0.03
                    let finalAngle = angle + wobble

                    let startRadius: CGFloat = 30
                    let endRadius = maxLength

                    let start = CGPoint(
                        x: cx + cos(CGFloat(finalAngle)) * startRadius,
                        y: cy + sin(CGFloat(finalAngle)) * startRadius
                    )
                    let end = CGPoint(
                        x: cx + cos(CGFloat(finalAngle)) * endRadius,
                        y: cy + sin(CGFloat(finalAngle)) * endRadius
                    )

                    let spread = CGFloat(0.015 + sin(time * 0.3 + Double(i)) * 0.005)

                    var path = Path()
                    let perpX = -sin(CGFloat(finalAngle))
                    let perpY = cos(CGFloat(finalAngle))

                    path.move(to: start)
                    path.addLine(to: CGPoint(
                        x: end.x + perpX * spread * endRadius,
                        y: end.y + perpY * spread * endRadius
                    ))
                    path.addLine(to: CGPoint(
                        x: end.x - perpX * spread * endRadius,
                        y: end.y - perpY * spread * endRadius
                    ))
                    path.closeSubpath()

                    ctx.opacity = 0.04
                    ctx.fill(path, with: .color(.white))
                }
            }
        }
        .allowsHitTesting(false)
    }

    // MARK: - Lightning

    private var lightningView: some View {
        ZStack {
            Color.white
                .opacity(lightningOpacity * 0.15)
                .ignoresSafeArea()

            if lightningStrike {
                GeometryReader { _ in
                    Canvas { ctx, size in
                        drawLightningBolt(
                            in: &ctx,
                            from: CGPoint(x: size.width * 0.5, y: 0),
                            to: CGPoint(x: size.width * 0.45, y: size.height * 0.6),
                            size: size
                        )
                    }
                    .opacity(lightningOpacity)
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func drawLightningBolt(
        in ctx: inout GraphicsContext,
        from start: CGPoint,
        to end: CGPoint,
        size: CGSize,
        depth: Int = 0
    ) {
        guard depth < 4 else { return }

        let segments = 6 + depth * 2
        let dx = end.x - start.x
        let dy = end.y - start.y

        var points = [start]
        for i in 1 ..< segments {
            let t = CGFloat(i) / CGFloat(segments)
            let jitter = CGFloat.random(in: -30 ... 30) / CGFloat(depth + 1)
            let point = CGPoint(
                x: start.x + dx * t + jitter,
                y: start.y + dy * t
            )
            points.append(point)
        }
        points.append(end)

        var path = Path()
        path.move(to: points[0])
        for i in 1 ..< points.count {
            path.addLine(to: points[i])
        }

        ctx.stroke(path, with: .color(.white), lineWidth: CGFloat(2.0 - Double(depth) * 0.4))

        if let branchIndex = points.indices.randomElement(),
           branchIndex > 0, branchIndex < points.count - 1
        {
            let branchStart = points[branchIndex]
            let branchEnd = CGPoint(
                x: branchStart.x + CGFloat.random(in: -80 ... 80),
                y: branchStart.y + CGFloat.random(in: 30 ... 80)
            )
            drawLightningBolt(
                in: &ctx,
                from: branchStart,
                to: branchEnd,
                size: size,
                depth: depth + 1
            )
        }
    }

    private func startLightningLoop() {
        lightningOpacity = 0
        lightningStrike = false
        scheduleNextLightning()
    }

    private func scheduleNextLightning() {
        let delay = Double.random(in: 2 ... 6)
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [self] in
            guard condition == .stormy else { return }
            triggerLightning()
        }
    }

    private func triggerLightning() {
        withAnimation(.easeOut(duration: 0.05)) {
            lightningOpacity = 1
            lightningStrike = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [self] in
            withAnimation(.easeIn(duration: 0.15)) {
                lightningOpacity = 0
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [self] in
            lightningStrike = false
            if Bool.random(), condition == .stormy {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [self] in
                    triggerLightning()
                }
            } else {
                scheduleNextLightning()
            }
        }
    }
}

// MARK: - Particle System

private struct ParticleSystem {
    struct Particle {
        let x: Double
        let speed: Double
        let size: Double
        let brightness: Double
        let phase: Double
    }

    let particles: [Particle]

    init(count: Int) {
        var rng = SeededRandomNumberGenerator(seed: 123)
        particles = (0 ..< count).map { _ in
            Particle(
                x: Double.random(in: 0 ... 1, using: &rng),
                speed: Double.random(in: 0.6 ... 1.4, using: &rng),
                size: Double.random(in: 0 ... 1, using: &rng),
                brightness: Double.random(in: 0.4 ... 1.0, using: &rng),
                phase: Double.random(in: 0 ... 1000, using: &rng)
            )
        }
    }
}

#Preview {
    SkyParticles(condition: .rainy, isDaytime: true)
        .frame(width: 800, height: 600)
        .background(.blue)
}

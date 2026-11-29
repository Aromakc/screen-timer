import SwiftUI

/// App mark: a sun partway along its arc above a horizon. Mirrors
/// `Assets/screen-timer-logo.svg`, with coordinates expressed as fractions of the side length.
struct LogoMarkView: View {
    private static let sky = Color(red: 0.95, green: 0.64, blue: 0.36)
    private static let moon = Color(red: 0.96, green: 0.95, blue: 0.92)

    var body: some View {
        Canvas { context, size in
            let side = min(size.width, size.height)
            func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * side, y: y * side) }
            func circle(_ center: CGPoint, _ radius: CGFloat) -> Path {
                Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
            }

            let bounds = CGRect(x: 0, y: 0, width: side, height: side)
            let tile = Path(roundedRect: bounds, cornerRadius: side * 0.2245, style: .continuous)
            context.clip(to: tile)

            let horizonY = 0.68 * side
            let arcCenter = point(0.5, 0.68)
            let arcRadius = 0.303 * side
            let sun = point(0.638, 0.409)
            // Angle of the sun on the arc, measured in screen coordinates.
            let sunAngle = Angle(radians: atan2(sun.y - arcCenter.y, sun.x - arcCenter.x))

            // Night sky with a warm glow rising from the horizon.
            context.fill(tile, with: .linearGradient(
                Gradient(colors: [Color(red: 0.10, green: 0.125, blue: 0.19), Color(red: 0.035, green: 0.045, blue: 0.063)]),
                startPoint: .zero,
                endPoint: CGPoint(x: 0, y: side)
            ))
            context.fill(tile, with: .radialGradient(
                Gradient(colors: [Self.sky.opacity(0.38), Self.sky.opacity(0)]),
                center: point(0.5, 0.704),
                startRadius: 0,
                endRadius: 0.51 * side
            ))

            for (x, y, radius, opacity) in [(0.204, 0.221, 0.006, 0.55), (0.330, 0.138, 0.004, 0.35), (0.801, 0.184, 0.0055, 0.45), (0.874, 0.330, 0.0036, 0.3)] {
                context.fill(circle(point(x, y), radius * side), with: .color(Self.moon.opacity(opacity)))
            }

            // Remaining path as dots, travelled path as a solid trail.
            var remaining = Path()
            remaining.addArc(center: arcCenter, radius: arcRadius, startAngle: sunAngle, endAngle: .degrees(0), clockwise: false)
            context.stroke(remaining, with: .color(Self.moon.opacity(0.32)), style: StrokeStyle(
                lineWidth: 0.0146 * side, lineCap: .round, dash: [0.0001, 0.0364 * side]
            ))

            var trail = Path()
            trail.addArc(center: arcCenter, radius: arcRadius, startAngle: .degrees(180), endAngle: sunAngle, clockwise: false)
            context.stroke(trail, with: .linearGradient(
                Gradient(colors: [Self.sky.opacity(0.05), Self.sky]),
                startPoint: point(0.197, 0.68),
                endPoint: sun
            ), style: StrokeStyle(lineWidth: 0.0316 * side, lineCap: .round))

            // Ground, horizon line and reflections.
            context.fill(Path(CGRect(x: 0, y: horizonY, width: side, height: side - horizonY)), with: .color(.black.opacity(0.45)))
            context.fill(
                Path(roundedRect: CGRect(x: 0.109 * side, y: horizonY - 0.0085 * side, width: 0.782 * side, height: 0.017 * side), cornerRadius: 0.0085 * side),
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: Self.moon.opacity(0), location: 0),
                        .init(color: Self.moon.opacity(0.85), location: 0.5),
                        .init(color: Self.moon.opacity(0), location: 1)
                    ]),
                    startPoint: point(0.109, 0.68),
                    endPoint: point(0.891, 0.68)
                )
            )
            context.fill(Path(roundedRect: CGRect(x: 0.590 * side, y: 0.733 * side, width: 0.097 * side, height: 0.0146 * side), cornerRadius: 0.0073 * side), with: .color(Self.sky.opacity(0.45)))
            context.fill(Path(roundedRect: CGRect(x: 0.612 * side, y: 0.779 * side, width: 0.053 * side, height: 0.012 * side), cornerRadius: 0.006 * side), with: .color(Self.sky.opacity(0.25)))

            // Sun with halo.
            context.fill(circle(sun, 0.158 * side), with: .radialGradient(
                Gradient(colors: [Self.sky.opacity(0.65), Self.sky.opacity(0)]),
                center: sun,
                startRadius: 0,
                endRadius: 0.158 * side
            ))
            context.fill(circle(sun, 0.0607 * side), with: .radialGradient(
                Gradient(stops: [
                    .init(color: Color(red: 1, green: 0.97, blue: 0.93), location: 0),
                    .init(color: Color(red: 0.96, green: 0.75, blue: 0.48), location: 0.55),
                    .init(color: Color(red: 0.92, green: 0.54, blue: 0.27), location: 1)
                ]),
                center: point(0.621, 0.392),
                startRadius: 0,
                endRadius: 0.07 * side
            ))
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

import SwiftUI

struct LogoMarkView: View {
    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            let center = CGPoint(x: width / 2, y: height * 0.45)
            let sunRadius = min(width, height) * 0.095

            ZStack {
                RoundedRectangle(cornerRadius: width * 0.2, style: .continuous)
                    .fill(.white.opacity(0.06))

                EyeOutlineShape()
                    .stroke(.white.opacity(0.92), style: StrokeStyle(lineWidth: width * 0.05, lineCap: .round, lineJoin: .round))
                    .padding(.horizontal, width * 0.13)
                    .padding(.vertical, height * 0.24)

                Circle()
                    .fill(.white.opacity(0.86))
                    .frame(width: sunRadius * 2, height: sunRadius * 2)
                    .position(center)

                DistantLandscapeShape()
                    .fill(.white.opacity(0.38))
                    .frame(width: width * 0.58, height: height * 0.21)
                    .offset(y: height * 0.1)

                ForegroundLandscapeShape()
                    .fill(.white.opacity(0.16))
                    .frame(width: width * 0.49, height: height * 0.18)
                    .offset(x: width * 0.08, y: height * 0.18)
            }
            .clipShape(RoundedRectangle(cornerRadius: width * 0.2, style: .continuous))
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

private struct EyeOutlineShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.midY),
            control: CGPoint(x: rect.midX, y: rect.minY)
        )
        path.addQuadCurve(
            to: CGPoint(x: rect.minX, y: rect.midY),
            control: CGPoint(x: rect.midX, y: rect.maxY)
        )
        path.closeSubpath()
        return path
    }
}

private struct DistantLandscapeShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - rect.height * 0.2))
        path.addCurve(
            to: CGPoint(x: rect.midX, y: rect.maxY - rect.height * 0.42),
            control1: CGPoint(x: rect.width * 0.18, y: rect.height * 0.32),
            control2: CGPoint(x: rect.width * 0.34, y: rect.height * 0.04)
        )
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: rect.maxY - rect.height * 0.18),
            control1: CGPoint(x: rect.width * 0.66, y: rect.height * 0.72),
            control2: CGPoint(x: rect.width * 0.82, y: rect.height * 0.2)
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

private struct ForegroundLandscapeShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - rect.height * 0.18))
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: rect.maxY - rect.height * 0.16),
            control1: CGPoint(x: rect.width * 0.22, y: rect.height * 0.72),
            control2: CGPoint(x: rect.width * 0.68, y: rect.height * 0.02)
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

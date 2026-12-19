import SwiftUI

struct ColorSelectorView: View {
    private static let previewHeight: CGFloat = 32
    private static let fieldHeight: CGFloat = 134
    private static let hueBarHeight: CGFloat = 14
    private static let cornerRadius: CGFloat = 8
    private static let reticleSize: CGFloat = 14
    private static let hueThumbSize: CGFloat = 16

    let color: PickedColor
    let hsb: HSBComponents
    let onSaturationBrightnessChange: (Double, Double) -> Void
    let onHueChange: (Double) -> Void

    var body: some View {
        VStack(spacing: 10) {
            RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
                .fill(color.swiftUIColor)
                .frame(height: Self.previewHeight)
                .overlay(
                    RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.14), lineWidth: 1)
                )

            saturationBrightnessField
            hueSlider
        }
    }

    private var saturationBrightnessField: some View {
        GeometryReader { proxy in
            let width = max(proxy.size.width, 1)
            let height = max(proxy.size.height, 1)
            let xPosition = CGFloat(hsb.saturation) * width
            let yPosition = CGFloat(1.0 - hsb.brightness) * height

            ZStack {
                Color(hue: hsb.hue, saturation: 1.0, brightness: 1.0)

                LinearGradient(
                    colors: [.white, .white.opacity(0)],
                    startPoint: .leading,
                    endPoint: .trailing
                )

                LinearGradient(
                    colors: [.clear, .black],
                    startPoint: .top,
                    endPoint: .bottom
                )

                Circle()
                    .fill(color.swiftUIColor)
                    .frame(width: Self.reticleSize, height: Self.reticleSize)
                    .overlay(
                        Circle()
                            .strokeBorder(Color.white, lineWidth: 2)
                    )
                    .overlay(
                        Circle()
                            .strokeBorder(Color.black.opacity(0.35), lineWidth: 0.75)
                    )
                    .shadow(color: .black.opacity(0.35), radius: 2, y: 1)
                    .position(x: xPosition, y: yPosition)
            }
            .clipShape(RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.14), lineWidth: 1)
            )
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let saturation = Double(min(max(value.location.x / width, 0), 1))
                        let brightness = Double(min(max(1.0 - (value.location.y / height), 0), 1))
                        onSaturationBrightnessChange(saturation, brightness)
                    }
            )
        }
        .frame(height: Self.fieldHeight)
    }

    private var hueSlider: some View {
        GeometryReader { proxy in
            let width = max(proxy.size.width, 1)
            let thumbX = min(
                max(CGFloat(hsb.hue) * width, Self.hueThumbSize / 2),
                width - Self.hueThumbSize / 2
            )

            ZStack {
                LinearGradient(
                    colors: [
                        Color(hue: 0.0 / 6.0, saturation: 1, brightness: 1),
                        Color(hue: 1.0 / 6.0, saturation: 1, brightness: 1),
                        Color(hue: 2.0 / 6.0, saturation: 1, brightness: 1),
                        Color(hue: 3.0 / 6.0, saturation: 1, brightness: 1),
                        Color(hue: 4.0 / 6.0, saturation: 1, brightness: 1),
                        Color(hue: 5.0 / 6.0, saturation: 1, brightness: 1),
                        Color(hue: 1.0, saturation: 1, brightness: 1),
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .strokeBorder(Color.primary.opacity(0.14), lineWidth: 1)
                )

                Circle()
                    .fill(Color(hue: hsb.hue, saturation: 1, brightness: 1))
                    .frame(width: Self.hueThumbSize, height: Self.hueThumbSize)
                    .overlay(
                        Circle()
                            .strokeBorder(Color.white, lineWidth: 2)
                    )
                    .shadow(color: .black.opacity(0.35), radius: 2, y: 1)
                    .position(x: thumbX, y: Self.hueBarHeight / 2)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let hue = Double(min(max(value.location.x / width, 0), 1))
                        onHueChange(hue)
                    }
            )
        }
        .frame(height: Self.hueBarHeight)
    }
}

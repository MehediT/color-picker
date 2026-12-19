import SwiftUI

struct ColorMenuView: View {
    static let panelWidth: CGFloat = 392
    static let panelHeight: CGFloat = 228

    private static let leftColumnWidth: CGFloat = 160
    private static let swatchSize: CGFloat = 22
    private static let swatchColumns = Array(repeating: GridItem(.fixed(swatchSize), spacing: 7), count: 6)

    @ObservedObject var store: ColorPickerStore
    let onPickColor: () -> Void
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ColorSelectorView(
                color: store.currentColor,
                hsb: store.hsb,
                onSaturationBrightnessChange: { saturation, brightness in
                    store.updateSaturationAndBrightness(saturation: saturation, brightness: brightness)
                },
                onHueChange: { hue in
                    store.updateHue(hue)
                }
            )
            .frame(width: Self.leftColumnWidth)

            VStack(alignment: .leading, spacing: 10) {
                headerRow
                copyRow(
                    label: "HEX",
                    value: store.currentColor.hexString,
                    isCopied: store.copiedFormat == .hex,
                    action: { store.copy(.hex) }
                )
                copyRow(
                    label: "RGB",
                    value: store.currentColor.rgbString,
                    isCopied: store.copiedFormat == .rgb,
                    action: { store.copy(.rgb) }
                )
                recentColorsSection
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .padding(14)
        .frame(width: Self.panelWidth, height: Self.panelHeight)
        .background(VisualEffectBackground(material: .hudWindow, blendingMode: .behindWindow))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
        )
    }

    private var headerRow: some View {
        HStack(spacing: 6) {
            ZStack(alignment: .leading) {
                WindowDragHandle()
                Text("Color Picker")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.secondary)
                    .allowsHitTesting(false)
            }
            .frame(height: 22)

            Button(action: onPickColor) {
                Image(systemName: "eyedropper")
                    .font(.system(size: 12, weight: .medium))
                    .frame(width: 24, height: 22)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .background(Color.primary.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .help("Pick a color from screen")

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(.secondary)
                    .frame(width: 22, height: 22)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .background(Color.primary.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .help("Close")
        }
    }

    private func copyRow(
        label: String,
        value: String,
        isCopied: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Text(label)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(.secondary)
                    .frame(width: 26, alignment: .leading)

                Text(value)
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Spacer(minLength: 4)

                Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(isCopied ? .green : .secondary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isCopied ? Color.green.opacity(0.14) : Color.primary.opacity(0.07))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(
                        isCopied ? Color.green.opacity(0.45) : Color.primary.opacity(0.08),
                        lineWidth: 1
                    )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Click to copy \(label)")
    }

    private var recentColorsSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            if store.history.isEmpty {
                Text("No previous colors")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 4)
            } else {
                LazyVGrid(columns: Self.swatchColumns, alignment: .leading, spacing: 7) {
                    ForEach(store.history) { recentColor in
                        let isSelected = recentColor.hexString == store.currentColor.hexString
                        Button {
                            store.selectFromHistory(recentColor)
                        } label: {
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(recentColor.swiftUIColor)
                                .frame(width: Self.swatchSize, height: Self.swatchSize)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .strokeBorder(
                                            isSelected ? Color.white : Color.primary.opacity(0.16),
                                            lineWidth: isSelected ? 2 : 1
                                        )
                                )
                                .shadow(color: isSelected ? .black.opacity(0.35) : .clear, radius: 2)
                        }
                        .buttonStyle(.plain)
                        .help(recentColor.hexString)
                    }
                }
            }
        }
        .padding(.top, 2)
    }
}

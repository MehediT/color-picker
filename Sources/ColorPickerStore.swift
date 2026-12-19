import Combine
import Foundation

@MainActor
final class ColorPickerStore: ObservableObject {
    private static let maxHistoryCount = 12
    private static let copiedFeedbackDurationNs: UInt64 = 1_400_000_000

    @Published private(set) var currentColor: PickedColor
    @Published private(set) var hsb: HSBComponents
    @Published private(set) var history: [PickedColor]
    @Published private(set) var copiedFormat: CopyFormat?

    private let clipboard: ClipboardWriting
    private let historyStore: ColorHistoryPersisting
    private var feedbackTask: Task<Void, Never>?

    init(
        clipboard: ClipboardWriting = SystemClipboard(),
        historyStore: ColorHistoryPersisting = UserDefaultsColorHistory()
    ) {
        self.clipboard = clipboard
        self.historyStore = historyStore

        let savedHistory = historyStore.load()
        self.history = savedHistory

        let initialColor = savedHistory.first ?? .defaultColor
        self.currentColor = initialColor
        self.hsb = initialColor.hsbComponents
    }

    func recordPickedColor(_ color: PickedColor) {
        currentColor = color
        hsb = color.hsbComponents

        var updatedHistory = history.filter { $0.hexString != color.hexString }
        updatedHistory.insert(color, at: 0)
        if updatedHistory.count > Self.maxHistoryCount {
            updatedHistory = Array(updatedHistory.prefix(Self.maxHistoryCount))
        }
        history = updatedHistory
        historyStore.save(updatedHistory)

        copy(.hex)
    }

    func selectFromHistory(_ color: PickedColor) {
        currentColor = color
        hsb = color.hsbComponents
        copy(.hex)
    }

    func updateSaturationAndBrightness(saturation: Double, brightness: Double) {
        // Keep current hue intact so dragging to grayscale or black does not reset the hue slider.
        let updatedHSB = HSBComponents.clamped(
            hue: hsb.hue,
            saturation: saturation,
            brightness: brightness
        )
        hsb = updatedHSB
        currentColor = PickedColor(hsb: updatedHSB)
    }

    func updateHue(_ hue: Double) {
        let updatedHSB = HSBComponents.clamped(
            hue: hue,
            saturation: hsb.saturation,
            brightness: hsb.brightness
        )
        hsb = updatedHSB
        currentColor = PickedColor(hsb: updatedHSB)
    }

    func copy(_ format: CopyFormat) {
        let value = format == .hex ? currentColor.hexString : currentColor.rgbString
        clipboard.copy(value)
        showCopiedFeedback(for: format)
    }

    private func showCopiedFeedback(for format: CopyFormat) {
        feedbackTask?.cancel()
        copiedFormat = format

        feedbackTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: Self.copiedFeedbackDurationNs)
            guard !Task.isCancelled else { return }
            self?.copiedFormat = nil
        }
    }
}

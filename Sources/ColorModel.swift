import AppKit
import SwiftUI

struct HSBComponents: Equatable {
    let hue: Double
    let saturation: Double
    let brightness: Double

    static func clamped(hue: Double, saturation: Double, brightness: Double) -> HSBComponents {
        HSBComponents(
            hue: min(max(hue, 0.0), 1.0),
            saturation: min(max(saturation, 0.0), 1.0),
            brightness: min(max(brightness, 0.0), 1.0)
        )
    }
}

struct PickedColor: Codable, Equatable, Hashable, Identifiable {
    let red: Double
    let green: Double
    let blue: Double

    var id: String { hexString }

    static let defaultColor = PickedColor(red: 0.231, green: 0.510, blue: 0.965)

    init(red: Double, green: Double, blue: Double) {
        self.red = min(max(red, 0.0), 1.0)
        self.green = min(max(green, 0.0), 1.0)
        self.blue = min(max(blue, 0.0), 1.0)
    }

    init(nsColor: NSColor) {
        // Convert to sRGB so HEX and RGB match standard web and design values.
        let srgb = nsColor.usingColorSpace(.sRGB) ?? nsColor
        self.init(
            red: Double(srgb.redComponent),
            green: Double(srgb.greenComponent),
            blue: Double(srgb.blueComponent)
        )
    }

    init(hsb: HSBComponents) {
        let clamped = HSBComponents.clamped(
            hue: hsb.hue,
            saturation: hsb.saturation,
            brightness: hsb.brightness
        )
        let chroma = clamped.brightness * clamped.saturation
        let hueSector = clamped.hue * 6.0
        let secondary = chroma * (1.0 - abs(hueSector.truncatingRemainder(dividingBy: 2.0) - 1.0))
        let match = clamped.brightness - chroma

        let (r, g, b): (Double, Double, Double)
        switch Int(floor(hueSector)) % 6 {
        case 0: (r, g, b) = (chroma, secondary, 0.0)
        case 1: (r, g, b) = (secondary, chroma, 0.0)
        case 2: (r, g, b) = (0.0, chroma, secondary)
        case 3: (r, g, b) = (0.0, secondary, chroma)
        case 4: (r, g, b) = (secondary, 0.0, chroma)
        default: (r, g, b) = (chroma, 0.0, secondary)
        }

        self.init(red: r + match, green: g + match, blue: b + match)
    }

    var redByte: Int { Int((red * 255.0).rounded()) }
    var greenByte: Int { Int((green * 255.0).rounded()) }
    var blueByte: Int { Int((blue * 255.0).rounded()) }

    var hexString: String {
        String(format: "#%02X%02X%02X", redByte, greenByte, blueByte)
    }

    var rgbString: String {
        "rgb(\(redByte), \(greenByte), \(blueByte))"
    }

    var swiftUIColor: Color {
        Color(.sRGB, red: red, green: green, blue: blue, opacity: 1.0)
    }

    var hsbComponents: HSBComponents {
        let maxChannel = max(red, max(green, blue))
        let minChannel = min(red, min(green, blue))
        let delta = maxChannel - minChannel

        let brightness = maxChannel
        let saturation = maxChannel == 0.0 ? 0.0 : delta / maxChannel

        let hue: Double
        if delta == 0.0 {
            hue = 0.0
        } else if maxChannel == red {
            var rawHue = (green - blue) / delta
            if rawHue < 0.0 { rawHue += 6.0 }
            hue = rawHue / 6.0
        } else if maxChannel == green {
            hue = (((blue - red) / delta) + 2.0) / 6.0
        } else {
            hue = (((red - green) / delta) + 4.0) / 6.0
        }

        return HSBComponents.clamped(hue: hue, saturation: saturation, brightness: brightness)
    }
}

enum CopyFormat: Equatable {
    case hex
    case rgb
}

protocol ClipboardWriting {
    func copy(_ text: String)
}

struct SystemClipboard: ClipboardWriting {
    func copy(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }
}

protocol ColorHistoryPersisting {
    func load() -> [PickedColor]
    func save(_ colors: [PickedColor])
}

struct UserDefaultsColorHistory: ColorHistoryPersisting {
    private static let storageKey = "com.eteindre.colorpicker.history.v1"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> [PickedColor] {
        guard let data = defaults.data(forKey: Self.storageKey) else {
            return []
        }
        return (try? JSONDecoder().decode([PickedColor].self, from: data)) ?? []
    }

    func save(_ colors: [PickedColor]) {
        guard let data = try? JSONEncoder().encode(colors) else {
            return
        }
        defaults.set(data, forKey: Self.storageKey)
    }
}

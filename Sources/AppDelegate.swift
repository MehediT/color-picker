import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private static let panelCursorOffset: CGFloat = 18
    private static let screenEdgeMargin: CGFloat = 12
    private static let autoDismissDelayNs: UInt64 = 4_000_000_000
    private static let fadeOutDuration: TimeInterval = 0.22

    private let store = ColorPickerStore()
    private var statusItem: NSStatusItem?
    private var panel: FloatingColorPanel?
    private var activeSampler: NSColorSampler?
    private var isSampling = false
    private var isPanelPinned = false
    private var isHoveringPanel = false
    private var autoDismissTask: Task<Void, Never>?

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusItem()
        setupPanel()

        DispatchQueue.main.async { [weak self] in
            self?.startPicking()
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        // Re-launching from Spotlight, Finder, or Applications immediately starts a new pick.
        startPicking()
        return false
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            button.image = NSImage(
                systemSymbolName: "eyedropper.halffull",
                accessibilityDescription: "Color Picker"
            )
            button.action = #selector(handleStatusItemClick(_:))
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        statusItem = item
    }

    private func setupPanel() {
        let contentRect = NSRect(
            x: 0,
            y: 0,
            width: ColorMenuView.panelWidth,
            height: ColorMenuView.panelHeight
        )
        let floatingPanel = FloatingColorPanel(contentRect: contentRect)
        floatingPanel.onEscape = { [weak self] in
            self?.hidePanel()
        }
        floatingPanel.onUserInteraction = { [weak self] in
            self?.pinPanel()
        }

        let rootView = ColorMenuView(
            store: store,
            onPickColor: { [weak self] in
                self?.startPicking()
            },
            onClose: { [weak self] in
                self?.hidePanel()
            }
        )
        let hostingView = FirstMouseHostingView(rootView: rootView)
        hostingView.frame = contentRect
        hostingView.onHoverChange = { [weak self] isHovering in
            self?.handlePanelHoverChange(isHovering)
        }
        floatingPanel.contentView = hostingView
        panel = floatingPanel
    }

    @objc private func handleStatusItemClick(_ sender: Any?) {
        guard let event = NSApp.currentEvent else {
            togglePanelNearStatusItem()
            return
        }

        if event.type == .rightMouseUp {
            showStatusMenu()
        } else {
            togglePanelNearStatusItem()
        }
    }

    private func showStatusMenu() {
        let menu = NSMenu()
        let pickItem = NSMenuItem(title: "Pick Color", action: #selector(pickFromMenu), keyEquivalent: "p")
        pickItem.target = self
        menu.addItem(pickItem)

        let showItem = NSMenuItem(title: "Show Menu", action: #selector(showPanelFromMenu), keyEquivalent: "")
        showItem.target = self
        menu.addItem(showItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "Quit", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem?.menu = menu
        statusItem?.button?.performClick(nil)
        // Clear menu afterwards so left-click continues triggering handleStatusItemClick.
        statusItem?.menu = nil
    }

    @objc private func pickFromMenu() {
        startPicking()
    }

    @objc private func showPanelFromMenu() {
        showPanelNearStatusItem()
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }

    func startPicking() {
        guard !isSampling else { return }
        isSampling = true
        hidePanel()

        let sampler = NSColorSampler()
        activeSampler = sampler

        // NSColorSampler uses macOS's system capture overlay: clicks are intercepted even over fullscreen apps.
        Task { @MainActor [weak self] in
            let selectedColor = await sampler.sample()
            guard let self else { return }
            self.isSampling = false
            self.activeSampler = nil

            guard let selectedColor else {
                return
            }

            let picked = PickedColor(nsColor: selectedColor)
            self.store.recordPickedColor(picked)
            self.showPanel(near: NSEvent.mouseLocation)
        }
    }

    private func togglePanelNearStatusItem() {
        guard let panel else { return }
        if panel.isVisible {
            hidePanel()
        } else {
            showPanelNearStatusItem()
        }
    }

    private func showPanelNearStatusItem() {
        if let button = statusItem?.button, let buttonWindow = button.window {
            let buttonFrame = buttonWindow.frame
            let anchor = NSPoint(
                x: buttonFrame.midX - (ColorMenuView.panelWidth / 2),
                y: buttonFrame.minY - ColorMenuView.panelHeight - 6
            )
            showPanel(
                atOrigin: anchor,
                screenForPoint: NSPoint(x: buttonFrame.midX, y: buttonFrame.midY),
                autoDismiss: false
            )
        } else {
            showPanel(near: NSEvent.mouseLocation, autoDismiss: false)
        }
    }

    private func showPanel(near cursorPoint: NSPoint, autoDismiss: Bool = true) {
        let origin = NSPoint(
            x: cursorPoint.x + Self.panelCursorOffset,
            y: cursorPoint.y - ColorMenuView.panelHeight - Self.panelCursorOffset
        )
        showPanel(atOrigin: origin, screenForPoint: cursorPoint, autoDismiss: autoDismiss)
    }

    private func showPanel(
        atOrigin proposedOrigin: NSPoint,
        screenForPoint point: NSPoint,
        autoDismiss: Bool
    ) {
        guard let panel else { return }

        cancelAutoDismiss()
        isPanelPinned = !autoDismiss

        let targetScreen = NSScreen.screens.first { NSMouseInRect(point, $0.frame, false) }
            ?? NSScreen.main
        let bounds = targetScreen?.frame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        let minX = bounds.minX + Self.screenEdgeMargin
        let maxX = bounds.maxX - ColorMenuView.panelWidth - Self.screenEdgeMargin
        let minY = bounds.minY + Self.screenEdgeMargin
        let maxY = bounds.maxY - ColorMenuView.panelHeight - Self.screenEdgeMargin

        let clampedX = min(max(proposedOrigin.x, minX), maxX)
        let clampedY = min(max(proposedOrigin.y, minY), maxY)

        panel.alphaValue = 1.0
        panel.setFrameOrigin(NSPoint(x: clampedX, y: clampedY))
        panel.orderFrontRegardless()

        isHoveringPanel = NSMouseInRect(NSEvent.mouseLocation, panel.frame, false)
        if !isPanelPinned && !isHoveringPanel {
            scheduleAutoDismiss()
        }
    }

    private func pinPanel() {
        isPanelPinned = true
        cancelAutoDismiss()
        panel?.alphaValue = 1.0
    }

    private func handlePanelHoverChange(_ isHovering: Bool) {
        isHoveringPanel = isHovering
        guard !isPanelPinned else { return }

        if isHovering {
            cancelAutoDismiss()
            panel?.alphaValue = 1.0
        } else if panel?.isVisible == true {
            scheduleAutoDismiss()
        }
    }

    private func scheduleAutoDismiss() {
        cancelAutoDismiss()
        autoDismissTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: Self.autoDismissDelayNs)
            guard !Task.isCancelled, let self else { return }
            self.fadeOutAndHideIfUnpinned()
        }
    }

    private func cancelAutoDismiss() {
        autoDismissTask?.cancel()
        autoDismissTask = nil
    }

    private func fadeOutAndHideIfUnpinned() {
        guard !isPanelPinned, !isHoveringPanel, let panel, panel.isVisible else { return }

        NSAnimationContext.runAnimationGroup(
            { context in
                context.duration = Self.fadeOutDuration
                panel.animator().alphaValue = 0.0
            },
            completionHandler: { [weak self] in
                Task { @MainActor [weak self] in
                    guard let self, !self.isPanelPinned, !self.isHoveringPanel else {
                        self?.panel?.alphaValue = 1.0
                        return
                    }
                    self.panel?.orderOut(nil)
                    self.panel?.alphaValue = 1.0
                }
            }
        )
    }

    private func hidePanel() {
        cancelAutoDismiss()
        isHoveringPanel = false
        panel?.alphaValue = 1.0
        panel?.orderOut(nil)
    }
}

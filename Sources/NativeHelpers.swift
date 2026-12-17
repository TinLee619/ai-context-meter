import AppKit
import SwiftUI

// MARK: - Native Drag Area (Reliable Dragging on Non-Activating NSPanel)

final class DraggableHostNSView: NSView {
    var isLocked: Bool = false {
        didSet {
            if oldValue != isLocked {
                window?.invalidateCursorRects(for: self)
            }
        }
    }
    var onDoubleClick: (() -> Void)?

    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2, let onDoubleClick = onDoubleClick {
            onDoubleClick()
            return
        }
        guard !isLocked else { return }
        window?.performDrag(with: event)
    }

    override func resetCursorRects() {
        if !isLocked {
            addCursorRect(bounds, cursor: .openHand)
        }
    }
}

struct WindowDragArea: NSViewRepresentable {
    var isLocked: Bool = false
    var onDoubleClick: (() -> Void)? = nil

    func makeNSView(context: Context) -> DraggableHostNSView {
        let v = DraggableHostNSView()
        v.isLocked = isLocked
        v.onDoubleClick = onDoubleClick
        return v
    }

    func updateNSView(_ nsView: DraggableHostNSView, context: Context) {
        nsView.isLocked = isLocked
        nsView.onDoubleClick = onDoubleClick
    }
}

// MARK: - Always-Active Hover Tracking (Works Without Focusing Panel)

struct HoverTip: Equatable {
    let title: String
    let detail: String
    let alignTop: Bool
}

final class AlwaysActiveHoverNSView: NSView {
    var hoverDelay: TimeInterval = 0.38
    var onHover: ((Bool) -> Void)?
    private var trackingArea: NSTrackingArea?
    private var showWorkItem: DispatchWorkItem?
    private var isShowingHover = false

    deinit {
        showWorkItem?.cancel()
    }

    private func cancelHover() {
        showWorkItem?.cancel()
        showWorkItem = nil
        if isShowingHover {
            isShowingHover = false
            onHover?(false)
        }
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        nil
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        if newWindow == nil {
            cancelHover()
        }
        super.viewWillMove(toWindow: newWindow)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let existing = trackingArea {
            removeTrackingArea(existing)
        }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        showWorkItem?.cancel()
        let item = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            self.isShowingHover = true
            self.onHover?(true)
        }
        showWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + hoverDelay, execute: item)
    }

    override func mouseExited(with event: NSEvent) {
        cancelHover()
    }
}

struct AlwaysActiveHoverOverlay: NSViewRepresentable {
    var hoverDelay: TimeInterval = 0.38
    var onHover: (Bool) -> Void

    func makeNSView(context: Context) -> AlwaysActiveHoverNSView {
        let v = AlwaysActiveHoverNSView()
        v.hoverDelay = hoverDelay
        v.onHover = onHover
        return v
    }

    func updateNSView(_ nsView: AlwaysActiveHoverNSView, context: Context) {
        nsView.hoverDelay = hoverDelay
        nsView.onHover = onHover
    }
}

extension View {
    func hudTooltip(
        title: String,
        detail: String,
        alignTop: Bool = false,
        delay: TimeInterval = 0.38,
        activeTip: Binding<HoverTip?>
    ) -> some View {
        self
            .overlay(
                AlwaysActiveHoverOverlay(hoverDelay: delay) { hovering in
                    DispatchQueue.main.async {
                        if hovering {
                            activeTip.wrappedValue = HoverTip(title: title, detail: detail, alignTop: alignTop)
                        } else if activeTip.wrappedValue?.title == title {
                            activeTip.wrappedValue = nil
                        }
                    }
                }
            )
            .help("\(title) — \(detail)")
    }
}

// MARK: - Floating Non-Activating Panel

final class FloatingHUDPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

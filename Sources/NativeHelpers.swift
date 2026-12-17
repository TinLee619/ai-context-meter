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
    var onHover: ((Bool) -> Void)?
    private var trackingArea: NSTrackingArea?

    override func hitTest(_ point: NSPoint) -> NSView? {
        nil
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
        onHover?(true)
    }

    override func mouseExited(with event: NSEvent) {
        onHover?(false)
    }
}

struct AlwaysActiveHoverOverlay: NSViewRepresentable {
    var onHover: (Bool) -> Void

    func makeNSView(context: Context) -> AlwaysActiveHoverNSView {
        let v = AlwaysActiveHoverNSView()
        v.onHover = onHover
        return v
    }

    func updateNSView(_ nsView: AlwaysActiveHoverNSView, context: Context) {
        nsView.onHover = onHover
    }
}

extension View {
    func hudTooltip(
        title: String,
        detail: String,
        alignTop: Bool = false,
        activeTip: Binding<HoverTip?>
    ) -> some View {
        self
            .overlay(
                AlwaysActiveHoverOverlay { hovering in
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

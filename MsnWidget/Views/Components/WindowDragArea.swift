//
//  WindowDragArea.swift
//  MsnWidget
//
//  让无边框 NSPanel 可以被鼠标拖拽移动。
//  通过 NSViewRepresentable 在鼠标按下时调用 `window.performDrag(with:)`。
//  用于面板顶部的「标题区域」，不会与按钮 / 开关 / 滚动产生冲突。
//

import AppKit
import SwiftUI

/// 一个可拖拽的区域，将其放在面板顶部即可实现拖动窗口。
struct WindowDragArea: NSViewRepresentable {

    func makeNSView(context: Context) -> DragNSView {
        DragNSView()
    }

    func updateNSView(_ nsView: DragNSView, context: Context) {}
}

/// 底层 NSView：重写鼠标按下事件，触发窗口拖动。
final class DragNSView: NSView {

    override func mouseDown(with event: NSEvent) {
        guard let window = self.window else { return }
        // performDrag 会接管拖动，直到鼠标松开。
        window.performDrag(with: event)
    }

    // 确保视图不拦截其它交互（仅作为透明拖动区）。
    override func hitTest(_ point: NSPoint) -> NSView? {
        return self
    }
}

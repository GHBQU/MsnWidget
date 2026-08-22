//
//  MicaEffectView.swift
//  MsnWidget
//
//  使用 NSVisualEffectView 的 vibrancy 来模拟 Windows 11 的「云母 / Mica」材质。
//
//  用法：`MicaEffectView(material: .underWindowBackground, blendingMode: .behindWindow)`
//  将其作为根背景铺在面板底板上，再叠加具体的卡片内容。
//  它会在浅色 / 深色模式下由系统自动调整配色，无需手动维护。
//

import AppKit
import SwiftUI

/// SwiftUI 侧封装 NSVisualEffectView 的磨砂背景视图。
struct MicaEffectView: NSViewRepresentable {

    /// 材质类型（默认跟随窗口背景）。
    var material: NSVisualEffectView.Material = .underWindowBackground
    /// 混合模式（behindWindow = 与窗口背后的桌面混合，呈现悬浮磨砂）。
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow
    /// 是否处于激活态（提升磨砂清晰度）。
    var isEmphasized: Bool = false

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        view.isEmphasized = isEmphasized
        view.wantsLayer = true
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.isEmphasized = isEmphasized
    }
}

/// 针对「卡片」使用的较薄磨砂，模拟 Mica 上的次级半透明层。
struct CardMica: ViewModifier {
    var dark: Bool
    var cornerRadius: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .background(
                ZStack {
                    // 底层：更淡的磨砂
                    MicaEffectView(material: .underWindowBackground, blendingMode: .withinWindow, isEmphasized: true)
                        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                    // 顶层：在此基础上叠加一层极薄的系统背景色，增强明暗区分
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(Color.cardBackground(dark: dark))
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            // 卡片阴影：深色更淡、浅色更实
            .shadow(color: .black.opacity(dark ? 0.35 : 0.18),
                    radius: dark ? 10 : 8, x: 0, y: dark ? 4 : 3)
    }
}

extension View {
    /// 给任意视图套上「Mica 卡片」外观（磨砂 + 圆角 + 阴影）。
    func micaCard(dark: Bool, cornerRadius: CGFloat = 16) -> some View {
        modifier(CardMica(dark: dark, cornerRadius: cornerRadius))
    }
}

//
//  ThemeManager.swift
//  MsnWidget
//
//  主题管理器：监听系统外观（浅色 / 深色）变化，并驱动整个 UI 实时刷新。
//
//  - 通过 KVO 观察 `NSApp.effectiveAppearance` 监听系统主题切换（官方推荐方式）。
//  - 用 `@Published isDarkMode` 向 SwiftUI 视图广播变更，使卡片配色、字体颜色、
//    阴影深浅、Mica 材质浓度在切换后立即更新。
//  - `startMonitoring()` 在 AppDelegate 中调用一次即可常驻监听。
//

import AppKit
import Combine
import SwiftUI

final class ThemeManager: ObservableObject {

    /// 当前是否为深色模式（驱动 UI 配色与 Mica 材质）。
    @Published var isDarkMode: Bool

    private var cancellables = Set<AnyCancellable>()

    /// 计算当前系统是否为深色外观。
    static func detectDarkMode() -> Bool {
        let appearance = NSApp.effectiveAppearance
        return appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
    }

    init() {
        self.isDarkMode = ThemeManager.detectDarkMode()
    }

    /// 监听系统主题变化。
    func startMonitoring() {
        isDarkMode = ThemeManager.detectDarkMode()

        // KVO：观察 effectiveAppearance；并把宿主窗口外观同步为当前系统外观，
        // 从而让 NSVisualEffectView 的材质在浅色 / 深色间自动适配。
        NSApp.publisher(for: \.effectiveAppearance)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.syncAppearance()
            }
            .store(in: &cancellables)

        // 初始同步一次外观。
        syncAppearance()
    }

    private func syncAppearance() {
        let dark = ThemeManager.detectDarkMode()
        if dark != isDarkMode {
            isDarkMode = dark
        }
        let appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        NSApp.windows.forEach { $0.appearance = appearance }
    }
}

// MARK: - 主题辅助色

/// 依据深浅色模式返回对应颜色，方便各卡片复用。
extension Color {
    /// 卡片半透明背景（在 Mica 之上叠加，呈现「磨砂卡片」效果）。
    static func cardBackground(dark: Bool) -> Color {
        dark ? Color.white.opacity(0.06) : Color.black.opacity(0.05)
    }

    /// 主标题文字颜色。
    static func titleColor(dark: Bool) -> Color {
        dark ? .white : Color(red: 0.12, green: 0.12, blue: 0.15)
    }

    /// 次要 / 说明文字颜色。
    static func subtitleColor(dark: Bool) -> Color {
        dark ? .white.opacity(0.6) : .black.opacity(0.55)
    }
}

/// 依据系统外观返回 SwiftUI colorScheme。
enum AppKitTheme {
    static var colorScheme: ColorScheme {
        let dark = ThemeManager.detectDarkMode()
        return dark ? .dark : .light
    }
}

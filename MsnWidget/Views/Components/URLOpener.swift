//
//  URLOpener.swift
//  MsnWidget
//
//  统一使用 macOS 系统 NSWorkspace 唤起默认浏览器打开链接。
//

import AppKit

enum URLOpener {
    /// 用系统默认浏览器打开链接（settings 面板的条目与新闻详情共用）。
    static func open(_ url: URL?) {
        guard let url else { return }
        NSWorkspace.shared.open(url)
    }

    /// 打开给定字符串链接。
    static func open(_ urlString: String?) {
        guard let urlString, let url = URL(string: urlString) else { return }
        NSWorkspace.shared.open(url)
    }
}

//
//  main.swift
//  MsnWidget
//
//  程序入口（纯 AppKit 方式，不使用 Storyboard）。
//  创建 NSApplication 并设置 AppDelegate，随后进入事件循环。
//

import AppKit

// 创建应用实例。
let app = NSApplication.shared

// 使用我们的 AppDelegate（负责创建悬浮 NSPanel、监听主题变化）。
let delegate = AppDelegate()
app.delegate = delegate

// 运行事件循环。
app.run()

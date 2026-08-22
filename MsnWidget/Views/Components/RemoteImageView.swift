//
//  RemoteImageView.swift
//  MsnWidget
//
//  异步加载并缓存远端图片（原生 URLSession，不使用 WebView）。
//  通过 NSCache 缓存解码后的 NSImage，避免重复请求；支持渐变占位与加载失败态。
//

import AppKit
import SwiftUI

/// 全局图片缓存。
final class ImageCache {
    static let shared = ImageCache()
    private init() {}

    private let cache = NSCache<NSString, NSImage>()

    func image(for key: String) -> NSImage? {
        cache.object(forKey: key as NSString)
    }

    func set(_ image: NSImage, for key: String) {
        cache.setObject(image, forKey: key as NSString)
    }
}

/// 依据 URL 异步加载并展示图片的 SwiftUI 视图。
struct RemoteImageView: View {
    let url: URL?

    /// 占位背景色。
    var placeholderColor: Color = .gray.opacity(0.25)

    @State private var image: NSImage?
    @State private var failed = false

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFill()
            } else if failed {
                ZStack {
                    placeholderColor
                    Image(systemName: "photo")
                        .foregroundColor(.secondary)
                }
            } else {
                ZStack {
                    placeholderColor
                    ProgressView()
                        .controlSize(.small)
                }
            }
        }
        .task(id: url) {
            guard let url else { return }
            if let cached = ImageCache.shared.image(for: url.absoluteString) {
                image = cached
                return
            }
            do {
                let (data, response) = try await URLSession.shared.data(from: url)
                if let http = response as? HTTPURLResponse, http.statusCode != 200 {
                    failed = true
                    return
                }
                if let nsImage = NSImage(data: data) {
                    ImageCache.shared.set(nsImage, for: url.absoluteString)
                    withAnimation(.easeOut(duration: 0.2)) { image = nsImage }
                } else {
                    failed = true
                }
            } catch {
                failed = true
            }
        }
    }
}

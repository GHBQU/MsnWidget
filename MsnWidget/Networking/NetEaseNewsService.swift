//
//  NetEaseNewsService.swift
//  MsnWidget
//
//  网易新闻（3g.163.com touch 接口）——与参考实现一致，返回**真实标题 + 摘要 + 来源 + 缩略图**。
//
//  说明：
//  - 该公开接口以 JSONP（`artiList({...})`）返回分页文章列表，天然支持无限滚动（offset/size）。
//  - 每条文章带 `imgsrc`（缩略图 URL），将其 http 转 https 后即可用原生 URLSession 加载，解决
//    “图片加载不出来”的问题。
//

import Foundation

struct NetEaseNewsService {

    static let shared = NetEaseNewsService()
    private init() {}

    /// 网易新闻频道 id（对应参考实现的通栏频道）。
    private let channel = "BBM54PGAwangning"
    private let base = "https://3g.163.com/touch/reconstruct/article/list/"

    /// 头条 / 热点（首页卡片）。
    func trending(_ count: Int) async -> [NewsItem] {
        guard let url = URL(string: "\(base)\(channel)/0-\(count).html") else { return [] }
        return await fetch(url, category: "news")
    }

    /// 信息流分页（无限滚动）。page 从 0 开始，offset = page * size。
    func page(_ page: Int, size: Int = 8) async -> [NewsItem] {
        let offset = max(0, page) * size
        guard let url = URL(string: "\(base)\(channel)/\(offset)-\(size).html") else { return [] }
        return await fetch(url, category: "news")
    }

    // MARK: - 请求与解析

    private func fetch(_ url: URL, category: String) async -> [NewsItem] {
        guard let data = try? await APIClient.shared.getData(from: url) else { return [] }
        return parse(data, category: category)
    }

    /// 解析 JSONP `artiList({...})`。
    private func parse(_ data: Data, category: String) -> [NewsItem] {
        guard var text = String(data: data, encoding: .utf8) else { return [] }

        // 剥离 `artiList(` 前缀与末尾的 `)`。
        guard let open = text.firstIndex(of: "(") else { return [] }
        text = String(text[text.index(after: open)...])
        text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasSuffix(")") { text.removeLast() }

        guard let jsonData = text.data(using: .utf8),
              let root = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any],
              let array = root[channel] as? [[String: Any]] else {
            return []
        }

        return array.compactMap { article in
            let title = article["title"] as? String ?? ""
            guard !title.isEmpty else { return nil }

            var image = article["imgsrc"] as? String ?? ""
            if image.hasPrefix("http://") { image = "https://" + image.dropFirst(7) }

            let docid = article["docid"] as? String ?? ""
            let urlString = (article["url"] as? String).flatMap { $0.isEmpty ? nil : $0 }
                ?? "https://www.163.com/news/article/\(docid).html"

            return NewsItem(
                id: docid.isEmpty ? "\(title.hashValue)-\(urlString)" : docid,
                title: title,
                summary: article["digest"] as? String ?? "",
                source: article["source"] as? String ?? "",
                publishedDate: Self.parseDate(article["ptime"] as? String),
                imageURL: image.isEmpty ? nil : URL(string: image),
                link: URL(string: urlString),
                category: category
            )
        }
    }

    /// 解析网易时间（形如 "2026-08-22 18:00:37"）。
    private static func parseDate(_ raw: String?) -> Date? {
        guard let raw, !raw.isEmpty else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.timeZone = TimeZone(identifier: "Asia/Shanghai")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.date(from: raw)
    }
}

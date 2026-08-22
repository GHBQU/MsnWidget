//
//  NewsModels.swift
//  MsnWidget
//
//  新闻数据模型：用于「探索」信息流与「小组件」热点资讯卡片。
//  数据源：MSN / Microsoft Start 公开新闻接口（RSS 或 JSON），原生 URLSession + 系统解码。
//

import Foundation

/// 单条新闻。
struct NewsItem: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    /// 摘要 / 描述（可能为空）。
    let summary: String
    /// 来源（如：齐鲁晚报、一点资讯）。
    let source: String
    /// 发布时间。
    let publishedDate: Date?
    /// 配图 URL。
    let imageURL: URL?
    /// 原文链接。
    let link: URL?
    /// 分类（如：科技、体育）。用于列表色块提示。
    let category: String
}

// MARK: - RSS 解析模型（Microsoft Start RSS feed）

/// RSS 中每个 <item> 的字段（宽松解码：字符串字段缺失时给默认值）。
struct RSSItem: Decodable {
    let title: String?
    let description: String?
    let link: String?
    let pubDate: String?
    let source: String?
    let category: String?
    let enclosure: RSSEnclosure?
}

struct RSSEnclosure: Decodable {
    let url: String?
}

// MARK: - 通用解码辅助

/// 尝试把多种可能的字符串格式解析为 Date。
enum RSSDateParser {
    /// 常见 RSS 日期（RFC 822 等）与 ISO8601。
    static func parse(_ raw: String?) -> Date? {
        guard let raw else { return nil }
        let formatter = DateFormatter()
        // 典型：Tue, 22 Aug 2024 03:00:00 GMT
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        let formats = [
            "EEE, dd MMM yyyy HH:mm:ss Z",
            "EEE, dd MMM yyyy HH:mm:ss zzz",
            "yyyy-MM-dd'T'HH:mm:ssZ",
            "yyyy-MM-dd'T'HH:mm:ss.SSSZ"
        ]
        for f in formats {
            formatter.dateFormat = f
            if let d = formatter.date(from: raw) { return d }
        }
        return nil
    }
}

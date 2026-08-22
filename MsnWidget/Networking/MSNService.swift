//
//  MSNService.swift
//  MsnWidget
//
//  MSN / Microsoft Start 新闻服务。
//
//  - 从公开的 MSN 频道 RSS 拉取真实新闻（原生 URLSession，不使用 WebView）。
//  - 支持多频道轮询，实现「探索」信息流的无限下拉加载。
//  - 采用系统 XMLParser 解析 RSS；若接口返回 JSON 则走 JSON 解码。
//  - 网络 / 解析失败时返回空数组，由 UI 呈现空闲态（不硬编码任何占位新闻）。
//

import Foundation

final class MSNService {

    static let shared = MSNService()
    private init() {}

    /// 可用的 MSN 公开频道（真实 feed 地址）。轮询这些源可实现持续追加。
    private let channels: [MSNChannel] = [
        MSNChannel(id: "news", name: "新闻", url: "https://www.msn.com/zh-cn/feeds/msn_channel_news_geo_cn.rss"),
        MSNChannel(id: "tech", name: "科技", url: "https://www.msn.com/zh-cn/feeds/msn_channel_sciencetech_geo_cn.rss"),
        MSNChannel(id: "money", name: "财经", url: "https://www.msn.com/zh-cn/feeds/msn_channel_money_geo_cn.rss"),
        MSNChannel(id: "sport", name: "体育", url: "https://www.msn.com/zh-cn/feeds/msn_channel_sport_geo_cn.rss"),
        MSNChannel(id: "travel", name: "旅游", url: "https://www.msn.com/zh-cn/feeds/msn_channel_travel_geo_cn.rss"),
        MSNChannel(id: "breaking", name: "要闻", url: "https://www.msn.com/zh-cn/feeds/msn_topic_breaking_news.rss")
    ]

    /// 从指定频道抓取新闻。
    func fetch(channel: MSNChannel) async throws -> [NewsItem] {
        guard let url = URL(string: channel.url) else { return [] }
        do {
            let data = try await APIClient.shared.getData(from: url)
            return parseFeed(data, category: channel.id)
        } catch {
            // 某频道失败不影响整体（例如 404 / 超时），返回空即可。
            return []
        }
    }

    /// 按「页」聚合多个频道的真实新闻，供信息流无限滚动使用。
    /// - 优先返回 MSN 频道内容；若 MSN 不可用，回退到网易公开 touch 接口（带真实缩略图、可无限分页）。
    func fetchPage(_ page: Int) async throws -> [NewsItem] {
        // 每一页并发抓取 2 个频道，合并后返回。
        let start = (page * 2) % channels.count
        var batch: [NewsItem] = []
        for i in 0..<2 {
            let idx = (start + i) % channels.count
            batch += (try? await fetch(channel: channels[idx])) ?? []
        }
        if !batch.isEmpty { return batch }

        // MSN 不可用：回退到网易 touch 接口，天然支持分页（offset/size）。
        return await NetEaseNewsService.shared.page(page, size: 8)
    }

    /// 拉取首页头部新闻（MSN 要闻优先，失败回退网易头条，带真实缩略图）。
    func fetchTopNews() async -> [NewsItem] {
        if let breaking = channels.first(where: { $0.id == "breaking" }) {
            let items = (try? await fetch(channel: breaking)) ?? []
            if !items.isEmpty { return items }
        }
        return await NetEaseNewsService.shared.trending(6)
    }

    // MARK: - 解析

    /// 依据内容类型解析：RSS XML => XMLParser；JSON => 解码。
    private func parseFeed(_ data: Data, category: String) -> [NewsItem] {
        if let jsonItems = try? parseJSONFeed(data, category: category), !jsonItems.isEmpty {
            return jsonItems
        }
        return RSSFeedParser.parse(data, category: category)
    }

    /// 尝试把 Microsoft Start 的 JSON feed 解析为文章（宽松结构）。
    private func parseJSONFeed(_ data: Data, category: String) throws -> [NewsItem] {
        struct Feed: Decodable {
            struct Item: Decodable {
                let id: String?
                let title: String?
                let description: String?
                let url: String?
                let datePublished: String?
                let provider: Provider?
                let image: ImageInfo?
            }
            struct Provider: Decodable { let name: String? }
            struct ImageInfo: Decodable { let url: String? }
            let items: [Item]
        }
        let feed = try APIClient.shared.decode(Feed.self, from: data)
        return feed.items.map { item in
            NewsItem(
                id: item.id ?? UUID().uuidString,
                title: item.title ?? "",
                summary: item.description ?? "",
                source: item.provider?.name ?? "",
                publishedDate: RSSDateParser.parse(item.datePublished),
                imageURL: URL(string: item.image?.url ?? ""),
                link: URL(string: item.url ?? ""),
                category: category
            )
        }
    }
}

/// 一个 MSN 频道（真实 feed 地址）。
struct MSNChannel: Sendable, Hashable {
    let id: String
    let name: String
    let url: String
}

// MARK: - RSS 解析器（XMLParser 实现）

/// 使用系统 XMLParser 解析 RSS 的 <item> 列表。
final class RSSFeedParser: NSObject, XMLParserDelegate {

    private var items: [ParsedRSSItem] = []
    private var current: ParsedRSSItem?
    private var elementBuffer = ""
    private let category: String

    private init(category: String) {
        self.category = category
    }

    /// 解析 Data 中的 RSS <item> 并转换为 NewsItem。
    static func parse(_ data: Data, category: String) -> [NewsItem] {
        let parser = RSSFeedParser(category: category)
        let xml = XMLParser(data: data)
        xml.delegate = parser
        xml.parse()
        return parser.items.compactMap { parser.convert($0) }
    }

    // MARK: XMLParserDelegate

    func parser(_ parser: XMLParser, didStartElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?,
                attributes attributeDict: [String: String] = [:]) {
        elementBuffer = ""
        let name = elementName.lowercased()
        if name == "item" {
            current = ParsedRSSItem()
        } else if name == "enclosure", let url = attributeDict["url"] {
            current?.imageURL = url
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        elementBuffer += string
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?) {
        defer { elementBuffer = "" }
        let text = elementBuffer.trimmingCharacters(in: .whitespacesAndNewlines)
        guard var item = current else { return }

        switch elementName.lowercased() {
        case "title":
            item.title = text
        case "description":
            item.description = text
        case "link":
            item.link = text
        case "pubdate":
            item.pubDate = text
        case "source", "creator", "dc:creator":
            item.source = text
        case "category":
            item.category = text
        case "item":
            items.append(item)
            current = nil
        default:
            break
        }
        current = item
    }

    // MARK: 转换

    private func convert(_ item: ParsedRSSItem) -> NewsItem? {
        guard let title = item.title, !title.isEmpty else { return nil }
        let summary = stripHTML(item.description ?? "")
        let imageURL = URL(string: item.imageURL ?? "") ?? extractFirstImage(from: item.description ?? "")

        return NewsItem(
            id: "\(title.hashValue)_\(item.link ?? "")",
            title: title,
            summary: summary,
            source: item.source ?? "",
            publishedDate: RSSDateParser.parse(item.pubDate),
            imageURL: imageURL,
            link: URL(string: item.link ?? ""),
            category: item.category ?? category
        )
    }

    // MARK: 文本清洗

    private func stripHTML(_ text: String) -> String {
        var t = text.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        t = t.replacingOccurrences(of: "&nbsp;", with: " ")
        t = t.replacingOccurrences(of: "&amp;", with: "&")
        t = t.replacingOccurrences(of: "&lt;", with: "<")
        t = t.replacingOccurrences(of: "&gt;", with: ">")
        t = t.replacingOccurrences(of: "&quot;", with: "\"")
        t = t.replacingOccurrences(of: "&#39;", with: "'")
        t = t.replacingOccurrences(of: "&#x2F;", with: "/")
        return t.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func extractFirstImage(from text: String) -> URL? {
        let pattern = "<img[^>]+src=[\"']([^\"']+)[\"']"
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range(at: 1), in: text) else { return nil }
        return URL(string: String(text[range]))
    }
}

/// 解析过程中的中间结构（可变）。
private struct ParsedRSSItem {
    var title: String?
    var description: String?
    var link: String?
    var pubDate: String?
    var source: String?
    var category: String?
    var imageURL: String?
}

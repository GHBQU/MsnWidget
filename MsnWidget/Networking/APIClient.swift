//
//  APIClient.swift
//  MsnWidget
//
//  统一网络请求封装（基于原生 URLSession + async/await，不使用 WebView）。
//
//  说明：
//  - 所有 MSN 数据（新闻 / 天气 / 股票 / 游戏）都通过本客户端发起。
//  - 统一携带常见浏览器 User-Agent，避免被部分 CDN 拒绝。
//  - 返回 `Data`，由各 Service 做解码；支持请求超时与错误类型。
//

import Foundation

/// 网络层错误类型。
enum APIError: Error, LocalizedError {
    case badStatus(Int)
    case emptyResponse
    case transport(Error)

    var errorDescription: String? {
        switch self {
        case .badStatus(let code): return "请求失败，HTTP 状态码：\(code)"
        case .emptyResponse: return "返回内容为空"
        case .transport(let e): return "网络错误：\(e.localizedDescription)"
        }
    }
}

/// 统一的 HTTP 客户端。
struct APIClient {

    /// 共享实例（结构化并发下安全）。
    static let shared = APIClient()

    private let session: URLSession
    private let decoder: JSONDecoder

    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 20
        config.timeoutIntervalForResource = 40
        config.httpAdditionalHeaders = [
            "Accept": "application/json, application/rss+xml, application/xml, text/xml;q=0.9, */*;q=0.8",
            "Accept-Language": "zh-CN,zh;q=0.9,en;q=0.8"
        ]
        self.session = URLSession(configuration: config)

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .useDefaultKeys
        self.decoder = decoder
    }

    /// 携带 User-Agent 发起 GET 并返回原始 Data。
    /// - Parameter extraHeaders: 额外的请求头（部分公开数据源需要，如新浪行情的 Referer）。
    func getData(from url: URL,
                 userAgent: String = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15",
                 extraHeaders: [String: String] = [:]) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        for (k, v) in extraHeaders {
            request.setValue(v, forHTTPHeaderField: k)
        }

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw APIError.transport(error)
        }

        guard let http = response as? HTTPURLResponse else {
            throw APIError.emptyResponse
        }
        // 2xx 才视为成功。
        guard (200..<300).contains(http.statusCode) else {
            throw APIError.badStatus(http.statusCode)
        }
        guard !data.isEmpty else {
            throw APIError.emptyResponse
        }
        return data
    }

    /// 通用 JSON 解码（把 Data 解码为 T）。
    func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        try decoder.decode(type, from: data)
    }
}

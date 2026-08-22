//
//  StockService.swift
//  MsnWidget
//
//  股票行情服务（大盘指数 + 个股 + 黄金 + 汇率），原生 URLSession，展示**真实在线行情**。
//
//  数据获取策略（与参考实现一致）：
//  1. 先尝试 MSN 财经公开行情接口（assets.msn.com）。
//  2. 若因地区 / 令牌校验失败，则回退到新浪财经(hq.sinajs.cn)获取真实 A 股指数、个股、
//     纽约黄金与美元人民币汇率，确保「大盘 + 个股」始终有实时数据。
//

import Foundation

final class StockService {

    static let shared = StockService()
    private init() {}

    /// 新浪行情 symbol <-> 展示名称。顺序即卡片展示顺序。
    private let sinaSymbols: [(sina: String, name: String)] = [
        ("s_sh000001", "上证指数"),
        ("sh600519", "贵州茅台"),
        ("hf_GC", "黄金"),
        ("fx_susdcny", "美元人民币"),
        ("s_sz399001", "深证成指"),
        ("s_sz399006", "创业板指")
    ]

    // MARK: - 主入口

    func fetchQuotes() async throws -> [StockQuote] {
        if let msn = try? await fetchMSNQuotes(), !msn.isEmpty {
            return msn
        }
        if let sina = try? await fetchSinaQuotes(), !sina.isEmpty {
            return sina
        }
        return []
    }

    // MARK: - MSN（优先）

    private func fetchMSNQuotes() async throws -> [StockQuote] {
        let ids = "1Z_000001,1Z_600519,1Z_399001,1Z_399006"
        guard let url = URL(string: "https://assets.msn.com/service/Finance/Quotes?ids=\(ids)&lang=zh-cn&region=cn") else {
            return []
        }
        let data = try await APIClient.shared.getData(from: url)
        return decodeMSN(data)
    }

    private func decodeMSN(_ data: Data) -> [StockQuote] {
        struct Response: Decodable {
            struct Item: Decodable {
                struct Quote: Decodable {
                    let symbol: String?
                    let name: String?
                    let lastPrice: String?
                    let change: String?
                    let changePercent: String?
                }
                let quotes: [Quote]?
            }
            let data: Item?
            let items: [Item]?
        }
        guard let response = try? APIClient.shared.decode(Response.self, from: data) else { return [] }
        var collected: [StockQuote] = []
        for item in (response.items ?? []) + (response.data.map { [$0] } ?? []) {
            for q in item.quotes ?? [] {
                let symbol = q.symbol ?? ""
                collected.append(StockQuote(id: symbol, symbol: symbol,
                                            name: q.name ?? symbol,
                                            last: NumberHelper.double(q.lastPrice),
                                            change: NumberHelper.double(q.change),
                                            changePercent: NumberHelper.double(q.changePercent),
                                            market: "CN"))
            }
        }
        var seen = Set<String>()
        return collected.filter { seen.insert($0.symbol).inserted }
    }

    // MARK: - 新浪（回退，真实 A 股行情）

    private func fetchSinaQuotes() async throws -> [StockQuote] {
        let ids = sinaSymbols.map { $0.sina }.joined(separator: ",")
        guard let url = URL(string: "https://hq.sinajs.cn/list=\(ids)") else { return [] }
        // 新浪行情要求携带 Referer。
        let data = try await APIClient.shared.getData(from: url,
                                                      extraHeaders: ["Referer": "https://finance.sina.com.cn"])
        return decodeSina(data)
    }

    /// 解析新浪行情（GBK 编码）。逐行 `var hq_str_<sym>="f0,f1,f2,...";`，按 symbol 取不同字段。
    private func decodeSina(_ data: Data) -> [StockQuote] {
        guard let text = String(data: data, encoding: .gb18030) ?? String(data: data, encoding: .utf8) else {
            return []
        }

        // symbol -> fields
        var parsed: [String: [String]] = [:]
        for line in text.components(separatedBy: ";") {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard trimmed.hasPrefix("var hq_str_") else { continue }
            guard let eq = trimmed.firstIndex(of: "="),
                  let qs = trimmed.firstIndex(of: "\""),
                  let qe = trimmed.lastIndex(of: "\"") else { continue }
            // "var hq_str_" 共 11 个字符，偏移 11 后即是 symbol（如 s_sh000001 / sh600519）。
            let afterPrefix = trimmed.index(trimmed.startIndex, offsetBy: 11)
            let symbol = String(trimmed[afterPrefix..<eq]).trimmingCharacters(in: .whitespaces)
            let body = trimmed[trimmed.index(after: qs)..<qe]
            parsed[symbol] = body.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        }

        // 按配置顺序组装
        var quotes: [StockQuote] = []
        for entry in sinaSymbols {
            guard let fields = parsed[entry.sina], !fields.isEmpty,
                  let q = Self.quoteFor(symbol: entry.sina, name: entry.name, fields: fields) else { continue }
            quotes.append(q)
        }
        return quotes
    }

    /// 依据 symbol 解析为 StockQuote（字段偏移与参考实现一致）。
    private static func quoteFor(symbol: String, name: String, fields: [String]) -> StockQuote? {
        let num: (Int) -> Double = { i in fields.indices.contains(i) ? (Double(fields[i]) ?? 0) : 0 }

        switch symbol {
        case "s_sh000001", "s_sz399001", "s_sz399006":
            // name, price, change, pct, vol, amt
            return StockQuote(id: symbol,
                              symbol: String(symbol.suffix(6)),
                              name: name,
                              last: num(1),
                              change: num(2),
                              changePercent: num(3),
                              market: "index")
        case "sh600519":
            // 贵州茅台（完整格式）：name, open, prevClose, price, high, low, ...
            let current = num(3)
            let prev = num(2)
            let change = prev != 0 ? current - prev : 0
            let pct = prev != 0 ? change / prev * 100 : 0
            return StockQuote(id: symbol, symbol: "600519", name: name,
                              last: current, change: change, changePercent: pct, market: "CN")
        case "hf_GC":
            // COMEX 纽约黄金: [current,_,_,_,high,low,time,prevClose,...]
            let current = num(0)
            let prev = num(7)
            let change = prev != 0 ? current - prev : 0
            let pct = prev != 0 ? change / prev * 100 : 0
            return StockQuote(id: symbol, symbol: "Gold", name: "黄金",
                              last: current, change: change, changePercent: pct, market: "国际")
        case "fx_susdcny":
            // 在岸人民币: [time,bid,ask,mid,open,high,low,current,...]
            let current = num(8) != 0 ? num(8) : num(3)
            let open = num(5)
            let change = open != 0 ? current - open : 0
            let pct = open != 0 ? change / open * 100 : 0
            return StockQuote(id: symbol, symbol: "USDCNY", name: "美元人民币",
                              last: current, change: change, changePercent: pct, market: "汇率")
        default:
            return nil
        }
    }
}

// MARK: - 编码辅助

extension String.Encoding {
    /// GB18030（新浪行情响应编码；GBK 超集，内置支持）。
    static let gb18030 = String.Encoding(
        rawValue: CFStringConvertEncodingToNSStringEncoding(
            CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)
        )
    )
}

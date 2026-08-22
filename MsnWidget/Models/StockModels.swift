//
//  StockModels.swift
//  MsnWidget
//
//  股票行情数据模型（大盘指数与个股），数据源：MSN / Microsoft Start 财经公开接口。
//

import Foundation

/// 一只股票 / 指数的实时行情。
struct StockQuote: Identifiable, Hashable, Sendable {
    let id: String
    /// 交易代码，如 600519 / 000001 / USDCNY。
    let symbol: String
    /// 名称，如 贵州茅台 / 上证指数。
    let name: String
    /// 最新价。
    let last: Double
    /// 涨跌额。
    let change: Double
    /// 涨跌幅（百分比）。
    let changePercent: Double
    /// 货币或市场类型。
    let market: String

    /// 涨跌幅方向（红涨绿跌，符合 A 股习惯）。
    var isUp: Bool { changePercent >= 0 }
}

/// MSN 财经 Quote JSON 解析模型（字段名以实际接口为准，宽松处理）。
struct MSNQuoteResponse: Decodable {
    struct Quote: Decodable {
        let symbol: String?
        let name: String?
        let lastPrice: String?
        let change: String?
        let changePercent: String?
    }
    let quotes: [Quote]
}

// MARK: - 将接口字符串安全转 Double 的辅助

enum NumberHelper {
    /// 兼容 `+1.45`, `1.45%`, `1,772.83` 等格式。
    static func double(_ raw: String?) -> Double {
        guard var raw else { return 0 }
        raw = raw.replacingOccurrences(of: ",", with: "")
        raw = raw.replacingOccurrences(of: "%", with: "")
        raw = raw.replacingOccurrences(of: "+", with: "")
        raw = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return Double(raw) ?? 0
    }
}

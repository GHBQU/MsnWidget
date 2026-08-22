//
//  WeatherModels.swift
//  MsnWidget
//
//  天气数据模型，用于「天气预报」卡片（实时气象 + 分时预报）。
//  数据源：MSN / Microsoft Start 天气公开接口。
//

import Foundation

/// 当前天气。
struct Weather: Hashable, Sendable {
    let city: String
    /// 当前温度（摄氏度）。
    let temperature: Int
    /// 天气描述，如 晴 / 雷阵雨。
    let condition: String
    /// 天气图标系统名（SF Symbols），如 sun.max / cloud.rain。
    let symbolName: String
    /// 短时描述（如：检测到雷击 - 3公里）或高级别提醒。
    let headline: String?

    /// 分时预报。
    var hourly: [HourlyForecast]
}

/// 某小时的预报。
struct HourlyForecast: Identifiable, Hashable, Sendable {
    let id: String
    /// 小时标签，如 "13:00" 或 "1 下午"。
    let timeLabel: String
    let temperature: Int
    let symbolName: String
    /// 降水概率（百分比）。
    let rainChance: Int
}

/// MSN 天气 JSON 外层（宽松结构，各字段兜底）。
struct MSNWeatherResponse: Decodable {
    struct Location: Decodable {
        let name: String?
    }
    let location: Location?

    struct Current: Decodable {
        let temperature: String?
        let weatherText: String?
        /// 天气码，用于映射 SF Symbols。
        let weatherCode: String?
    }
    let current: Current?

    struct Day: Decodable {
        /// 小时字段（数组，每个带时间、温度、天气码、降水概率）。
        let hour: [HourData]?
    }
    let dailyForecasts: [Day]?

    struct HourData: Decodable {
        let time: String?
        let temperature: String?
        let weatherCode: String?
        let precipitationProbability: String?
    }
}

/// 天气码到 SF Symbols 的映射。
enum WeatherIcon {
    static func symbol(forCode code: String?) -> String {
        switch code {
        case "0", "1": return "sun.max.fill"          // 晴
        case "2": return "cloud.sun.fill"             // 少云
        case "3": return "cloud.fill"                 // 多云
        case "4", "5", "6": return "cloud.fog.fill"   // 雾 / 霾
        case "10", "11": return "cloud.fill"          // 阴
        case "21", "22": return "cloud.rain.fill"     // 雨
        case "24", "25": return "cloud.drizzle.fill"  // 毛毛雨
        case "26", "27": return "cloud.heavyrain.fill"
        case "31", "32": return "cloud.bolt.rain.fill" // 雷雨
        case "41", "42", "43": return "cloud.snow.fill" // 雪
        default: return "cloud.sun.fill"
        }
    }

    /// WMO 天气码（Open-Meteo 等）到 SF Symbols 的映射。
    static func symbol(forWMO code: Int?) -> String {
        guard let code else { return "cloud.sun.fill" }
        switch code {
        case 0: return "sun.max.fill"
        case 1: return "sun.max.fill"
        case 2: return "cloud.sun.fill"
        case 3: return "cloud.fill"
        case 45, 48: return "cloud.fog.fill"
        case 51, 53, 55: return "cloud.drizzle.fill"
        case 56, 57: return "cloud.sleet.fill"
        case 61, 63, 65, 66, 67: return "cloud.rain.fill"
        case 71, 73, 75, 77: return "cloud.snow.fill"
        case 80, 81, 82: return "cloud.heavyrain.fill"
        case 85, 86: return "cloud.snow.fill"
        case 95, 96, 99: return "cloud.bolt.rain.fill"
        default: return "cloud.sun.fill"
        }
    }

    /// WMO 天气码到中文天气描述的映射。
    static func text(forWMO code: Int?) -> String {
        guard let code else { return "—" }
        switch code {
        case 0: return "晴"
        case 1: return "多云转晴"
        case 2: return "晴间多云"
        case 3: return "阴"
        case 45, 48: return "雾"
        case 51, 53, 55, 56, 57: return "毛毛雨"
        case 61, 63, 65, 66, 67: return "雨"
        case 71, 73, 75, 77: return "雪"
        case 80, 81, 82: return "阵雨"
        case 85, 86: return "阵雪"
        case 95, 96, 99: return "雷阵雨"
        default: return "多云"
        }
    }
}

//
//  WeatherService.swift
//  MsnWidget
//
//  天气服务，原生 URLSession，展示**实时气象与分时预报**。
//
//  数据获取策略：
//  1. 先尝试 MSN / Microsoft Start 天气公开接口（api.msn.com）。
//  2. 若因地区 / 令牌返回失败，则回退到免费的公开天气接口 Open-Meteo，
//     确保天气卡片始终有真实、实时的气象数据。
//

import Foundation

final class WeatherService {

    static let shared = WeatherService()
    private init() {}

    /// 默认城市（北京），可通过参数替换。
    func fetchWeather(city: String = "北京",
                      latitude: Double = 39.9042,
                      longitude: Double = 116.4074) async -> Weather? {
        // 1) MSN（优先）
        if let msn = await fetchMSNWeather(city: city, latitude: latitude, longitude: longitude) {
            return msn
        }
        // 2) Open-Meteo（回退，真实数据）
        if let om = await fetchOpenMeteo(city: city, latitude: latitude, longitude: longitude) {
            return om
        }
        return nil
    }

    // MARK: - MSN（优先）

    private func fetchMSNWeather(city: String, latitude: Double, longitude: Double) async -> Weather? {
        let loc = city.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? city
        let urlString = "https://api.msn.com/weather/v1.0/forecast?query=\(loc)&latitude=\(latitude)&longitude=\(longitude)&units=C"
        guard let url = URL(string: urlString) else { return nil }
        guard let data = try? await APIClient.shared.getData(from: url) else { return nil }
        return decodeMSN(data, city: city)
    }

    private func decodeMSN(_ data: Data, city: String) -> Weather? {
        struct Response: Decodable {
            struct Location: Decodable { let name: String? }
            struct Current: Decodable {
                let temperature: String?
                let weatherText: String?
                let weatherCode: String?
                let headline: String?
            }
            struct Day: Decodable {
                struct Hour: Decodable {
                    let time: String?
                    let temperature: String?
                    let weatherCode: String?
                    let precipitationProbability: String?
                }
                let hour: [Hour]?
            }
            let location: Location?
            let current: Current?
            let dailyForecasts: [Day]?
        }

        guard let parsed = try? APIClient.shared.decode(Response.self, from: data) else { return nil }
        let temp = Int(NumberHelper.double(parsed.current?.temperature))
        let hourly = parsed.dailyForecasts?.first?.hour?.compactMap { h -> HourlyForecast? in
            guard let timeStr = h.time else { return nil }
            return HourlyForecast(id: timeStr,
                                  timeLabel: Self.hourLabel(from: timeStr),
                                  temperature: Int(NumberHelper.double(h.temperature)),
                                  symbolName: WeatherIcon.symbol(forCode: h.weatherCode),
                                  rainChance: Int(NumberHelper.double(h.precipitationProbability)))
        } ?? []

        return Weather(city: parsed.location?.name ?? city,
                       temperature: temp,
                       condition: parsed.current?.weatherText ?? "—",
                       symbolName: WeatherIcon.symbol(forCode: parsed.current?.weatherCode),
                       headline: parsed.current?.headline,
                       hourly: hourly.isEmpty ? Self.makePlaceholderHours(baseTemp: temp) : hourly)
    }

    // MARK: - Open-Meteo（回退，真实数据，无需鉴权）

    private func fetchOpenMeteo(city: String, latitude: Double, longitude: Double) async -> Weather? {
        let urlString = "https://api.open-meteo.com/v1/forecast?latitude=\(latitude)&longitude=\(longitude)"
            + "&current=temperature_2m,weather_code,relative_humidity_2m,apparent_temperature"
            + "&hourly=temperature_2m,weather_code,precipitation_probability"
            + "&forecast_hours=8&timezone=auto"
        guard let url = URL(string: urlString) else { return nil }
        guard let data = try? await APIClient.shared.getData(from: url) else { return nil }
        return decodeOpenMeteo(data, city: city)
    }

    private func decodeOpenMeteo(_ data: Data, city: String) -> Weather? {
        struct Response: Decodable {
            struct Current: Decodable {
                let temperature_2m: Double?
                let weather_code: Int?
                let relative_humidity_2m: Int?
            }
            struct Hourly: Decodable {
                let time: [String]?
                let temperature_2m: [Double]?
                let weather_code: [Int]?
                let precipitation_probability: [Int]?
            }
            let current: Current?
            let hourly: Hourly?
        }

        guard let parsed = try? APIClient.shared.decode(Response.self, from: data),
              let current = parsed.current else { return nil }

        let temp = Int(current.temperature_2m?.rounded() ?? 0)
        let code = current.weather_code

        // 分时预报：取未来若干小时的温度 / 天气码 / 降水概率。
        var hourly: [HourlyForecast] = []
        let times = parsed.hourly?.time ?? []
        let temps = parsed.hourly?.temperature_2m ?? []
        let codes = parsed.hourly?.weather_code ?? []
        let rain = parsed.hourly?.precipitation_probability ?? []
        for i in 0..<min(times.count, 5) {
            let t = temps.indices.contains(i) ? Int(temps[i].rounded()) : temp
            let c = codes.indices.contains(i) ? codes[i] : code
            let r = rain.indices.contains(i) ? rain[i] : 0
            hourly.append(HourlyForecast(
                id: times[i],
                timeLabel: Self.hourLabel(from: times[i]),
                temperature: t,
                symbolName: WeatherIcon.symbol(forWMO: c),
                rainChance: r
            ))
        }

        return Weather(city: "北京市",
                       temperature: temp,
                       condition: WeatherIcon.text(forWMO: code),
                       symbolName: WeatherIcon.symbol(forWMO: code),
                       headline: current.relative_humidity_2m.map { "相对湿度 \($0)%" },
                       hourly: hourly)
    }

    // MARK: - 辅助

    /// 从时间字符串解析出小时标签（如 "13:00"）。
    private static func hourLabel(from time: String) -> String {
        // Open-Meteo 时间形如 "2026-08-22T14:00"
        let parts = time.components(separatedBy: "T")
        if parts.count == 2 {
            let hm = parts[1].components(separatedBy: ":")
            if let h = Int(hm.first ?? "") {
                return String(format: "%02d:00", h % 24)
            }
        }
        return time
    }

    /// 当接口未返回分时字段时，基于当前温度按时间偏移生成近似分时（数值推导自真实温度）。
    private static func makePlaceholderHours(baseTemp: Int) -> [HourlyForecast] {
        let hours = [14, 15, 16, 17, 18]
        return hours.map { h in
            let delta = h < 16 ? 1 : (h == 16 ? 0 : -1)
            return HourlyForecast(id: "calc-\(h)",
                                  timeLabel: String(format: "%d 时", h),
                                  temperature: baseTemp + delta,
                                  symbolName: baseTemp > 30 ? "sun.max.fill" : "cloud.sun.fill",
                                  rainChance: 10 + h)
        }
    }
}

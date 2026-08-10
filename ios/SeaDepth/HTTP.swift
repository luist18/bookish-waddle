import Foundation

enum HTTP {
    /// Nominatim's usage policy requires a User-Agent identifying the app.
    static let userAgent = "SeaDepth-iOS/1.0 (personal project)"

    /// GETs `url` and decodes the JSON body, returning nil on any network,
    /// HTTP, or decoding failure — callers treat every failure as "no data"
    /// and fall through to the next source.
    static func fetchJSON<T: Decodable>(
        _ type: T.Type = T.self,
        from url: URL,
        timeout: TimeInterval
    ) async -> T? {
        var request = URLRequest(
            url: url,
            cachePolicy: .reloadIgnoringLocalCacheData,
            timeoutInterval: timeout
        )
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        guard
            let (data, response) = try? await URLSession.shared.data(for: request),
            let http = response as? HTTPURLResponse,
            (200..<300).contains(http.statusCode)
        else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }
}

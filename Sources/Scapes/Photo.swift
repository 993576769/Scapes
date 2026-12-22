import Foundation
import ImageIO

struct Photo: Decodable {
    struct Links: Decodable {
        let html: URL
        let download_location: URL?
    }
    struct User: Decodable {
        let name: String
        let links: Links
    }
    struct Images: Decodable {
        let raw: URL
        let regular: URL?
    }
    struct Location: Decodable { let name: String? }

    let id: String
    let description: String?
    let location: Location?
    let user: User
    let links: Links
    let urls: Images

    var filename: String {
        let safe = id.filter { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }
        return "Scapes-\(safe).jpg"
    }

    var caption: String? {
        let value = location?.name?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let value, !value.isEmpty {
            return value.components(separatedBy: CharacterSet(charactersIn: ",，")).first
        }
        return description
    }

    func preview(width: Int, height: Int) -> URL {
        guard var parts = URLComponents(url: urls.raw, resolvingAgainstBaseURL: false) else { return urls.raw }
        let sizing = ["w", "h", "q", "fit", "crop", "dpr", "fm", "auto"]
        var query = (parts.queryItems ?? []).filter { !sizing.contains($0.name) }
        query += [
            URLQueryItem(name: "w", value: String(width)),
            URLQueryItem(name: "h", value: String(height)),
            URLQueryItem(name: "fit", value: "crop"),
            URLQueryItem(name: "fm", value: "jpg"),
            URLQueryItem(name: "q", value: "90")
        ]
        parts.queryItems = query
        return parts.url ?? urls.raw
    }

    var original: URL {
        var parts = URLComponents(url: urls.raw, resolvingAgainstBaseURL: false)!
        var query = (parts.queryItems ?? []).filter { $0.name != "fm" && $0.name != "auto" }
        query.append(URLQueryItem(name: "fm", value: "jpg"))
        parts.queryItems = query
        return parts.url ?? urls.raw
    }
}

struct Failure: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}

struct Unsplash {
    let key: String
    var session: URLSession = .shared

    func random() async throws -> Photo {
        let url = URL(string: "https://api.unsplash.com/photos/random?orientation=landscape")!
        let data = try await request(url, authenticated: true)
        return try JSONDecoder().decode(Photo.self, from: data)
    }

    func download(_ photo: Photo) async throws -> Data {
        if let tracking = photo.links.download_location {
            _ = try await request(tracking, authenticated: true)
        }
        let data = try await request(photo.original, authenticated: false)
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetStatus(source) == .statusComplete,
              CGImageSourceGetType(source) as String? == "public.jpeg" else {
            throw Failure("下载的照片格式无效，请重试。")
        }
        return data
    }

    private func request(_ url: URL, authenticated: Bool) async throws -> Data {
        guard url.scheme == "https", !authenticated || url.host == "api.unsplash.com" else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 60)
        if authenticated {
            guard !key.isEmpty else { throw Failure("应用缺少 Unsplash 配置，请重新安装。") }
            request.setValue("Client-ID \(key)", forHTTPHeaderField: "Authorization")
        }
        let (data, response) = try await session.data(for: request)
        switch (response as? HTTPURLResponse)?.statusCode {
        case 200: return data
        case 401: throw Failure("Unsplash 授权失败，请联系开发者。")
        case 403, 429: throw Failure("Unsplash 限制了请求，请稍后重试。")
        default: throw URLError(.badServerResponse)
        }
    }
}

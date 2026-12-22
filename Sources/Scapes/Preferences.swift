import Foundation

struct Preferences {
    let key: String
    var seconds: Int
    var rotationEnabled: Bool { !key.isEmpty && seconds > 0 }

    static var accessKey: String {
        if let url = Bundle.main.url(forResource: "UnsplashAccessKey", withExtension: nil),
           let value = try? String(contentsOf: url, encoding: .utf8) {
            return value.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return ProcessInfo.processInfo.environment["UNSPLASH_ACCESS_KEY"] ?? ""
    }
}

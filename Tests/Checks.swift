import Foundation

final class FixtureProtocol: URLProtocol {
    static var allowFallback = false
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        let url = request.url!
        if url.host == "images.unsplash.com" {
            precondition(request.value(forHTTPHeaderField: "Authorization") == nil)
            if url.path == "/regular" && Self.allowFallback {
                let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
                client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
                let pixel = Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=")!
                client?.urlProtocol(self, didLoad: pixel)
                client?.urlProtocolDidFinishLoading(self)
            } else {
                client?.urlProtocol(self, didFailWithError: URLError(.cancelled))
            }
            return
        }
        precondition(url.query == "orientation=landscape")
        let code = request.value(forHTTPHeaderField: "Authorization") == "Client-ID test" ? 200 : 401
        let response = HTTPURLResponse(url: url, statusCode: code, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(Checks.fixture.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}

@main
struct Checks {
    static let fixture = """
        {"id":"a_b-1","location":{"name":"Kronplatz, Mareo, Autonomous Province of Bolzano"},"user":{"name":"Alex","links":{"html":"https://unsplash.com/@alex"}},
        "links":{"html":"https://unsplash.com/photos/a_b-1"},
        "urls":{"regular":"https://images.unsplash.com/regular","small":"https://images.unsplash.com/small","raw":"https://images.unsplash.com/raw?ixid=abc&auto=format&fm=png"}}
        """

    @MainActor static func main() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [FixtureProtocol.self]
        let session = URLSession(configuration: configuration)
        defer { session.invalidateAndCancel() }
        do {
            _ = try await Unsplash(key: "invalid", session: session).random()
            fatalError("Expected authentication failure")
        } catch is Failure {}
        let photo = try await Unsplash(key: "test", session: session).random()
        precondition(photo.caption == "Kronplatz")
        let retina = photo.preview(width: 776, height: 684)
        precondition(retina.query == "ixid=abc&w=776&h=684&fit=crop&fm=jpg&q=90")
        precondition(photo.filename == "Scapes-a_b-1.jpg")
        precondition(photo.original.query == "ixid=abc&fm=jpg")
        let screen = CGSize(width: 1440, height: 900)
        let panel = PreviewRequest.panelSize(screen: screen)
        precondition(panel == CGSize(width: 448, height: 280))
        for display in [CGSize(width: 1920, height: 1080), CGSize(width: 1080, height: 1920),
                        CGSize(width: 3440, height: 1440)] {
            let size = PreviewRequest.panelSize(screen: display)
            precondition(abs(size.width / size.height - display.width / display.height) < 0.001)
        }
        let request = PreviewRequest(photo: photo, size: panel, scale: 2)
        precondition(request.url.query?.contains("w=896&h=560") == true)
        let loader = PreviewLoader(session: session, delays: [.milliseconds(1), .milliseconds(2)])
        loader.load(request)
        for _ in 0..<100 where !loader.failed { try await Task.sleep(for: .milliseconds(10)) }
        precondition(loader.failed && loader.image == nil)
        FixtureProtocol.allowFallback = true
        loader.retry()
        for _ in 0..<100 where loader.image == nil { try await Task.sleep(for: .milliseconds(10)) }
        precondition(!loader.failed && loader.image != nil)
        let loaded = loader.image
        loader.load(request)
        precondition(loader.image === loaded)
        print("Preview cancellation, retry, fallback, cache and screen sizing checks passed.")
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let first = try Wallpaper.save(Data([1]), name: photo.filename, in: folder)
        let second = try Wallpaper.save(Data([2]), name: photo.filename, in: folder)
        let original = try Data(contentsOf: first)
        let copy = try Data(contentsOf: second)
        precondition(first != second && original == Data([1]) && copy == Data([2]))
        precondition(!Preferences(key: "test", seconds: 0).rotationEnabled)
        precondition(!Preferences(key: "", seconds: 60).rotationEnabled)
        precondition(Preferences(key: "test", seconds: 1800).rotationEnabled)
        print("Photo, download and rotation checks passed.")
    }
}

import AppKit
import Observation

struct PreviewRequest: Equatable {
    let url: URL
    let fallback: URL?

    init(photo: Photo, size: CGSize, scale: CGFloat) {
        url = photo.preview(width: Int(ceil(size.width * scale)), height: Int(ceil(size.height * scale)))
        fallback = photo.urls.regular
    }

    static func panelSize(screen: CGSize) -> CGSize {
        guard screen.width > 0, screen.height > 0 else { return CGSize(width: 448, height: 280) }
        let aspect = screen.width / screen.height
        let width = min(max(448, aspect * 222), screen.width * 0.9, aspect * min(560, screen.height * 0.8))
        return CGSize(width: width, height: width / aspect)
    }
}

// The menu bar window can disappear mid-request. Own the download independently
// of SwiftUI's view lifetime and keep only the current decoded image.
@MainActor @Observable
final class PreviewLoader {
    private(set) var image: NSImage?
    private(set) var failed = false
    private var request: PreviewRequest?
    @ObservationIgnored private var task: Task<Void, Never>?
    private let session: URLSession
    private let delays: [Duration]

    init(session: URLSession = .shared, delays: [Duration] = [.milliseconds(700), .seconds(2)]) {
        self.session = session
        self.delays = delays
    }

    func retry() {
        if let request { load(request) }
    }

    func load(_ next: PreviewRequest) {
        guard request != next || failed else { return }
        task?.cancel()
        request = next
        failed = false
        image = nil
        task = Task { [weak self, session, delays] in
            for attempt in 0...delays.count {
                do {
                    if attempt > 0 { try await Task.sleep(for: delays[attempt - 1]) }
                    try Task.checkCancellation()
                    let url = attempt == delays.count ? next.fallback ?? next.url : next.url
                    guard url.scheme == "https" else { throw URLError(.badURL) }
                    let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 12)
                    let (data, response) = try await session.data(for: request)
                    try Task.checkCancellation()
                    guard (response as? HTTPURLResponse)?.statusCode == 200,
                          let image = NSImage(data: data), image.isValid else {
                        throw URLError(.cannotDecodeContentData)
                    }
                    self?.image = image
                    return
                } catch {
                    // A superseded photo must never replace the new one. A cancelled
                    // network transfer without task cancellation is still retryable.
                    if Task.isCancelled { return }
                }
            }
            self?.failed = true
        }
    }
}

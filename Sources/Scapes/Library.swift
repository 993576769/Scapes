import SwiftUI

@MainActor @Observable
final class Library {
    var photo: Photo?
    let preview = PreviewLoader()
    var busy = false
    var error: String?
    var notice: String?
    var editing = false
    private(set) var preferences: Preferences
    @ObservationIgnored private var timer: Task<Void, Never>?

    init() {
        preferences = Preferences(key: Preferences.accessKey,
                                  seconds: UserDefaults.standard.integer(forKey: "interval"))
        schedule()
    }

    func configure(seconds: Int) throws {
        guard (0...31_536_000).contains(seconds) else {
            throw Failure("请输入 0 到 31536000 之间的秒数。")
        }
        preferences.seconds = seconds
        UserDefaults.standard.set(preferences.seconds, forKey: "interval")
        editing = false
        error = nil
        notice = nil
        schedule()
    }

    private func schedule() {
        timer?.cancel()
        let interval = preferences.seconds
        guard preferences.rotationEnabled else { return }
        timer = Task { [weak self] in
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(interval)) }
                catch { return }
                guard let self else { return }
                await self.perform(.rotate)
            }
        }
    }

    enum Action { case preview, download, apply, rotate }

    func run(_ action: Action) {
        Task { await perform(action) }
    }

    private func perform(_ action: Action) async {
        guard !busy else { return }
        busy = true
        error = nil
        notice = nil
        defer { busy = false }
        let client = Unsplash(key: preferences.key)
        do {
            let selected: Photo
            if action == .preview || action == .rotate {
                selected = try await client.random()
            } else if let photo {
                selected = photo
            } else { return }
            if action == .preview {
                photo = selected
                return
            }
            let data = try await client.download(selected)
            try Task.checkCancellation()
            if action == .download {
                _ = try Wallpaper.save(data, name: selected.filename, in: .downloadsDirectory)
                notice = "已保存到下载文件夹"
            } else {
                try Wallpaper.apply(data, name: selected.filename)
                photo = selected
                notice = "已更新桌面壁纸"
            }
        } catch is CancellationError {
            return
        } catch {
            self.error = error.localizedDescription
        }
    }
}

import AppKit
import Darwin

enum SingleInstance {
    // Keep the descriptor open for the life of the process. The kernel releases
    // the lock on exit (including crashes). Never unlink a live lock file.
    static func acquire(in directory: URL) throws -> FileHandle? {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let path = directory.appending(path: "instance.lock").path
        let fd = open(path, O_CREAT | O_RDWR | O_CLOEXEC | O_NOFOLLOW | O_EXLOCK | O_NONBLOCK, 0o600)
        if fd >= 0 { return FileHandle(fileDescriptor: fd, closeOnDealloc: true) }
        let code = errno
        if code == EWOULDBLOCK { return nil }
        throw POSIXError(POSIXErrorCode(rawValue: code) ?? .EIO)
    }
}

@main
enum ScapesLauncher {
    @MainActor static func main() throws {
        let id = Bundle.main.bundleIdentifier ?? "top.lazegull.scapes"
        let directory = URL.applicationSupportDirectory.appending(path: id)
        let lock = try SingleInstance.acquire(in: directory)
        // An older installation may already be running without a lock.
        let other = NSRunningApplication.runningApplications(withBundleIdentifier: id).first {
            $0.processIdentifier != getpid() && $0.isFinishedLaunching && !$0.isTerminated
        }
        guard let lock, other == nil else {
            other?.activate(options: [])
            return
        }
        withExtendedLifetime(lock) { ScapesApp.main() }
    }
}

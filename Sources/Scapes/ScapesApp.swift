import SwiftUI
import ServiceManagement

@main
struct ScapesApp: App {
    @State private var library = Library()

    var body: some Scene {
        MenuBarExtra("Scapes", systemImage: "mountain.2") {
            Panel(library: library)
        }
        .menuBarExtraStyle(.window)
    }
}

struct Panel: View {
    let library: Library

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Label("Scapes", systemImage: "mountain.2.fill")
                    .font(.headline)
                Spacer()
                if library.busy { ProgressView().controlSize(.small) }
                if !library.editing {
                    Button("设置", systemImage: "gearshape") {
                        library.error = nil
                        library.editing = true
                    }
                    .disabled(library.busy)
                    .help("设置")
                }
                Button("退出", systemImage: "power") { NSApp.terminate(nil) }
                    .keyboardShortcut("q")
                    .help("退出 Scapes")
            }
            .buttonStyle(.borderless)
            .labelStyle(.iconOnly)

            if library.editing {
                PreferencesView(library: library)
            } else {
                Gallery(library: library)
                    .onAppear {
                        if library.photo == nil && library.error == nil { library.run(.preview) }
                    }
            }
            if let error = library.error {
                Text(error).foregroundStyle(.red).font(.callout).fixedSize(horizontal: false, vertical: true)
            } else if let notice = library.notice, !library.editing {
                Label(notice, systemImage: "checkmark.circle").foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .frame(width: 396)
    }
}

struct Gallery: View {
    let library: Library

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Rectangle().fill(.quaternary).frame(height: 216)
                .overlay {
                    if let photo = library.photo {
                        AsyncImage(url: photo.urls.small) { phase in
                            switch phase {
                            case .success(let image): image.resizable().scaledToFill()
                            case .failure: Label("预览加载失败", systemImage: "photo.badge.exclamationmark")
                            default: ProgressView()
                            }
                        }
                    } else {
                        Image(systemName: "mountain.2").font(.largeTitle).foregroundStyle(.secondary)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 10))
            if let photo = library.photo {
                if let caption = photo.location?.name ?? photo.description {
                    Text(caption).font(.headline).lineLimit(2)
                }
                HStack(spacing: 4) {
                    Link(photo.user.name, destination: photo.user.links.html).lineLimit(1)
                    Text("·").foregroundStyle(.secondary)
                    Link("Unsplash", destination: photo.links.html)
                }.font(.callout)
            }
            HStack {
                Button("换一张", systemImage: "shuffle") { library.run(.preview) }
                Button("下载", systemImage: "arrow.down.to.line") { library.run(.download) }
                    .disabled(library.photo == nil)
                Spacer()
                Button("设为壁纸") { library.run(.apply) }
                    .buttonStyle(.borderedProminent)
                    .disabled(library.photo == nil)
            }
            .controlSize(.large)
            .disabled(library.busy)
        }
    }
}

struct PreferencesView: View {
    let library: Library
    @State private var seconds = "0"
    @State private var login = SMAppService.mainApp.status

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("自动更换壁纸")
                Spacer()
                TextField("0", text: $seconds).frame(width: 84).multilineTextAlignment(.trailing)
                Text("秒")
            }
            Text("填 0 关闭轮换。建议间隔至少 1800 秒。").font(.caption).foregroundStyle(.secondary)
            Toggle("登录时启动", isOn: Binding(get: { login == .enabled }, set: { enabled in
                do {
                    if enabled { try SMAppService.mainApp.register() }
                    else { try SMAppService.mainApp.unregister() }
                    library.error = nil
                } catch { library.error = error.localizedDescription }
                login = SMAppService.mainApp.status
            })).toggleStyle(.switch)
            if login == .requiresApproval {
                Button("在系统设置中允许登录项") { SMAppService.openSystemSettingsLoginItems() }
            }
            Divider()
            HStack {
                Button("返回") { library.editing = false; library.error = nil }
                Spacer()
                Button("保存") {
                    do {
                        try library.configure(seconds: Int(seconds) ?? -1)
                    } catch { library.error = error.localizedDescription }
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(library.busy)
            }
        }
        .textFieldStyle(.roundedBorder)
        .onAppear {
            seconds = String(library.preferences.seconds)
            login = SMAppService.mainApp.status
        }
    }
}

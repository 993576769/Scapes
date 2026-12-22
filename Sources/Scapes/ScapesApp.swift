import SwiftUI
import ServiceManagement

@main
struct ScapesApp: App {
    @NSApplicationDelegateAdaptor(Updates.self) private var updates
    @State private var library = Library()
    @AppStorage("appearance") private var appearance = Appearance.system

    var body: some Scene {
        MenuBarExtra("Scapes", systemImage: "mountain.2") {
            Panel(library: library)
                .environmentObject(updates)
                .preferredColorScheme(appearance.scheme)
        }
        .menuBarExtraStyle(.window)
    }
}

enum Appearance: String, CaseIterable {
    case system, light, dark

    var scheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

struct Panel: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let library: Library

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                if library.editing {
                    PreferencesView(library: library)
                        .padding(5)
                        .modifier(FrostedSurface(settings: true))
                        .padding(13)
                } else {
                    Gallery(library: library)
                        .onAppear {
                            if library.photo == nil && library.error == nil { library.run(.preview) }
                        }
                }
            }
            .frame(minHeight: 342)
            .background { backdrop }
            if let error = library.error {
                Label(error, systemImage: "exclamationmark.circle")
                    .foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
                    .padding(12)
            } else if let notice = library.notice, !library.editing {
                Label(notice, systemImage: "checkmark.circle")
                    .foregroundStyle(.secondary).padding(12)
            }
        }
        .font(.callout)
        .frame(width: 388)
        .background(.background)
    }

    private var backdrop: some View {
        Color(red: 0.07, green: 0.23, blue: 0.24)
            .overlay {
                if let photo = library.photo {
                    AsyncImage(url: photo.urls.small) { phase in
                        switch phase {
                        case .success(let image):
                            let photo = image.resizable().scaledToFill()
                            photo.overlay {
                                if !reduceTransparency {
                                    // Reuse the decoded preview so the glass keeps the photo’s colors.
                                    photo.blur(radius: library.editing ? 22 : 12, opaque: true)
                                        .mask(alignment: .bottom) {
                                            if library.editing {
                                                Rectangle()
                                            } else {
                                                LinearGradient(colors: [.clear, .black, .black],
                                                               startPoint: .top, endPoint: .bottom)
                                                    .frame(height: 86)
                                            }
                                        }
                                }
                            }
                        case .failure: Label("预览加载失败", systemImage: "photo")
                        default: ProgressView()
                        }
                    }.id(photo.id)
                } else if !library.busy {
                    Image(systemName: "mountain.2").font(.largeTitle)
                }
            }
            .foregroundStyle(.white)
            .tint(.white)
            .clipped()
            .accessibilityHidden(library.editing)
    }
}

private struct FrostedSurface: ViewModifier {
    var settings = false
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 21, style: .continuous)
        let highlight = Color.white.opacity(scheme == .dark ? 0.32 : 0.72)
        return content
            .background {
                if reduceTransparency {
                    shape.fill(.background)
                } else {
                    shape.fill(.ultraThinMaterial)
                        .opacity(settings ? 0.78 : 0.56)
                }
            }
            .overlay {
                shape.strokeBorder(
                    LinearGradient(colors: [highlight, .white.opacity(0.09), highlight.opacity(0.6)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 0.8
                ).allowsHitTesting(false)
            }
            .shadow(color: .black.opacity(0.16), radius: 9, y: 4)
    }
}

private struct ActionStyle: ButtonStyle {
    var primary = false
    @Environment(\.isEnabled) private var enabled
    @Environment(\.colorScheme) private var scheme

    func makeBody(configuration: Configuration) -> some View {
        let ink = Color(red: 0.07, green: 0.28, blue: 0.27)
        let mint = Color(red: 0.61, green: 0.89, blue: 0.82)
        let dark = scheme == .dark
        let shape = RoundedRectangle(cornerRadius: 11, style: .continuous)
        return configuration.label
            .font(.system(size: 14, weight: .semibold))
            .frame(minWidth: 42, maxWidth: primary ? .infinity : nil, minHeight: 38)
            .foregroundStyle(primary ? (dark ? ink : .white) : Color.primary)
            .background(primary ? (dark ? mint : ink) : Color.white.opacity(dark ? 0.15 : 0.46), in: shape)
            .overlay(shape.strokeBorder(Color.primary.opacity(0.06)))
            .contentShape(shape)
            .opacity(enabled ? (configuration.isPressed ? 0.7 : 1) : 0.45)
    }
}

struct Gallery: View {
    @EnvironmentObject private var updates: Updates
    let library: Library

    var body: some View {
        VStack(spacing: 0) {
            details
                .foregroundStyle(.white)
                .tint(.white)
            HStack(spacing: 10) {
                Button("换一张", systemImage: "shuffle") { library.run(.preview) }
                    .labelStyle(.iconOnly).help("换一张")
                Button("下载", systemImage: "arrow.down.to.line") { library.run(.download) }
                    .labelStyle(.iconOnly).help("下载").disabled(library.photo == nil)
                Button("设为壁纸", systemImage: "desktopcomputer") { library.run(.apply) }
                    .buttonStyle(ActionStyle(primary: true)).disabled(library.photo == nil)
            }
            .buttonStyle(ActionStyle())
            .padding(9)
            .modifier(FrostedSurface())
            .padding([.horizontal, .bottom], 13)
            .disabled(library.busy)
        }
        .background {
            LinearGradient(stops: [
                .init(color: .black.opacity(0.5), location: 0),
                .init(color: .clear, location: 0.35),
                .init(color: .black.opacity(0.7), location: 0.78),
                .init(color: .clear, location: 1)
            ], startPoint: .top, endPoint: .bottom)
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Image(systemName: "mountain.2.fill")
                Text("Scapes").font(.system(size: 14, weight: .semibold, design: .rounded))
                Spacer()
                if library.busy { ProgressView().controlSize(.small) }
                Menu {
                    Button("设置", systemImage: "gearshape") {
                        library.error = nil
                        library.editing = true
                    }.disabled(library.busy)
                    Button("检查更新…", systemImage: "arrow.triangle.2.circlepath", action: updates.check)
                        .disabled(!updates.canCheck)
                    Divider()
                    Text("Scapes \(updates.version)")
                    Button("退出 Scapes", systemImage: "power") { NSApp.terminate(nil) }
                        .keyboardShortcut("q")
                } label: {
                    Image(systemName: "ellipsis").font(.system(size: 15, weight: .bold))
                        .frame(width: 31, height: 31)
                        .background(.black.opacity(0.34), in: Circle())
                }
                .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                .accessibilityLabel("更多").help("更多")
            }
            Spacer()
            if let photo = library.photo {
                if let caption = photo.location?.name ?? photo.description {
                    Text(caption).font(.system(size: 24, weight: .semibold, design: .rounded))
                        .lineLimit(2)
                }
                HStack(spacing: 7) {
                    Link(photo.user.name, destination: photo.user.links.html).lineLimit(1)
                    Text("/").opacity(0.6)
                    Link("Unsplash", destination: photo.links.html)
                }
                .buttonStyle(.plain).font(.system(size: 12, weight: .medium))
            }
        }
        .shadow(color: .black.opacity(0.45), radius: 3, y: 1)
        .padding(17)
    }
}

struct PreferencesView: View {
    @EnvironmentObject private var updates: Updates
    let library: Library
    @AppStorage("appearance") private var appearance = Appearance.system
    @State private var seconds = "0"
    @State private var login = SMAppService.mainApp.status

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Button("返回", systemImage: "chevron.left") {
                    library.editing = false
                    library.error = nil
                }.labelStyle(.iconOnly).buttonStyle(.plain).help("返回")
                Text("设置").font(.title3.bold())
            }
            Picker("外观", selection: $appearance) {
                Text("跟随系统").tag(Appearance.system)
                Text("浅色").tag(Appearance.light)
                Text("暗色").tag(Appearance.dark)
            }.pickerStyle(.segmented)
            Divider()
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Label("自动更换壁纸", systemImage: "clock.arrow.circlepath")
                    Spacer()
                    TextField("0", text: $seconds).frame(width: 84)
                        .multilineTextAlignment(.trailing).textFieldStyle(.roundedBorder)
                        .accessibilityLabel("轮换间隔（秒）")
                    Text("秒")
                }
                Text("填 0 关闭轮换，建议间隔至少 1800 秒。")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Toggle(isOn: Binding(get: { login == .enabled }, set: setLogin)) {
                Label("登录时启动", systemImage: "power").frame(maxWidth: .infinity, alignment: .leading)
            }.toggleStyle(.switch)
            if login == .requiresApproval {
                Button("在系统设置中允许登录项") { SMAppService.openSystemSettingsLoginItems() }
            }
            Toggle(isOn: Binding(get: { updates.checksDaily }, set: updates.setDailyChecks)) {
                Label("每日检查更新", systemImage: "arrow.triangle.2.circlepath")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }.toggleStyle(.switch)
            Button("保存间隔并返回") {
                do { try library.configure(seconds: Int(seconds) ?? -1) }
                catch { library.error = error.localizedDescription }
            }
            .buttonStyle(ActionStyle(primary: true))
            .keyboardShortcut(.defaultAction)
            .disabled(library.busy)
        }
        .padding(18)
        .onAppear {
            seconds = String(library.preferences.seconds)
            login = SMAppService.mainApp.status
        }
    }

    private func setLogin(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
            library.error = nil
        } catch { library.error = error.localizedDescription }
        login = SMAppService.mainApp.status
    }
}

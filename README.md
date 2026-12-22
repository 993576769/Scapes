# Scapes

macOS 14 及以上的原生菜单栏壁纸应用，使用 SwiftUI、AppKit 和 Swift Package Manager，无第三方依赖。

## 开发与运行

安装 Apple Command Line Tools（Swift 5.10 或更新版本），在本地未跟踪的 .env 文件中设置 `UNSPLASH_ACCESS_KEY`，然后在项目根目录执行 `make run`。也可以在 Xcode 中打开 `Package.swift`，正式测试登录项时请使用打包后的应用。

| 命令 | 用途 |
| --- | --- |
| `make check` | 离线检查照片解析、文件保存和轮换设置 |
| `make app` | 生成当前架构的 `.build/Scapes.app` |
| `make run` | 打包并打开应用 |
| `make zip` | 生成当前架构的压缩包 |
| `make universal` | 生成 Intel 和 Apple Silicon 通用包 |

本地构建使用临时签名。发布给其他用户前需另行处理 Developer ID 签名和公证。

## 使用

1. 在菜单栏点击山形图标。发布版直接加载照片，无需用户配置密钥。
2. “换一张”仅更新预览。“下载”保存到下载文件夹。“设为壁纸”更新当前主屏幕的桌面。
3. 轮换间隔以秒为单位，默认 0 表示关闭。开启后仅在应用运行时生效，建议至少间隔 1800 秒以减少 API 用量。
4. 如需登录时启动，先把应用复制到“应用程序”文件夹，再从该位置启动并开启登录项。

壁纸文件位于 `~/Library/Application Support/Scapes/Wallpapers`，保留最近 10 张和当前连接的显示器正在使用的壁纸。下载文件夹中的照片不参与清理。

## 自动发布

在仓库 Actions Secrets 中设置 `UNSPLASH_ACCESS_KEY`。构建时会把 Access Key 写入应用资源并签名，缺失时构建失败。该值可从客户端读取，切勿填入 Unsplash Secret Key。更换 Access Key 后需要重新发布。

在 `Resources/Info.plist` 中更新 `CFBundleShortVersionString`（例如 `0.1.0`），提交并推送到 `release` 分支。GitHub Actions 将为本次提交创建对应的 `v0.1.0` 标签并直接发布 GitHub Release。后续每个新版本都需更新版本号。

也可以推送与应用版本一致的 `v主版本.次版本.修订号` 标签，或在 Actions 中手动运行 Release Scapes。以上操作都会公开发布。相同提交已有正式发布时会跳过，版本标签指向其他提交时会停止，避免覆盖旧版本。

流程使用仓库内置的 `GITHUB_TOKEN`，需要允许 Actions 写入仓库内容。离线测试、双架构编译、签名检查和压缩包校验通过后，流程自动生成发布说明，附上通用 ZIP 包及 SHA-256 校验文件。发布包使用临时签名，未经 Apple 公证。

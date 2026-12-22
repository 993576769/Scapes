<p align="center"><strong>简体中文</strong> · <a href="README.en.md">English</a></p>

<p align="center">
  <img src="docs/images/scapes.svg" width="100%" alt="Scapes · macOS 菜单栏壁纸应用">
</p>

<p align="center">
  <strong>在菜单栏里挑一张 Unsplash 照片，或让桌面每隔一段时间换个风景。</strong>
</p>

<p align="center">
  macOS 14+　 · 　Apple Silicon 与 Intel　 · 　SwiftUI + AppKit
</p>

<p align="center">
  <a href="#安装">安装</a>　 · 　<a href="#自动更换壁纸">外观与轮换</a>　 · 　<a href="#开发与发布">开发与发布</a>
</p>

## 选一张壁纸

点击菜单栏的取景器图标，Scapes 会加载一张横向照片。发布版无需填写 API Key。

预览窗口会匹配所在屏幕的宽高比。图片加载失败时，Scapes 会自动重试两次。如果仍未显示，点击「重新加载」或重新打开窗口即可重试同一张照片。

<p align="center">
  <img src="docs/images/preview.png" width="47%" alt="浅色模式下预览布莱埃斯湖">
  <img src="docs/images/preview-dark.png" width="47%" alt="暗色模式下预览布莱埃斯湖">
  <br>
  <sub>布莱埃斯湖 · <a href="https://unsplash.com/photos/brown-house-near-body-of-water-zAjdgNXsMeg">Luca Bravo / Unsplash</a></sub>
</p>

| 想做什么 | 点击 |
| --- | --- |
| 再看一张，保留当前桌面 | 随机图标 · **换一张** |
| 保存原图到「下载」文件夹，保留当前桌面 | 向下箭头 · **下载** |
| 把预览中的照片用作主屏幕桌面背景 | **设为壁纸** |

## 安装

### Homebrew

通过 [Scapes Tap](https://github.com/993576769/homebrew-tap) 安装，Homebrew 会自动选择对应芯片的安装包。

```sh
brew install --cask 993576769/tap/scapes
```

### 手动下载

1. 在 [GitHub Releases](https://github.com/993576769/Scapes/releases/latest) 选择一个 ZIP 包。Apple 芯片选 `arm64`，Intel 芯片选 `x86_64`，不确定时选 `universal`。
2. 解压后，将 `Scapes.app` 拖入「应用程序」文件夹并打开。
3. 在屏幕顶部的菜单栏找到取景器图标。Scapes 不在程序坞显示图标。

> 当前构建使用临时签名，未经 Apple 公证。macOS 首次打开时可能会拦截应用。

## 应用内更新

从 v0.1.3 起，点击 **··· → 检查更新…** 查看新版说明并选择是否安装。默认每天检查一次，可在「设置」关闭「每日检查更新」。Sparkle 会验证更新信息和安装包的签名，安装后重启 Scapes。应用内升级统一使用通用包。

v0.1.2 及更早版本需要先手动升级一次。通过 Homebrew 安装时，建议使用 `brew update && brew upgrade --cask scapes` 保持安装记录一致。

## 自动更换壁纸

点击右上角的 **··· → 设置**。外观默认跟随系统，也可切换为浅色或暗色。

在「自动更换壁纸」中输入秒数并保存。填 `1800` 表示每半小时换一次，填 `3600` 表示每小时换一次。默认值 `0` 关闭轮换。

<p align="center">
  <img src="docs/images/settings-light.png" width="47%" alt="浅色设置面板">
  <img src="docs/images/settings.png" width="47%" alt="暗色设置面板">
</p>

轮换只在 Scapes 运行时生效。建议间隔至少半小时，以减少 Unsplash API 请求。开启「登录时启动」后，每次登录 Mac 都会自动启动 Scapes。

<details>
<summary>壁纸存在哪里？</summary>

Scapes 将桌面壁纸保存在 `~/Library/Application Support/Scapes/Wallpapers`，保留最近 10 张及当前连接的显示器正在使用的壁纸。手动下载到「下载」文件夹的照片不会被清理。

</details>

## 开发与发布

<details>
<summary><strong>从源码运行</strong> · Swift 5.10 或更新版本</summary>

安装 Apple Command Line Tools，在项目根目录创建未跟踪的 `.env` 文件，填入 [Unsplash Access Key](https://unsplash.com/developers)。

```dotenv
UNSPLASH_ACCESS_KEY=your_access_key
```

执行 `make run` 打包并打开应用。也可以在 Xcode 中打开 [Package.swift](Package.swift)，在运行方案的环境变量中设置同名变量。测试登录项时请使用打包后的应用。

| 命令 | 用途 |
| --- | --- |
| `make check` | 离线检查照片解析、文件保存和轮换设置 |
| `make app` | 构建当前架构的 `.build/Scapes.app` |
| `make run` | 构建并启动应用 |
| `make zip` | 打包当前架构的应用 |
| `make universal` | 构建并校验兼容 Apple Silicon 和 Intel 的通用包 |
| `make release` | 同时生成通用包和两个独立架构的 ZIP 包 |

</details>

<details>
<summary><strong>自动发布</strong> · GitHub Actions</summary>

1. 在仓库的 Actions Secrets 中设置 `UNSPLASH_ACCESS_KEY`。构建时会将它写入应用资源，缺失时构建失败。**客户端可以读取这个值，切勿填入 Unsplash Secret Key。** 更换 Access Key 后需要重新发布。
2. 在 [Resources/Info.plist](Resources/Info.plist) 中同时递增版本号 `CFBundleShortVersionString` 和构建号 `CFBundleVersion`，添加 `ReleaseNotes/<版本号>.html` 中英文更新说明。
3. 提交并推送到 `release` 分支。[Release Scapes 工作流](.github/workflows/release.yml) 会创建对应标签（如 `v0.1.3`）并公开发布。也可推送与版本号匹配的标签，或在 Actions 中手动运行工作流。

[Sparkle](https://sparkle-project.org/documentation/) 的专用更新私钥保存在发布者的 macOS 钥匙串和 Actions Secret `SPARKLE_PRIVATE_KEY` 中。应用内只包含对应的公钥 `SUPublicEDKey`。本地可在 `make release` 后执行 `make appcast`，使用钥匙串账户 `top.lazegull.scapes.sparkle` 签名并校验。请妥善备份密钥。独立分发的 fork 需要换用自己的密钥、应用标识、更新源和下载地址。

每次正式发布都要附带已签名的 `appcast.xml`，客户端从最新 Release 读取它。可选的 `HOMEBREW_TAP_TOKEN` 只需对 `993576769/homebrew-tap` 有 Contents 读写权限。未配置时，发布后在本地使用同一批已发布的 ZIP 执行 `bash Scripts/update-tap.sh`。

工作流使用内置的 `GITHUB_TOKEN`，需要仓库内容写入权限。离线测试、双架构编译、签名及压缩包校验通过后，工作流生成发布说明，上传两个分架构包、通用包及各自的 SHA-256 校验文件。相同提交已有正式发布时会跳过，版本标签指向其他提交时会停止。

</details>

# 随车听

用 Mac 切换车载音响，或者给只认 U 盘的老车机准备一批 MP3。应用用 SwiftUI 编写，音频转换在本机完成。

![随车听的实时播放页面，展示输出选择和手机扫码入口](docs/playback.png)

## 选一种接法

| 车机支持 | 怎么用 |
| --- | --- |
| 蓝牙音乐 | 先在 macOS 配对车机，再到「实时播放」选择它。手机也可以扫码打开示例单曲，直接连车机播放。 |
| AUX | 用音频线连接 Mac 耳机口和车机 AUX，切换车机音源，再选择耳机输出。 |
| U 盘 | 在「车载 MP3」中拖入本地音频，点「导出到…」选择 U 盘。建议先导出一首试播。 |
| 只有收音机 | 另配蓝牙 FM 发射器，让收音机和发射器使用同一空闲频率。 |

「实时播放」切换的是 Mac 的默认媒体输出，其他使用默认设备的应用也会一起切换。随车听不改变音量、不录音，也不会在退出时自动切回原来的设备。

## 给老车机导出 MP3

- 支持普通的单声道或双声道 MP3、WAV、FLAC、M4A、AAC 和 AIFF。具体编码需受 macOS 支持。
- 统一输出 44.1 kHz、192 kbps 固定码率的立体声 MP3。已有 MP3 也会重新编码，建议保留原件。
- 默认从 `001.mp3` 开始编号，遇到同名文件自动跳过。取消时清理正在写入的文件，已完成的文件保留。
- 关闭数字命名可以保留原文件名中的曲名。不同车机对文件系统、文件名和码率的支持各异。

![车载 MP3 的本地文件导出页面](docs/export.png)

仅处理你有权转换的无保护音频。应用里的《我还想她》是外部曲目链接和本地生成的二维码。仓库不含歌曲、歌词或专辑封面，程序不提取 Apple Music 订阅下载包，也不上传音频。点击外部链接时会访问对应的音乐服务。

## 在 Mac 上构建

需要 macOS 14 或更新版本和包含 Swift 编译器的 Xcode Command Line Tools。已在 Apple Silicon 上测试，构建脚本使用当前机器的架构。

```sh
git clone https://github.com/GuoDianTao/suicheting.git
cd suicheting
make test
make run
```

如果还没有命令行工具，可先运行 `xcode-select --install`。首次构建会从上游下载 LAME 4.1，校验 SHA-256 后编译动态库。依赖缓存在 `.build/`，无需全局安装。离线构建可预先准备原始源码包，再运行 `LAME_ARCHIVE=/path/to/lame-4.1.tar.gz make build`。

| 命令 | 用途 |
| --- | --- |
| `make build` | 编译并在本机签名，生成 `.build/随车听.app` |
| `make run` | 构建并启动 |
| `make test` | 用临时生成的测试脉冲验证编码、解码、空文件、防覆盖和取消。只读枚举输出设备 |
| `make package` | 将应用及第三方许可、源码打包为 `.build/suicheting-<架构>.zip` |
| `make clean` | 清理构建产物和依赖缓存 |

构建使用本地临时签名，未经 Apple 公证。测试不依赖音乐资料库，不会切换输出设备。蓝牙、AUX 和 U 盘播放仍需结合具体车机验证。

## 参与开发

- `Sources/AudioRouter.swift` 负责读取和切换 Core Audio 输出。
- `Sources/Export.swift` 管理批量任务、文件命名和取消。`Sources/MP3Encoder.swift` 用 AudioToolbox 解码，通过独立的 LAME 动态库编码。
- `Sources/Artwork.swift` 包含界面插画和示例曲目链接，`scripts/Icon.swift` 绘制图标。
- 修改后请运行 `make test` 和 `make build`。反馈车机兼容性时，请注明车机型号、输入方式和系统版本，无需上传歌曲。

## 许可证

应用源码和原创图形按 [MIT](LICENSE) 许可。LAME 采用独立的 [LGPL-2.0-or-later](Licenses/LAME/COPYING) 许可。构建、再分发和替换动态库的说明见[第三方软件声明](THIRD_PARTY_NOTICES.md)。

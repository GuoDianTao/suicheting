# 第三方软件声明

随车听通过动态加载 [LAME 4.1](https://lame.sourceforge.io/) 将本地音频编码为 MP3。LAME 的著作权归原作者与贡献者所有，具体署名见各源文件。LAME 按 GNU Library General Public License 第 2 版或更新版本（`LGPL-2.0-or-later`）授权。

- [上游许可证全文](Licenses/LAME/COPYING)
- [上游使用说明](Licenses/LAME/LICENSE)
- [动态库重建与替换步骤](Licenses/LAME/README.txt)

## 构建和校验

仓库只保留脚本和许可证文本。在 Mac 上安装 Xcode 命令行工具后，运行 `bash scripts/build-lame.sh`。脚本会下载 [LAME 官方源码包](https://downloads.sourceforge.net/project/lame/lame/4.1/lame-4.1.tar.gz)，核对 SHA-256，再编译当前架构的动态库。构建过程不会将库安装到系统目录。

原始源码包 `lame-4.1.tar.gz` 的 SHA-256 为 `9e429838b6f7d222c1c8b13aba22adf51a3dbb5e85ef835a1a9dc3d17967bb11`。

再次构建时，脚本会优先使用 `.build/lame/lame-4.1.tar.gz`。如需离线构建，也可以通过环境变量指定本地的原始源码包，脚本会校验同一摘要。

```sh
LAME_ARCHIVE="$HOME/Downloads/lame-4.1.tar.gz" bash scripts/build-lame.sh
```

## 分发与替换

分发应用时，请将 `.build/lame/libmp3lame.dylib` 放入应用包的 `Contents/Frameworks/`，并将 `.build/lame/LAME/` 整个目录放入 `Contents/Resources/LAME/`。该目录包含许可证、重建说明和用于编译动态库的源码、头文件及构建脚本。

随附的 `lame-4.1-source.tar.gz` 省略了上游的两个测试音频和一份与编译无关的说明文件，编码器代码保持原样。随附源码包可以按上方的重建步骤独立编译。原始下载包和随附源码包的摘要不同。

你可以修改该库、用兼容版本替换它，并可为调试这些修改而对应用进行逆向工程。

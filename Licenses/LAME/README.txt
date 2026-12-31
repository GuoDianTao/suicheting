随车听使用 LAME 4.1 编码 MP3。该库独立于应用程序，按 GNU Library General Public License 第 2 版或更新版本授权。原始许可证见 COPYING 和 LICENSE。随附源码、头文件和构建脚本，未改动编码器代码。你可以替换该库，并可为调试修改后的库而进行逆向工程。

This application uses LAME 4.1 for MP3 encoding.
Copyright © the LAME authors and contributors. See individual source files.
LAME is a separate dynamic library under the GNU Library General Public License,
version 2 or any later version (LGPL-2.0-or-later). See COPYING and LICENSE.
You may modify and replace the library and reverse engineer the application
to debug those modifications.

Project website  https://lame.sourceforge.io/
Upstream archive  https://downloads.sourceforge.net/project/lame/lame/4.1/lame-4.1.tar.gz
Upstream SHA-256  9e429838b6f7d222c1c8b13aba22adf51a3dbb5e85ef835a1a9dc3d17967bb11

The bundled lame-4.1-source.tar.gz contains the unmodified library sources,
headers and build system. Two audio fixtures and AGENTS.md, which are not
required to build the library, have been omitted from the upstream archive.
The checksum above applies only to the original download.

To rebuild on macOS with Xcode Command Line Tools, copy the bundled source
archive into an empty writable directory and run these commands there.

tar xzf lame-4.1-source.tar.gz
mkdir build && cd build
export MACOSX_DEPLOYMENT_TARGET=14.0
export CC=clang
../lame-4.1/configure --disable-static --enable-shared --disable-frontend --disable-decoder --prefix=/usr/local
make -j4 -C libmp3lame
cp libmp3lame/.libs/libmp3lame.0.dylib libmp3lame.dylib
install_name_tool -id @rpath/libmp3lame.dylib libmp3lame.dylib
codesign --force --sign - libmp3lame.dylib

No installation under /usr/local is necessary. Replace the library at
Contents/Frameworks/libmp3lame.dylib inside a separate copy of the app.
Sign that copy locally with the following command, adjusting the path.

codesign --force --sign - "/path/to/YourCopy.app"

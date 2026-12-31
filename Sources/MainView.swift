import AppKit
import Combine
import SwiftUI
import UniformTypeIdentifiers

// Some command-line SDKs ship the SwiftUI.State macro declaration without its plugin.
// Naming the property wrapper explicitly also works on those toolchains.
typealias LocalState<Value> = SwiftUI.State<Value>

struct KeyButton: ButtonStyle {
    var bg: Color = teal
    var fg: Color = .white
    @Environment(\.isEnabled) var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 13, weight: .semibold))
            .foregroundStyle(fg).padding(.horizontal, 15).frame(height: 35)
            .background(bg.opacity(configuration.isPressed ? 0.76 : 1), in: RoundedRectangle(cornerRadius: 10))
            .contentShape(Rectangle()).opacity(enabled ? 1 : 0.42)
    }
}
struct TextButton: ButtonStyle {
    var color: Color = teal
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 13, weight: .medium))
            .foregroundStyle(color).opacity(configuration.isPressed ? 0.5 : 1)
            .padding(.vertical, 5).contentShape(Rectangle())
    }
}

struct Hero: View {
    @Binding var page: HelpPage?
    var body: some View {
        ZStack(alignment: .leading) {
            Coast()
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                    Image(systemName: "music.note")
                    Text("Apple Music")
                }.font(.system(size: 13, weight: .medium)).foregroundStyle(Color(rgb: 0xafcfce))
                Text("我还想她").font(.system(size: 33, weight: .bold)).padding(.top, 7)
                Text("林俊杰   ·   JJ陆   ·   2008").font(.system(size: 14, weight: .medium)).padding(.top, 3)
                    .foregroundStyle(Color(rgb: 0xcee3df))
                HStack(spacing: 10) {
                    Button {
                        openAddress(songLink)
                    } label: {
                        Label("打开单曲", systemImage: "arrow.up.right")
                    }.buttonStyle(KeyButton(bg: .white, fg: ink))
                    Button {
                        page = .phone
                    } label: {
                        Label("手机扫码", systemImage: "qrcode")
                    }.buttonStyle(KeyButton(bg: .white.opacity(0.15)))
                }.padding(.top, 19)
            }.foregroundStyle(.white).padding(.leading, 28)
        }.frame(height: 202).clipShape(RoundedRectangle(cornerRadius: 18))
    }
}
struct RoutesView: View {
    @Binding var page: HelpPage?
    @LocalState private var devices = AudioRouter.devices()
    @LocalState private var current = AudioRouter.current()
    @LocalState private var switching: UInt32?
    private let timer = Timer.publish(every: 1.5, on: .main, in: .common).autoconnect()
    func sync() {
        let live = AudioRouter.devices()
        if devices != live { devices = live }
        let active = AudioRouter.current()
        if active != current { current = active }
    }
    func select(_ destination: AudioDestination) {
        guard switching == nil, destination.id != current else { return }
        guard AudioRouter.devices().contains(where: { $0.id == destination.id && $0.uid == destination.uid })
        else {
            sync()
            showNotice("设备已断开", "请重新连接输出设备。")
            return
        }
        do {
            try AudioRouter.select(destination.id)
            switching = destination.id
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {
                sync()
                switching = nil
                if current != destination.id {
                    showNotice("暂未切换输出", "请检查设备连接，或前往系统设置的“声音”中选择。")
                }
            }
        } catch {
            sync()
            showNotice("切换失败", error.localizedDescription)
        }
    }
    func deviceRow(_ device: AudioDestination) -> some View {
        let active = current == device.id
        let symbol =
            device.isBluetooth
            ? "hifispeaker"
            : (device.isHeadphone
                ? "cable.connector" : (device.kind == "内置扬声器" ? "laptopcomputer" : "speaker.wave.2"))
        return Button {
            select(device)
        } label: {
            HStack(spacing: 13) {
                Image(systemName: symbol).font(.system(size: 18, weight: .medium))
                    .foregroundStyle(active ? teal : muted)
                    .frame(width: 40, height: 40).background(
                        active ? Color(rgb: 0xe1f3eb) : paper, in: RoundedRectangle(cornerRadius: 11))
                VStack(alignment: .leading, spacing: 3) {
                    Text(device.name).font(.system(size: 14, weight: .semibold)).foregroundStyle(ink).lineLimit(1)
                    Text(device.kind).font(.system(size: 12)).foregroundStyle(muted)
                }
                Spacer()
                if switching == device.id {
                    ProgressView().controlSize(.small)
                } else if active {
                    Label("当前输出", systemImage: "checkmark.circle.fill").foregroundStyle(teal).font(
                        .system(size: 13, weight: .medium))
                } else {
                    Text("切换到此设备").font(.system(size: 13, weight: .medium)).foregroundStyle(teal)
                }
            }.padding(.horizontal, 17).frame(height: 69).contentShape(Rectangle())
        }.buttonStyle(.plain).allowsHitTesting(!active && switching == nil)
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Hero(page: $page)
            HStack(spacing: 16) {
                Text("Mac 声音输出").font(.system(size: 18, weight: .semibold)).foregroundStyle(ink)
                Spacer()
                Button {
                    openAddress("x-apple.systempreferences:com.apple.BluetoothSettings")
                } label: {
                    HStack(spacing: 4) {
                        Text("蓝牙设置")
                        Image(systemName: "arrow.up.right").font(.system(size: 11))
                    }
                }.buttonStyle(TextButton())
                Button {
                    sync()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }.buttonStyle(TextButton()).help("刷新输出设备").accessibilityLabel("刷新输出设备")
            }.padding(.top, 18).padding(.bottom, 10)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(devices) { device in
                        deviceRow(device)
                        if device.id != devices.last?.id { Divider().padding(.horizontal, 16) }
                    }
                    if devices.isEmpty || !devices.contains(where: { $0.id == current }) {
                        HStack {
                            Text("当前输出不在设备列表中。").foregroundStyle(muted)
                            Spacer()
                            Button("声音设置") {
                                openAddress("x-apple.systempreferences:com.apple.Sound-Settings.extension")
                            }.buttonStyle(TextButton())
                        }.padding(.horizontal, 17).frame(height: 54)
                    }
                    if !devices.contains(where: { $0.isBluetooth || $0.isHeadphone }) {
                        if !devices.isEmpty { Divider().padding(.horizontal, 16) }
                        HStack(spacing: 13) {
                            Image(systemName: "car.side").font(.system(size: 19)).foregroundStyle(muted).frame(
                                width: 40, height: 40)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("连接车机后，在这里选择设备").foregroundStyle(ink).font(.system(size: 14, weight: .medium))
                                Text("配对车载蓝牙，或用音频线连接 Mac 耳机口和车上的 AUX。").font(.system(size: 12)).foregroundStyle(
                                    muted)
                            }
                            Spacer()
                            Button("连接指南") { page = .guide }.buttonStyle(TextButton())
                        }.padding(.horizontal, 17).frame(height: 77)
                    }
                }
            }.background(Color.white, in: RoundedRectangle(cornerRadius: 15))
                .overlay(RoundedRectangle(cornerRadius: 15).stroke(line, lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 15))
            HStack(spacing: 6) {
                Image(systemName: "speaker.wave.2")
                Text("切换后，使用系统默认输出的 App 都会随之切换。")
                Spacer()
                Button("声音设置") { openAddress("x-apple.systempreferences:com.apple.Sound-Settings.extension") }
                    .buttonStyle(TextButton(color: muted))
            }.font(.system(size: 12)).foregroundStyle(muted).padding(.top, 11)
        }.onReceive(timer) { _ in sync() }.onAppear(perform: sync)
    }
}

struct ExportView: View {
    @ObservedObject var model: MediaModel
    @LocalState private var targeted = false
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("导出车载 MP3").font(.system(size: 22, weight: .semibold)).foregroundStyle(ink)
                    Text("44.1 kHz   ·   192 kbps 恒定码率   ·   立体声").font(.system(size: 13, weight: .medium))
                        .foregroundStyle(muted)
                }
                Spacer()
                if !model.files.isEmpty {
                    Button("清空列表") { model.clear() }.buttonStyle(TextButton(color: muted)).disabled(model.busy)
                    Button {
                        model.chooseFiles()
                    } label: {
                        Label("添加歌曲", systemImage: "plus")
                    }.buttonStyle(KeyButton()).disabled(model.busy)
                }
            }.padding(.bottom, 18)
            Group {
                if model.files.isEmpty {
                    VStack(spacing: 10) {
                        Spacer()
                        Image(systemName: "music.note.list").font(.system(size: 28, weight: .medium))
                            .foregroundStyle(teal)
                            .frame(width: 62, height: 62).background(
                                Color(rgb: 0xe1f3eb), in: RoundedRectangle(cornerRadius: 18))
                        Text("把本地歌曲拖到这里").font(.system(size: 18, weight: .semibold)).foregroundStyle(ink)
                        Text("支持 MP3、WAV、FLAC、M4A、AAC 和 AIFF").foregroundStyle(muted)
                        Button {
                            model.chooseFiles()
                        } label: {
                            Label("选择音频文件", systemImage: "plus")
                        }.buttonStyle(KeyButton()).padding(.top, 7)
                        Spacer()
                    }.frame(maxWidth: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(model.files, id: \.self) { url in
                                HStack(spacing: 13) {
                                    Image(systemName: "music.note").foregroundStyle(teal).frame(
                                        width: 32, height: 32
                                    ).background(paper, in: RoundedRectangle(cornerRadius: 9))
                                    Text(url.lastPathComponent).lineLimit(1).truncationMode(.middle)
                                        .foregroundStyle(ink).font(.system(size: 13, weight: .medium))
                                    Spacer()
                                    if let output = model.exported[url] {
                                        Button {
                                            NSWorkspace.shared.activateFileViewerSelecting([output])
                                        } label: {
                                            Label(output.lastPathComponent, systemImage: "checkmark.circle.fill")
                                                .lineLimit(1).truncationMode(.middle)
                                        }.buttonStyle(TextButton()).help("在访达中显示")
                                    }
                                    Button {
                                        model.remove(url)
                                    } label: {
                                        Image(systemName: "xmark.circle").foregroundStyle(muted)
                                    }
                                    .buttonStyle(.plain).disabled(model.busy).help("从列表移除")
                                }.frame(height: 45).padding(.horizontal, 16)
                                Divider().padding(.horizontal, 16)
                            }
                        }
                    }
                }
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(targeted ? Color(rgb: 0xeaf7ef) : Color.white, in: RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16).stroke(
                        targeted ? teal : Color(rgb: 0xc0d0ca),
                        style: StrokeStyle(lineWidth: 1.3, dash: model.files.isEmpty ? [6, 5] : []))
                )
                .contentShape(Rectangle())
                .dropDestination(for: URL.self) { urls, _ in
                    guard !model.busy else { return false }
                    model.add(urls)
                    return !urls.isEmpty
                } isTargeted: {
                    targeted = $0 && !model.busy
                }
            HStack(spacing: 5) {
                Text("仅支持有权转换的无保护文件。Apple Music 订阅下载包不能导出。")
                Spacer()
                Button("酷狗单曲页 ↗") { openAddress(kuLink) }.buttonStyle(TextButton())
                    .help("查看《我还想她》是否支持 MP3 下载券，购买前请确认格式")
            }.font(.system(size: 12)).foregroundStyle(muted).padding(.top, 9)
            Divider().padding(.vertical, 10)
            HStack(spacing: 17) {
                if model.busy {
                    VStack(alignment: .leading, spacing: 7) {
                        Text(
                            "正在导出第 " + String(model.currentIndex + 1) + " 首，共 " + String(model.pending.count)
                                + " 首")
                        ProgressView(value: model.progress).tint(teal)
                    }
                    Button(model.stopping ? "正在停止" : "停止导出") { model.cancel() }
                        .buttonStyle(KeyButton(bg: muted)).disabled(model.stopping)
                } else {
                    VStack(alignment: .leading, spacing: 4) {
                        Toggle("用数字命名，方便老车机读取", isOn: $model.numbered).toggleStyle(.checkbox)
                        Text(model.numbered ? "例如 001.mp3、002.mp3。已有文件会保留。" : "文件名包含序号和原曲名。已有文件会保留。").font(
                            .system(size: 12)
                        ).foregroundStyle(muted)
                    }
                    Spacer()
                    if let folder = model.outputDirectory {
                        Button("查看已导出文件") { NSWorkspace.shared.open(folder) }.buttonStyle(TextButton())
                    }
                    Button {
                        model.chooseDestination()
                    } label: {
                        Label(
                            model.files.isEmpty
                                ? "导出到…"
                                : (model.pending.isEmpty ? "已全部导出" : "导出 " + String(model.pending.count) + " 首到…"),
                            systemImage: "externaldrive")
                    }.buttonStyle(KeyButton()).disabled(model.pending.isEmpty)
                }
            }.frame(height: 47)
        }.padding(.top, 4).foregroundStyle(ink)
    }
}

enum HelpPage: Int, Identifiable {
    case phone, guide
    var id: Int { rawValue }
}

struct InfoView: View {
    let page: HelpPage
    @Environment(\.dismiss) var dismiss
    func section(_ symbol: String, _ title: String, _ details: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol).font(.system(size: 18)).foregroundStyle(teal).frame(width: 27, height: 25)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.system(size: 15, weight: .semibold)).foregroundStyle(ink)
                Text(details).foregroundStyle(muted).font(.system(size: 13)).lineSpacing(3).fixedSize(
                    horizontal: false, vertical: true)
            }
        }
    }
    var body: some View {
        VStack(spacing: 16) {
            if page == .phone {
                Text("用手机听《我还想她》").font(.system(size: 20, weight: .bold))
                Text("林俊杰   ·   JJ陆   ·   Apple Music").foregroundStyle(muted)
                if let image = qrImage(songLink) {
                    Image(nsImage: image).interpolation(.none).resizable().frame(width: 216, height: 216)
                        .padding(20).background(.white, in: RoundedRectangle(cornerRadius: 15))
                        .accessibilityLabel("手机相机扫描，打开 Apple Music 单曲")
                }
                Text("用手机相机扫码，打开单曲。订阅有效时，先添加到资料库，再点「下载」。上车后连接蓝牙或 AUX 播放。")
                    .multilineTextAlignment(.center).lineSpacing(4).foregroundStyle(muted).fixedSize(
                        horizontal: false, vertical: true)
            } else {
                Text("奇瑞 QQ 连接指南").font(.system(size: 20, weight: .bold)).frame(
                    maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .leading, spacing: 19) {
                    section("iphone", "只带手机上车", "点「手机扫码」打开单曲，在音乐 App 里添加到资料库并下载。停车时配对车载蓝牙，在车机上选择蓝牙音乐。")
                    section(
                        "cable.connector", "用 Mac 连车机",
                        "连接车载蓝牙，或用 3.5 mm 音频线把耳机口接到 AUX。切换车机音源后，在「实时播放」中选择设备，再打开单曲播放。")
                    section("radio", "车上只有收音机", "使用点烟器供电的蓝牙 FM 发射器。手机连发射器，收音机和发射器调到同一个空闲频率。")
                    section(
                        "externaldrive", "让车机从 U 盘读歌",
                        "把自己有权转换的普通音频拖到「车载 MP3」，导出到车机支持的 U 盘，弹出后再拔下。订阅下载包不能直接用在 U 盘上。")
                }.padding(.vertical, 5)
            }
            Button("完成") { dismiss() }.buttonStyle(KeyButton()).keyboardShortcut(.defaultAction)
        }.padding(28).frame(width: page == .phone ? 390 : 482).background(paper).foregroundStyle(ink)
    }
}

struct MainView: View {
    @ObservedObject var media: MediaModel
    @LocalState var usb = false
    @LocalState private var page: HelpPage?
    func tab(_ title: String, _ icon: String, _ active: Bool) -> some View {
        Button {
            usb = active
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 13, weight: .medium))
                Text(title).font(.system(size: 13, weight: .semibold))
            }.foregroundStyle(active == usb ? .white : muted).frame(width: 116, height: 32)
                .background(active == usb ? ink : Color.clear, in: RoundedRectangle(cornerRadius: 10))
                .contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityAddTraits(active == usb ? .isSelected : [])
    }
    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                HStack {
                    Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 35, height: 35)
                    Text("随车听").font(.system(size: 18, weight: .bold)).foregroundStyle(ink)
                    Spacer()
                    Button {
                        page = .guide
                    } label: {
                        Label("使用帮助", systemImage: "questionmark.circle")
                    }.buttonStyle(TextButton(color: muted))
                }
                HStack(spacing: 3) {
                    tab("实时播放", "speaker.wave.2", false)
                    tab("车载 MP3", "externaldrive", true)
                }.padding(3).background(Color(rgb: 0xe5eae7), in: RoundedRectangle(cornerRadius: 13))
            }.padding(.bottom, 19)
            if usb {
                ExportView(model: media)
            } else {
                RoutesView(page: $page)
            }
        }.padding(.horizontal, 24).padding(.top, 10).padding(.bottom, 17)
            .frame(width: 808, height: 536)
            .background(paper.ignoresSafeArea())
            .sheet(item: $page) { InfoView(page: $0).preferredColorScheme(.light) }
            .onReceive(NotificationCenter.default.publisher(for: .init("ChooseMedia"))) { _ in
                if page == nil && !media.busy {
                    usb = true
                    media.chooseFiles()
                }
            }.preferredColorScheme(.light)
    }
}

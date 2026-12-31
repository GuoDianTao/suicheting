import AppKit
import SwiftUI

@main
final class RoadApp: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let media = MediaModel()
    var window: NSWindow!
    static func main() {
        let app = NSApplication.shared
        let controller = RoadApp()
        app.setActivationPolicy(.regular)
        app.delegate = controller
        withExtendedLifetime(controller) { app.run() }
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.appearance = NSAppearance(named: .aqua)
        let bar = NSMenu()
        let app = NSMenu()
        app.addItem(withTitle: "关于随车听", action: #selector(about), keyEquivalent: "")
        app.addItem(.separator())
        app.addItem(withTitle: "隐藏随车听", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        app.addItem(withTitle: "退出随车听", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        bar.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = app
        let file = NSMenu(title: "文件")
        file.addItem(withTitle: "添加本地歌曲…", action: #selector(add), keyEquivalent: "o")
        file.addItem(withTitle: "关闭窗口", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        bar.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = file
        let edit = NSMenu(title: "编辑")
        for (item, selector, key) in [
            ("剪切", "cut:", "x"), ("拷贝", "copy:", "c"), ("粘贴", "paste:", "v"), ("全选", "selectAll:", "a"),
        ] {
            edit.addItem(withTitle: item, action: Selector(selector), keyEquivalent: key)
        }
        bar.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = edit
        NSApp.mainMenu = bar
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 808, height: 536),
            styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
        window.title = "随车听"
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.backgroundColor = NSColor(red: 246 / 255, green: 247 / 255, blue: 244 / 255, alpha: 1)
        window.contentView = NSHostingView(rootView: MainView(media: media))
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    @objc func add() { NotificationCenter.default.post(name: .init("ChooseMedia"), object: nil) }
    @objc func about() {
        NSApp.orderFrontStandardAboutPanel(options: [
            .credits: NSAttributedString(string: "车载声音输出与本地音频转换\n使用 LAME 编码，许可证和源码见应用包内 Resources/LAME。")
        ])
    }
    private func mayExit() -> Bool {
        if !media.busy { return true }
        if !media.stopping {
            let prompt = NSAlert()
            prompt.messageText = "歌曲正在导出"
            prompt.informativeText = "可以继续导出，或先停止导出再关闭应用。"
            prompt.addButton(withTitle: "继续导出")
            prompt.addButton(withTitle: "停止导出")
            if prompt.runModal() == .alertSecondButtonReturn { media.cancel() }
        }
        return false
    }
    func windowShouldClose(_ sender: NSWindow) -> Bool { mayExit() }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        mayExit() ? .terminateNow : .terminateCancel
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

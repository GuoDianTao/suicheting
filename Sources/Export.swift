import AppKit
import SwiftUI
import UniformTypeIdentifiers

func showNotice(_ title: String, _ explanation: String) {
    let notice = NSAlert()
    notice.messageText = title
    notice.informativeText = explanation
    notice.addButton(withTitle: "好")
    if let window = NSApp.keyWindow, window.attachedSheet == nil {
        notice.beginSheetModal(for: window)
    } else {
        notice.runModal()
    }
}

func openAddress(_ url: String) {
    guard let address = URL(string: url), NSWorkspace.shared.open(address) else {
        showNotice("无法打开链接", "请检查默认浏览器或相应的系统设置。")
        return
    }
}

final class CancelFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var state = false
    func cancel() {
        lock.lock()
        state = true
        lock.unlock()
    }
    func check() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return state
    }
}

struct ExportJob {
    let sources: [URL]
    let folder: URL
    let numbered: Bool
    let stop: CancelFlag

    struct Report {
        var results: [URL: URL] = [:]
        var errors = [String]()
    }
    func run(update: @escaping (Int, Double) -> Void) -> Report {
        var report = Report()
        var nextNumber = 1
        for (index, file) in sources.enumerated() {
            if stop.check() { break }
            do {
                let directory = try folder.resourceValues(forKeys: [.isDirectoryKey, .isWritableKey])
                guard directory.isDirectory == true, directory.isWritable != false else {
                    report.errors.append("目标文件夹不可写。请选择可写入的位置。")
                    break
                }
                let stem = String(file.deletingPathExtension().lastPathComponent.prefix(44))
                    .components(separatedBy: CharacterSet(charactersIn: "/\\:*?\"<>|").union(.controlCharacters))
                    .joined(separator: "_")
                var target: URL
                repeat {
                    let prefix = String(format: "%03d", nextNumber)
                    target = folder.appendingPathComponent(prefix + (numbered ? "" : " " + stem) + ".mp3")
                    nextNumber += 1
                } while FileManager.default.fileExists(atPath: target.path) && !stop.check()
                if stop.check() { break }
                update(index, 0)
                try MP3Encoder.convert(
                    input: file, output: target, progress: { update(index, $0) }, cancelled: stop.check)
                report.results[file] = target
                update(index, 1)
            } catch {
                if stop.check() { break }
                report.errors.append(file.lastPathComponent + "  " + error.localizedDescription)
            }
        }
        return report
    }
}

final class MediaModel: ObservableObject {
    @Published var files = [URL]()
    @Published var exported = [URL: URL]()
    @Published var busy = false
    @Published var stopping = false
    @Published var progress = 0.0
    @Published var currentIndex = 0
    @Published var numbered = true
    @Published var outputDirectory: URL?
    private var stop = CancelFlag()
    private let extensions = ["mp3", "m4a", "aiff", "aif", "aifc", "wav", "wave", "flac", "aac"]
    var pending: [URL] { files.filter { exported[$0] == nil } }

    func add(_ urls: [URL]) {
        guard !busy else { return }
        var rejected = false
        for url in urls {
            let path = url.standardizedFileURL.resolvingSymlinksInPath()
            guard url.isFileURL, extensions.contains(path.pathExtension.lowercased()),
                (try? path.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true,
                !path.pathComponents.contains(where: { $0.lowercased().hasSuffix(".movpkg") })
            else {
                rejected = true
                continue
            }
            if !files.contains(path) { files.append(path) }
        }
        if rejected {
            showNotice("部分文件无法添加", "请选择有权转换的普通 MP3、WAV、FLAC、M4A、AAC 或 AIFF 文件。Apple Music 订阅下载包只能在授权播放器里使用。")
        }
    }
    func chooseFiles() {
        guard !busy else { return }
        let panel = NSOpenPanel()
        panel.title = "添加本地歌曲"
        panel.prompt = "添加"
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.allowedContentTypes = extensions.compactMap { UTType(filenameExtension: $0) }
        panel.begin { [weak self] result in
            if result == .OK { self?.add(panel.urls) }
        }
    }
    func cancel() {
        stopping = true
        stop.cancel()
    }
    func remove(_ file: URL) {
        guard !busy else { return }
        files.removeAll { $0 == file }
        exported.removeValue(forKey: file)
        if exported.isEmpty { outputDirectory = nil }
    }
    func clear() {
        guard !busy else { return }
        files.removeAll()
        exported.removeAll()
        outputDirectory = nil
    }
    func chooseDestination() {
        guard !busy, !pending.isEmpty else { return }
        let panel = NSOpenPanel()
        panel.title = "选择 U 盘或文件夹"
        panel.message = "建议先导出一首试播。已有文件会自动跳过，原文件保持不变。"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = "导出 MP3"
        panel.begin { [weak self] result in
            if result == .OK, let folder = panel.url { self?.start(folder) }
        }
    }
    func start(_ folder: URL) {
        guard !busy, !pending.isEmpty else { return }
        guard MP3Encoder.available else {
            showNotice("MP3 编码器不可用", "请使用完整的随车听应用包。")
            return
        }
        stop = CancelFlag()
        let job = ExportJob(sources: pending, folder: folder, numbered: numbered, stop: stop)
        busy = true
        stopping = false
        currentIndex = 0
        progress = 0
        DispatchQueue.global(qos: .userInitiated).async {
            let report = job.run { index, amount in
                DispatchQueue.main.async {
                    self.currentIndex = index
                    self.progress = (Double(index) + amount) / Double(job.sources.count)
                }
            }
            DispatchQueue.main.async {
                self.exported.merge(report.results, uniquingKeysWith: { _, new in new })
                if !report.results.isEmpty { self.outputDirectory = folder }
                self.busy = false
                self.stopping = false
                if !report.errors.isEmpty {
                    showNotice(
                        "有歌曲未能导出",
                        report.errors.prefix(4).joined(separator: "\n")
                            + (report.errors.count > 4 ? "\n还有其他文件未能转换。" : ""))
                }
            }
        }
    }
}

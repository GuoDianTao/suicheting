import AudioToolbox
import Darwin
import Foundation

/// Converts local audio files with AudioToolbox and a replaceable LAME library.
/// No audio input, virtual device, player capture or networking is used.
enum MP3Encoder {
    private enum Failure: String, LocalizedError {
        case library = "找不到 MP3 编码器，请重新打开完整的应用。"
        case input = "无法读取此文件，请选择未受保护的本地音频。"
        case encoding = "无法编码这段音频，请换一个文件重试。"
        case output = "无法写入，请检查剩余空间和文件夹权限。"
        case duplicate = "目标文件已存在，请更换文件名。"
        var errorDescription: String? { rawValue }
    }

    private static let library: UnsafeMutableRawPointer? = {
        guard let dir = Bundle.main.privateFrameworksURL else { return nil }
        return dlopen(dir.appendingPathComponent("libmp3lame.dylib").path, RTLD_NOW | RTLD_LOCAL)
    }()

    private typealias Start = @convention(c) () -> OpaquePointer?
    private typealias Operation = @convention(c) (OpaquePointer) -> Int32
    private typealias SetValue = @convention(c) (OpaquePointer, Int32) -> Int32
    private typealias Encode =
        @convention(c) (OpaquePointer, UnsafeMutablePointer<Int16>, Int32, UnsafeMutablePointer<UInt8>, Int32) ->
        Int32
    private typealias Flush = @convention(c) (OpaquePointer, UnsafeMutablePointer<UInt8>, Int32) -> Int32

    private static func symbol<T>(_ name: String, _ type: T.Type) throws -> T {
        guard let handle = library, let value = dlsym(handle, name) else { throw Failure.library }
        return unsafeBitCast(value, to: type)
    }

    private static let settings: [(String, Int32)] = [
        ("lame_set_num_channels", 2), ("lame_set_in_samplerate", 44100),
        ("lame_set_out_samplerate", 44100), ("lame_set_mode", 0),
        ("lame_set_VBR", 0), ("lame_set_brate", 192),
        ("lame_set_bWriteVbrTag", 0), ("lame_set_quality", 2),
    ]

    static var available: Bool {
        guard let handle = library else { return false }
        let names =
            ["lame_init", "lame_close", "lame_init_params", "lame_encode_buffer_interleaved", "lame_encode_flush"]
            + settings.map { $0.0 }
        return names.allSatisfy { dlsym(handle, $0) != nil }
    }

    static func convert(
        input: URL, output: URL, progress: @escaping (Double) -> Void, cancelled: @escaping () -> Bool
    ) throws {
        if cancelled() { throw CancellationError() }
        guard input.isFileURL,
            ["mp3", "wav", "aif", "aiff", "aifc", "flac", "m4a", "aac", "caf", "wave"].contains(
                input.pathExtension.lowercased()),
            !input.resolvingSymlinksInPath().pathComponents.contains(where: {
                $0.lowercased().hasSuffix(".movpkg")
            }),
            (try? input.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true
        else { throw Failure.input }
        guard output.isFileURL, output.pathExtension.lowercased() == "mp3" else { throw Failure.output }

        var reader: ExtAudioFileRef?
        guard ExtAudioFileOpenURL(input as CFURL, &reader) == noErr, let reader else { throw Failure.input }
        defer { ExtAudioFileDispose(reader) }
        var format = AudioStreamBasicDescription()
        var size = UInt32(MemoryLayout.size(ofValue: format))
        guard ExtAudioFileGetProperty(reader, kExtAudioFileProperty_FileDataFormat, &size, &format) == noErr,
            format.mSampleRate > 0, (1...2).contains(format.mChannelsPerFrame)
        else { throw Failure.input }
        var length: Int64 = 0
        size = UInt32(MemoryLayout.size(ofValue: length))
        _ = ExtAudioFileGetProperty(reader, kExtAudioFileProperty_FileLengthFrames, &size, &length)
        let estimatedFrames = Double(length) * 44100 / format.mSampleRate

        var pcmFormat = AudioStreamBasicDescription(
            mSampleRate: 44100, mFormatID: kAudioFormatLinearPCM,
            mFormatFlags: kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked,
            mBytesPerPacket: 4, mFramesPerPacket: 1, mBytesPerFrame: 4, mChannelsPerFrame: 2, mBitsPerChannel: 16,
            mReserved: 0)
        guard
            ExtAudioFileSetProperty(
                reader, kExtAudioFileProperty_ClientDataFormat,
                UInt32(MemoryLayout.size(ofValue: pcmFormat)), &pcmFormat) == noErr
        else { throw Failure.input }

        let start = try symbol("lame_init", Start.self)
        let closeEncoder = try symbol("lame_close", Operation.self)
        let encode = try symbol("lame_encode_buffer_interleaved", Encode.self)
        let flush = try symbol("lame_encode_flush", Flush.self)
        guard let encoder = start() else { throw Failure.encoding }
        defer { _ = closeEncoder(encoder) }
        for (key, value) in settings {
            guard try symbol(key, SetValue.self)(encoder, value) == 0 else { throw Failure.encoding }
        }
        guard try symbol("lame_init_params", Operation.self)(encoder) == 0 else { throw Failure.encoding }

        // Write next to the destination so the final move cannot overwrite another file or cross volumes.
        let temporary = output.deletingLastPathComponent().appendingPathComponent(
            "." + UUID().uuidString + ".part")
        let fd = Darwin.open(temporary.path, O_CREAT | O_WRONLY | O_EXCL | O_CLOEXEC, 0o644)
        guard fd >= 0 else { throw Failure.output }
        var pending = true
        var opened = true
        defer {
            if opened { _ = Darwin.close(fd) }
            if pending { _ = Darwin.unlink(temporary.path) }
        }
        let capacity = 16384
        let pcm = UnsafeMutablePointer<Int16>.allocate(capacity: capacity * 2)
        let byteCapacity: Int32 = 32768
        let bytes = UnsafeMutablePointer<UInt8>.allocate(capacity: Int(byteCapacity))
        defer {
            pcm.deallocate()
            bytes.deallocate()
        }
        func writeBytes(_ count: Int32) throws {
            guard count >= 0, count <= byteCapacity else { throw Failure.encoding }
            var written = 0
            while written < Int(count) {
                let n = Darwin.write(fd, bytes.advanced(by: written), Int(count) - written)
                if n == -1 && errno == EINTR { continue }
                guard n > 0 else { throw Failure.output }
                written += n
            }
        }
        progress(0)
        var total: Int64 = 0
        var previous = 0.0
        while true {
            if cancelled() { throw CancellationError() }
            var frames = UInt32(capacity)
            var buffers = AudioBufferList(
                mNumberBuffers: 1,
                mBuffers: AudioBuffer(
                    mNumberChannels: 2, mDataByteSize: frames * 4, mData: pcm))
            guard ExtAudioFileRead(reader, &frames, &buffers) == noErr else { throw Failure.input }
            if frames == 0 { break }
            try writeBytes(encode(encoder, pcm, Int32(frames), bytes, byteCapacity))
            total += Int64(frames)
            if estimatedFrames > 0 {
                let fraction = min(0.99, Double(total) / estimatedFrames)
                if fraction - previous >= 0.005 {
                    progress(fraction)
                    previous = fraction
                }
            }
        }
        guard total > 0 else { throw Failure.input }
        try writeBytes(flush(encoder, bytes, byteCapacity))
        if cancelled() { throw CancellationError() }
        guard Darwin.fsync(fd) == 0 else { throw Failure.output }
        opened = false
        guard Darwin.close(fd) == 0 else { throw Failure.output }
        if cancelled() { throw CancellationError() }
        if renamex_np(temporary.path, output.path, UInt32(RENAME_EXCL)) != 0 {
            let error = errno
            if error == EEXIST { throw Failure.duplicate }
            // Some removable filesystems do not implement RENAME_EXCL.
            guard error == ENOTSUP || error == EINVAL || error == ENOSYS else { throw Failure.output }
            let source = Darwin.open(temporary.path, O_RDONLY | O_NOFOLLOW | O_CLOEXEC)
            guard source >= 0 else { throw Failure.output }
            defer { _ = Darwin.close(source) }
            let target = Darwin.open(output.path, O_CREAT | O_WRONLY | O_EXCL | O_CLOEXEC, 0o644)
            guard target >= 0 else {
                if errno == EEXIST { throw Failure.duplicate }
                throw Failure.output
            }
            let copied =
                fcopyfile(source, target, nil, copyfile_flags_t(COPYFILE_DATA)) == 0 && Darwin.fsync(target) == 0
            let closed = Darwin.close(target) == 0
            let aborted = cancelled()
            guard copied && closed && !aborted else {
                _ = Darwin.unlink(output.path)
                if aborted { throw CancellationError() }
                throw Failure.output
            }
        } else {
            pending = false
        }
        progress(1)
    }
}

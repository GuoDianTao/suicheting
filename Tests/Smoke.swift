import AVFAudio
import Foundation

@main
enum Smoke {
    struct Failure: Error, CustomStringConvertible {
        let description: String
        init(_ message: String) { description = message }
    }

    static func check(_ condition: Bool, _ message: String) throws {
        if !condition { throw Failure(message) }
    }

    // One second of mono test impulses at 48 kHz. No library or playback needed.
    static func fixture(at url: URL) throws {
        guard let format = AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 1),
            let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 48_000),
            let samples = buffer.floatChannelData?[0]
        else { throw Failure("Cannot create test PCM") }
        buffer.frameLength = buffer.frameCapacity
        for i in 0..<Int(buffer.frameLength) { samples[i] = i % 8191 == 1000 ? 0.5 : 0 }
        let file = try AVAudioFile(forWriting: url, settings: format.settings)
        try file.write(from: buffer)
    }

    static func run() throws {
        // Read-only. No devices and a default virtual device are both valid.
        let devices = AudioRouter.devices()
        _ = AudioRouter.current()
        try check(Set(devices.map(\.id)).count == devices.count, "Duplicate output devices")
        try check(MP3Encoder.available, "Missing or incompatible libmp3lame.dylib")

        let fm = FileManager.default
        let dir = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try fm.createDirectory(at: dir, withIntermediateDirectories: false)
        defer { try? fm.removeItem(at: dir) }
        let wav = dir.appendingPathComponent("sample.wav")
        let empty = dir.appendingPathComponent("empty.wav")
        let first = dir.appendingPathComponent("001.mp3")
        let second = dir.appendingPathComponent("002.mp3")
        let sentinel = Data("keep".utf8)
        try fixture(at: wav)
        try Data().write(to: empty)
        try sentinel.write(to: first)

        // Accept the valid file, skip the existing name and reject an empty file.
        let batch = ExportJob(sources: [wav, empty], folder: dir, numbered: true, stop: CancelFlag())
        let report = batch.run { _, _ in }
        try check(report.results == [wav: second] && report.errors.count == 1, "Unexpected batch result")
        let mp3 = try AVAudioFile(forReading: second)
        let format = mp3.fileFormat.streamDescription.pointee
        try check(
            format.mFormatID == kAudioFormatMPEGLayer3 && format.mSampleRate == 44_100
                && format.mChannelsPerFrame == 2, "Expected 44.1 kHz stereo MP3")
        guard let decoded = AVAudioPCMBuffer(pcmFormat: mp3.processingFormat, frameCapacity: 50_000) else {
            throw Failure("Cannot allocate playback buffer")
        }
        try mp3.read(into: decoded)
        let channel = UnsafeBufferPointer(start: decoded.floatChannelData?[0], count: Int(decoded.frameLength))
        try check(
            (42_000...47_000).contains(channel.count) && channel.contains { abs($0) > 0.01 },
            "Decoded MP3 was silent or the wrong length")

        // The encoder must also refuse an existing path without the batch wrapper.
        var refused = false
        do { try MP3Encoder.convert(input: wav, output: first, progress: { _ in }, cancelled: { false }) } catch {
            refused = true
        }
        let preserved = try Data(contentsOf: first)
        try check(refused && preserved == sentinel, "Existing MP3 was overwritten")

        let stop = CancelFlag()
        let job = ExportJob(sources: [wav], folder: dir, numbered: true, stop: stop)
        let cancelled = job.run { _, fraction in
            if fraction > 0 && fraction < 1 { stop.cancel() }
        }
        try check(stop.check() && cancelled.results.isEmpty && cancelled.errors.isEmpty, "Cancellation failed")
        let files = try fm.contentsOfDirectory(atPath: dir.path)
        try check(
            Set(files) == Set([wav, empty, first, second].map(\.lastPathComponent)), "Partial output left behind")
    }

    static func main() {
        do {
            try run()
            print("PASS: audio outputs, conversion, invalid input, naming and cancellation")
        } catch {
            fputs("Smoke test failed: \(error)\n", stderr)
            exit(1)
        }
    }
}

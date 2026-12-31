import CoreAudio
import Foundation

struct AudioDestination: Identifiable, Equatable {
    let id: UInt32
    let uid: String
    let name: String
    let kind: String
    let isBluetooth: Bool
    let isHeadphone: Bool
}

/// Reads output metadata only. Core Audio sends regular app playback directly to
/// the selected hardware. No input stream, process tap or audio buffer is opened.
enum AudioRouter {
    private static let system = AudioObjectID(kAudioObjectSystemObject)
    private static let output = kAudioObjectPropertyScopeOutput

    private static func property(
        _ selector: AudioObjectPropertySelector,
        _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal
    ) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }

    private static func readNumber(
        _ id: AudioObjectID, _ key: AudioObjectPropertySelector,
        _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal
    ) -> UInt32? {
        var address = property(key, scope)
        var result: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, &result) == noErr,
            size == MemoryLayout<UInt32>.size
        else { return nil }
        return result
    }

    private static func readString(_ id: AudioObjectID, _ key: AudioObjectPropertySelector) -> String? {
        var address = property(key)
        var result: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout.size(ofValue: result))
        guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, &result) == noErr,
            let value = result?.takeRetainedValue()
        else { return nil }
        return value as String
    }

    private static func ids(
        _ id: AudioObjectID, _ key: AudioObjectPropertySelector,
        _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal
    ) -> [AudioObjectID] {
        var address = property(key, scope)
        var size: UInt32 = 0
        let unit = UInt32(MemoryLayout<AudioObjectID>.stride)
        guard AudioObjectGetPropertyDataSize(id, &address, 0, nil, &size) == noErr,
            size > 0, size % unit == 0
        else { return [] }
        var result = [AudioObjectID](repeating: 0, count: Int(size / unit))
        let status = result.withUnsafeMutableBufferPointer {
            AudioObjectGetPropertyData(id, &address, 0, nil, &size, $0.baseAddress!)
        }
        guard status == noErr else { return [] }
        return Array(result.prefix(Int(size / unit)))
    }

    static func current() -> UInt32? {
        guard let id = readNumber(system, kAudioHardwarePropertyDefaultOutputDevice),
            id != kAudioObjectUnknown
        else { return nil }
        return id
    }

    private static func destination(_ id: AudioObjectID) -> AudioDestination? {
        guard let transport = readNumber(id, kAudioDevicePropertyTransportType),
            readNumber(id, kAudioDevicePropertyDeviceIsAlive) == 1,
            readNumber(id, kAudioDevicePropertyDeviceCanBeDefaultDevice, output) == 1,
            let name = readString(id, kAudioObjectPropertyName),
            let uid = readString(id, kAudioDevicePropertyDeviceUID)
        else { return nil }
        let streams = ids(id, kAudioDevicePropertyStreams, output)
        guard !streams.isEmpty else { return nil }

        let kind: String
        var bluetooth = false
        var headphones = false
        switch transport {
        case kAudioDeviceTransportTypeBuiltIn:
            let terminals = streams.compactMap { readNumber($0, kAudioStreamPropertyTerminalType) }
            let jack = readNumber(id, kAudioDevicePropertyJackIsConnected, output)
            headphones =
                terminals.contains(kAudioStreamTerminalTypeHeadphones)
                || terminals.contains(kAudioStreamTerminalTypeLine)
                || jack == 1 || name.contains("耳机") || name.localizedCaseInsensitiveContains("Headphones")
            if headphones && jack == 0 { return nil }
            kind = headphones ? "耳机口 / AUX" : "内置扬声器"
        case kAudioDeviceTransportTypeBluetooth, kAudioDeviceTransportTypeBluetoothLE:
            kind = "蓝牙"
            bluetooth = true
        case kAudioDeviceTransportTypeUSB: kind = "USB 音频"
        case kAudioDeviceTransportTypeHDMI: kind = "HDMI"
        case kAudioDeviceTransportTypeDisplayPort: kind = "显示器"
        case kAudioDeviceTransportTypeAirPlay: kind = "AirPlay"
        case kAudioDeviceTransportTypeThunderbolt: kind = "雷雳"
        case kAudioDeviceTransportTypeAVB: kind = "网络音频"
        case kAudioDeviceTransportTypePCI, kAudioDeviceTransportTypeFireWire: kind = "声卡"
        default: return nil  // No aggregate, virtual or unknown drivers.
        }
        return AudioDestination(
            id: id, uid: uid, name: name, kind: kind,
            isBluetooth: bluetooth, isHeadphone: headphones)
    }

    static func devices() -> [AudioDestination] {
        ids(system, kAudioHardwarePropertyDevices).compactMap(destination)
    }

    /// Must only be called after an explicit click. Changes the default media
    /// device only, leaving the separate sound-effects device and volume alone.
    static func select(_ id: UInt32) throws {
        guard devices().contains(where: { $0.id == id }) else {
            throw RoutingError(message: "设备已断开或不支持播放，请重新连接后再试。")
        }
        guard current() != id else { return }
        var address = property(kAudioHardwarePropertyDefaultOutputDevice)
        var selected = id
        let size = UInt32(MemoryLayout.size(ofValue: selected))
        let status = AudioObjectSetPropertyData(system, &address, 0, nil, size, &selected)
        guard status == noErr else {
            throw RoutingError(message: "无法切换声音输出，请在系统设置的“声音”中检查设备。")
        }
    }

    private struct RoutingError: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }
}

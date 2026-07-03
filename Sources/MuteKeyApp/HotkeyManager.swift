import Carbon.HIToolbox
import Foundation

/// Registers Control+Alt+M via the Carbon hotkey API, which delivers both
/// key-down and key-up (needed for push-to-talk) without Accessibility permission.
final class HotkeyManager {
    var onKeyDown: (() -> Void)?
    var onKeyUp: (() -> Void)?
    private var hotKeyRef: EventHotKeyRef?
    private var eventHandler: EventHandlerRef?

    /// Returns false when the shortcut is taken by another app (spec: degrade gracefully).
    @discardableResult
    func register() -> Bool {
        let signature = OSType(0x4D4B_4559) // "MKEY"
        let hotKeyID = EventHotKeyID(signature: signature, id: 1)
        var eventTypes = [
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)),
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyReleased)),
        ]
        let selfPointer = Unmanaged.passUnretained(self).toOpaque()
        let installStatus = InstallEventHandler(GetApplicationEventTarget(), { _, event, userData in
            guard let event, let userData else { return noErr }
            let manager = Unmanaged<HotkeyManager>.fromOpaque(userData).takeUnretainedValue()
            switch GetEventKind(event) {
            case UInt32(kEventHotKeyPressed): manager.onKeyDown?()
            case UInt32(kEventHotKeyReleased): manager.onKeyUp?()
            default: break
            }
            return noErr
        }, eventTypes.count, &eventTypes, selfPointer, &eventHandler)
        guard installStatus == noErr else { return false }

        let status = RegisterEventHotKey(UInt32(kVK_ANSI_M),
                                         UInt32(controlKey | optionKey),
                                         hotKeyID,
                                         GetApplicationEventTarget(),
                                         0,
                                         &hotKeyRef)
        return status == noErr
    }
}

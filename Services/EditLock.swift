import Combine
import Foundation
import Security

/// Persistence for the optional US-14 edit-lock PIN.
/// Production uses the on-device Keychain; unit tests can inject `InMemoryPinStore`.
protocol PinStoring {
    func loadPIN() -> String?
    func savePIN(_ pin: String) throws
    func deletePIN() throws
}

enum EditLockError: Error, Equatable {
    case locked
    case invalidPIN
    case keychainFailure(OSStatus)
}

/// Stores the optional 4-digit edit-lock PIN in the iOS Keychain on this device only.
struct KeychainPinStore: PinStoring {
    let service: String
    let account: String

    init(service: String = "org.sc.aac.editlock", account: String = "edit-lock-pin") {
        self.service = service
        self.account = account
    }

    private var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }

    func loadPIN() -> String? {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    func savePIN(_ pin: String) throws {
        // Replace any existing PIN cleanly.
        SecItemDelete(baseQuery as CFDictionary)
        var query = baseQuery
        query[kSecValueData as String] = Data(pin.utf8)
        query[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else { throw EditLockError.keychainFailure(status) }
    }

    func deletePIN() throws {
        let status = SecItemDelete(baseQuery as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw EditLockError.keychainFailure(status)
        }
    }
}

/// In-memory PIN store for unit tests.
final class InMemoryPinStore: PinStoring {
    private var stored: String?

    init(pin: String? = nil) {
        self.stored = pin
    }

    func loadPIN() -> String? { stored }
    func savePIN(_ pin: String) throws { stored = pin }
    func deletePIN() throws { stored = nil }
}

/// US-14 Edit Lock: protects adult settings (grid size, speak-on-select, and US-16 custom button photos).
///
/// Starts locked. When no PIN is configured, an adult unlocks via a 2-second press-and-hold.
/// When an optional 4-digit Keychain PIN is set, the PIN is required to unlock.
@MainActor
final class EditLock: ObservableObject {
    static let holdDurationSeconds: TimeInterval = 2.0

    @Published private(set) var isUnlocked: Bool = false
    @Published private(set) var hasPIN: Bool

    private let store: PinStoring

    init(store: PinStoring = KeychainPinStore()) {
        self.store = store
        self.hasPIN = store.loadPIN() != nil
    }

    /// Unlocks via press-and-hold when no PIN is configured. Returns false if a PIN is required.
    @discardableResult
    func unlockByHold() -> Bool {
        guard !hasPIN else { return false }
        isUnlocked = true
        return true
    }

    /// Unlocks with the stored Keychain PIN. Returns true when the PIN matches.
    @discardableResult
    func unlock(pin: String) -> Bool {
        guard let stored = store.loadPIN(), pin == stored else { return false }
        isUnlocked = true
        return true
    }

    /// Locks adult settings again (called when Settings closes or when the adult taps Lock).
    func lock() {
        isUnlocked = false
    }

    /// Sets or changes the optional 4-digit numeric PIN. Requires the edit lock to be unlocked.
    func setPIN(_ pin: String) throws {
        guard isUnlocked else { throw EditLockError.locked }
        guard Self.isValidPIN(pin) else { throw EditLockError.invalidPIN }
        try store.savePIN(pin)
        hasPIN = true
    }

    /// Removes the optional PIN so press-and-hold unlocks again. Requires the edit lock to be unlocked.
    func removePIN() throws {
        guard isUnlocked else { throw EditLockError.locked }
        try store.deletePIN()
        hasPIN = false
    }

    static func isValidPIN(_ pin: String) -> Bool {
        pin.count == 4 && pin.allSatisfy { $0.isASCII && $0.isNumber }
    }
}

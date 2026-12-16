import Foundation
import Security

/// Все ключи локального хранилища — в одном месте (раньше строки были разбросаны по четырём файлам).
enum StorageKey: String {
    case username = "registeredUsername"
    case legacyPassword = "registeredPassword"
    case likedPostIds
    case isAscendingSort
}

/// Ключи Keychain. Значение совпадает со старым, чтобы не потерять уже сохранённый пароль.
enum SecureKey: String {
    case password = "registeredPassword"
}

protocol KeyValueStore: AnyObject {
    func value<T>(forKey key: StorageKey) -> T?
    func setValue<T>(_ value: T?, forKey key: StorageKey)
    func removeValue(forKey key: StorageKey)
}

final class UserDefaultsStore: KeyValueStore {

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func value<T>(forKey key: StorageKey) -> T? {
        defaults.object(forKey: key.rawValue) as? T
    }

    func setValue<T>(_ value: T?, forKey key: StorageKey) {
        guard let value else {
            removeValue(forKey: key)
            return
        }
        defaults.set(value, forKey: key.rawValue)
    }

    func removeValue(forKey key: StorageKey) {
        defaults.removeObject(forKey: key.rawValue)
    }
}

protocol SecureStore: AnyObject {
    func string(for key: SecureKey) -> String?
    func save(_ value: String, for key: SecureKey) throws
    /// Отсутствие записи ошибкой не считается.
    func delete(_ key: SecureKey) throws
}

enum KeychainError: Error {
    case encodingFailed
    case unexpectedStatus(OSStatus)
}

final class KeychainStore: SecureStore {

    private let service: String

    init(service: String = "Lab01UIKit") {
        self.service = service
    }

    func save(_ value: String, for key: SecureKey) throws {
        guard let data = value.data(using: .utf8) else {
            throw KeychainError.encodingFailed
        }

        let query = baseQuery(for: key)
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        let updateStatus = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if updateStatus == errSecSuccess { return }
        guard updateStatus == errSecItemNotFound else {
            throw KeychainError.unexpectedStatus(updateStatus)
        }

        let newItem = query.merging(attributes) { _, new in new }
        let addStatus = SecItemAdd(newItem as CFDictionary, nil)
        guard addStatus == errSecSuccess else {
            throw KeychainError.unexpectedStatus(addStatus)
        }
    }

    func string(for key: SecureKey) -> String? {
        var query = baseQuery(for: key)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess, let data = result as? Data else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }

    func delete(_ key: SecureKey) throws {
        let status = SecItemDelete(baseQuery(for: key) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.unexpectedStatus(status)
        }
    }

    private func baseQuery(for key: SecureKey) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key.rawValue
        ]
    }
}

protocol LikesStoring: AnyObject {
    func isLiked(_ postID: Int) -> Bool
    func toggle(_ postID: Int)
}

/// Лайки не кэшируются в памяти: источник правды — хранилище,
/// поэтому после `SessionCleaner` устаревших данных не остаётся.
final class LikesStore: LikesStoring {

    private let store: KeyValueStore

    init(store: KeyValueStore) {
        self.store = store
    }

    func isLiked(_ postID: Int) -> Bool {
        likedIDs.contains(postID)
    }

    func toggle(_ postID: Int) {
        var ids = likedIDs
        if !ids.insert(postID).inserted {
            ids.remove(postID)
        }
        store.setValue(Array(ids), forKey: .likedPostIds)
    }

    private var likedIDs: Set<Int> {
        let stored: [Int]? = store.value(forKey: .likedPostIds)
        return Set(stored ?? [])
    }
}

protocol SortOrderStoring: AnyObject {
    var isAscending: Bool { get set }
}

/// Направление сортировки постов. Сохраняется локально и используется при повторном входе (по ТЗ).
final class SortOrderStore: SortOrderStoring {

    private let store: KeyValueStore

    init(store: KeyValueStore) {
        self.store = store
    }

    var isAscending: Bool {
        get { store.value(forKey: .isAscendingSort) ?? true }
        set { store.setValue(newValue, forKey: .isAscendingSort) }
    }
}

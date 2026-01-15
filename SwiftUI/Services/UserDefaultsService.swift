import Foundation

/// UserDefaults service for persistent storage
///
/// Equivalent to SharedPreferences in Flutter
class UserDefaultsService {
    private static let defaults = UserDefaults.standard
    
    /// Save a Codable object
    static func save<T: Codable>(_ value: T, forKey key: String) {
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(value)
            defaults.set(data, forKey: key)
            print("[UserDefaultsService] ✓ Saved data for key: \(key)")
        } catch {
            print("[UserDefaultsService] ✗ Failed to save data for key \(key): \(error)")
        }
    }
    
    /// Load a Codable object
    static func load<T: Codable>(_ type: T.Type, forKey key: String) -> T? {
        guard let data = defaults.data(forKey: key) else {
            print("[UserDefaultsService] No data found for key: \(key)")
            return nil
        }
        
        do {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let value = try decoder.decode(T.self, from: data)
            print("[UserDefaultsService] ✓ Loaded data for key: \(key)")
            return value
        } catch {
            print("[UserDefaultsService] ✗ Failed to decode data for key \(key): \(error)")
            return nil
        }
    }
    
    /// Save a string
    static func saveString(_ value: String, forKey key: String) {
        defaults.set(value, forKey: key)
    }
    
    /// Load a string
    static func loadString(forKey key: String) -> String? {
        return defaults.string(forKey: key)
    }
    
    /// Save a double
    static func saveDouble(_ value: Double, forKey key: String) {
        defaults.set(value, forKey: key)
    }
    
    /// Load a double
    static func loadDouble(forKey key: String) -> Double? {
        return defaults.object(forKey: key) as? Double
    }
    
    /// Remove value for key
    static func remove(forKey key: String) {
        defaults.removeObject(forKey: key)
        print("[UserDefaultsService] Removed data for key: \(key)")
    }
}

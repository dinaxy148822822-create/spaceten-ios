import Foundation

/// замена settings.rs: небольшие значения между запусками
final class Keeper {
    static let shared = Keeper()

    private let file: URL
    private var data: [String: Any] = [:]
    private let lock = NSLock()

    private init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(Config.id, isDirectory: true)
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        file = base.appendingPathComponent("settings.json")
        if let d = try? Data(contentsOf: file),
           let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] {
            data = o
        }
    }

    func string(_ k: String) -> String? { lock.lock(); defer { lock.unlock() }; return data[k] as? String }
    func int(_ k: String) -> Int? { lock.lock(); defer { lock.unlock() }; return data[k] as? Int }

    func set(_ k: String, _ v: Any?) {
        lock.lock()
        if let v { data[k] = v } else { data.removeValue(forKey: k) }
        let copy = data
        lock.unlock()
        if let d = try? JSONSerialization.data(withJSONObject: copy, options: [.prettyPrinted]) {
            try? d.write(to: file, options: .atomic)
        }
    }
}

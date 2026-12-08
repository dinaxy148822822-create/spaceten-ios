import Foundation

/// адрес сайта берётся из Info.plist (ключ SpacetenSite), его можно переопределить
/// при сборке: xcodebuild SPACETEN_SITE=https://domain.tld
enum Config {
    static let siteString: String = {
        let v = Bundle.main.object(forInfoDictionaryKey: "SpacetenSite") as? String
        if let v, !v.isEmpty, v != "$(SPACETEN_SITE)" { return v }
        return "https://144.31.192.138"
    }()

    static let site: URL = URL(string: siteString) ?? URL(string: "https://144.31.192.138")!

    /// наши собственные страницы ("открываю", "сайт не отвечает"), как OWN в main.rs
    static let ownBase = URL(string: "http://spaceten.localhost/")!

    static let id = "spaceten"
    static let name = "spaceten"

    /// какие файлы веб-слоя и в каком порядке поднимать; порядок как в webview() из main.rs
    static let scripts = ["core", "frame", "site", "panel", "mood", "theme"]

    /// цвета сайта для наших страниц, как DAY в main.rs
    static let day = ["#f3f3f3", "#ffffff", "#ebebeb", "#d9d9d9", "#151515", "#666666", "#1751d5", "#1751d5"]

    /// файл веб-слоя из бандла. folder reference кладёт папку как Resources/Web,
    /// обычная группа — просто Web; проверяем оба варианта
    static func webFile(_ name: String, _ ext: String) -> String? {
        for sub in ["Web", "Resources/Web"] {
            if let u = Bundle.main.url(forResource: name, withExtension: ext, subdirectory: sub),
               let s = try? String(contentsOf: u, encoding: .utf8), !s.isEmpty { return s }
        }
        if let dir = Bundle.main.resourceURL {
            for sub in ["Web", "Resources/Web"] {
                if let s = try? String(contentsOf: dir.appendingPathComponent("\(sub)/\(name).\(ext)"), encoding: .utf8), !s.isEmpty { return s }
            }
        }
        return nil
    }

    /// url внутри сайта? вернёт хвост пути, иначе nil
    static func local(_ url: URL) -> String? {
        let a = url.absoluteString
        let s = siteString
        guard a.hasPrefix(s) else { return nil }
        let rest = String(a.dropFirst(s.count))
        if rest.isEmpty || rest.hasPrefix("/") || rest.hasPrefix("?") || rest.hasPrefix("#") { return rest }
        return nil
    }

    /// путь, пришедший снаружи: только нормальные символы url
    static func path(_ raw: String) -> String? {
        let p = "/" + raw.drop(while: { $0 == "/" })
        guard p.count < 400 else { return nil }
        let ok = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789/-_.~?=&%#+,:@")
        return p.unicodeScalars.allSatisfy { ok.contains($0) } ? p : nil
    }
}

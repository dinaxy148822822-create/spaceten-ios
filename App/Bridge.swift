import UIKit
import WebKit

/// Замена хостовой части на Rust. Веб-слой (web/*.js) не меняется:
/// всё, что он посылает в window.ipc.postMessage, приходит в handle().
final class Bridge {
    static let shared = Bridge()
    private weak var vc: WebViewController?

    func attach(_ v: WebViewController) { vc = v }

    // MARK: - подмена канала

    private static let shim = """
    (function(){
      window.ipc = window.ipc || {};
      window.ipc.postMessage = function(m){
        try {
          window.webkit.messageHandlers.ipc.postMessage(typeof m === 'string' ? m : JSON.stringify(m));
        } catch (e) {}
      };
      window.chrome = window.chrome || {};
      window.chrome.webview = window.chrome.webview || {};
      window.chrome.webview.postMessage = window.ipc.postMessage;
    })();
    """

    /// скрипты в том же порядке, что и в main.rs; {SITE} подставляется как там
    static func scripts() -> [WKUserScript] {
        var out = [WKUserScript(source: shim, injectionTime: .atDocumentStart, forMainFrameOnly: true)]
        for name in Config.scripts {
            guard let s = Config.webFile(name, "js") else {
                Log.note("нет скрипта \(name).js в сборке")
                continue
            }
            let src = s.replacingOccurrences(of: "{SITE}", with: Config.siteString)
            out.append(WKUserScript(source: src, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
        return out
    }

    // MARK: - сообщения из веб-слоя

    func handle(_ raw: String, from web: WKWebView) {
        guard !raw.isEmpty,
              let d = raw.data(using: .utf8),
              let o = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] else { return }
        let t = (o["t"] as? String) ?? ""

        switch t {
        case "toast":
            let body = str(o, "text", "body", "msg", "message", "s") ?? ""
            guard !body.isEmpty else { return }
            let title = str(o, "title", "who", "name") ?? Config.name
            let path = str(o, "path", "to", "url", "href")
            if UIApplication.shared.applicationState == .active {
                Toast.shared.show(body)
            } else {
                Notify.shared.show(title: title, body: body, path: path)
            }
            Haptics.light()

        case "at":
            let body = str(o, "text", "body", "msg", "message", "s") ?? ""
            guard !body.isEmpty else { return }
            Notify.shared.show(title: str(o, "who", "title") ?? Config.name,
                              body: body,
                              path: str(o, "path", "to", "url", "href"))

        case "counts", "many":
            Notify.shared.badge(num(o, "n", "count", "value", "badge", "total") ?? 0)

        case "who", "me":
            let v = str(o, "v", "value", "name", "id", "s")
            Keeper.shared.set(t, v)

        case "gone":
            Notify.shared.clear()
            if let n = num(o, "n", "count", "badge") { Notify.shared.badge(n) }

        case "theme":
            applyTheme(o, web: web)

        case "set":
            for (k, v) in o where k != "t" { Keeper.shared.set("set." + k, v) }

        case "panel", "view":
            Keeper.shared.set("screen", str(o, "v", "value", "name", "to"))
            if let to = str(o, "to", "path") { call("__go", jsString(to), on: web) }

        case "plugin":
            // плагины с сервера на iOS нельзя скачать и запустить (правило 2.5.2 App Store)
            Log.note("плагин: \(str(o, "name", "id") ?? "?") установить на iOS нельзя")

        case "edit":
            Log.note("edit: \(raw.prefix(160))")

        case "mood":
            let m = str(o, "v", "value", "mood", "name") ?? ""
            Keeper.shared.set("mood", m)
            applyMood(m)

        case "free":
            break

        default:
            Log.note("неизвестный тип: \(t.isEmpty ? "?" : t) \(raw.prefix(160))")
        }
    }

    // MARK: - в сторону страницы

    /// вызов функции веб-слоя, если она есть (аналог evaluate_script в Rust)
    func call(_ fn: String, _ arg: String, on web: WKWebView) {
        let src = "try{if(typeof window.\(fn)==='function'){window.\(fn)(\(arg));}}catch(e){}"
        web.evaluateJavaScript(src) { _, err in
            if let err { Log.note("\(fn): \(err.localizedDescription)") }
        }
    }

    private func applyTheme(_ o: [String: Any], web: WKWebView) {
        if let a = o["colors"] as? [String], a.count >= 4,
           let d = try? JSONSerialization.data(withJSONObject: a) {
            Keeper.shared.set("theme", String(data: d, encoding: .utf8))
        }
        if let dark = o["dark"] as? Bool {
            vc?.overrideUserInterfaceStyle = dark ? .dark : .light
        }
        if let cs = o["css"] as? String, !cs.isEmpty {
            let src = """
            try{var s=document.getElementById('__st_theme');if(!s){s=document.createElement('style');s.id='__st_theme';document.head.appendChild(s);}s.textContent=\(jsString(cs));}catch(e){}
            """
            web.evaluateJavaScript(src, completionHandler: nil)
        }
    }

    private func applyMood(_ m: String) {
        let low = m.lowercased()
        if low.contains("night") || low.contains("dark") || low.contains("ночь") {
            vc?.overrideUserInterfaceStyle = .dark
        } else if low.contains("day") || low.contains("light") || low.contains("день") {
            vc?.overrideUserInterfaceStyle = .light
        }
    }

    // MARK: - мелкое

    private func str(_ o: [String: Any], _ keys: String...) -> String? {
        for k in keys {
            if let v = o[k] as? String, !v.isEmpty { return v }
            if let v = o[k] as? NSNumber { return v.stringValue }
        }
        return nil
    }

    private func num(_ o: [String: Any], _ keys: String...) -> Int? {
        for k in keys {
            if let v = o[k] as? Int { return v }
            if let v = o[k] as? NSNumber { return v.intValue }
            if let v = o[k] as? String, let n = Int(v) { return n }
        }
        return nil
    }

    private func jsString(_ s: String) -> String {
        let d = try? JSONSerialization.data(withJSONObject: [s])
        let a = d.flatMap { String(data: $0, encoding: .utf8) } ?? "[\"\"]"
        return String(a.dropFirst().dropLast())
    }
}

enum Haptics {
    static func light() {
        guard UIDevice.current.userInterfaceIdiom == .phone else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}

/// журнал: виден в Console.app или при подключении к Xcode
enum Log {
    static func note(_ s: String) { NSLog("[spaceten] %@", s) }
}

import Foundation
import UIKit

/// Своя страница «сайт не отвечает». Текст берётся из web/wait.html апстрима,
/// метки те же, что подставляет main.rs.
enum OwnPage {
    static func html(to: String?, reason: String?) -> String {
        let c = Template.colors()
        let ru = (Locale.preferredLanguages.first ?? "en").hasPrefix("ru")
        func tr(_ r: String, _ e: String) -> String { ru ? r : e }
        let target = to.flatMap(Config.path) ?? "/"

        var out = Template.wait
        let pairs: [(String, String)] = [
            ("{bg}", c[0]), ("{text}", c[1]), ("{muted}", c[2]), ("{link}", c[3]),
            ("{LANG}", tr("ru", "en")),
            ("{ICON}", Template.icon),
            ("{SITE}", Config.siteString),
            ("{OPENING}", tr("открываю spaceten", "opening spaceten")),
            ("{DOWN_SUB}", tr("как только оживёт, открою сам", "i'll open it as soon as it's back")),
            ("{DOWN}", tr("сайт не отвечает или пропал интернет", "the site isn't answering, or the internet is gone")),
            ("{RETRY}", tr("попробовать сейчас", "try now"))
        ]
        for (k, v) in pairs { out = out.replacingOccurrences(of: k, with: v) }

        // почему не открылось (для iOS это чаще всего сертификат на IP)
        if let reason, !reason.isEmpty {
            out = out.replacingOccurrences(of: "</body>",
                with: "<p style=\"opacity:.55;font-size:12px;margin-top:18px\">\(escape(reason))</p></body>")
        }

        // кнопка «попробовать сейчас» ведёт туда, куда шли
        let retry = """
        <script>
        (function(){
          var site = \(js(Config.siteString)), to = \(js(target));
          var go = function(){ location.href = site + to; };
          document.addEventListener('click', function(e){
            var n = e.target;
            while (n && n !== document) {
              if (n.tagName === 'A' || n.tagName === 'BUTTON') {
                var h = n.getAttribute('href') || '';
                if (h === '' || h === '#') { e.preventDefault(); go(); return; }
              }
              n = n.parentNode;
            }
          }, true);
        })();
        </script>
        </body>
        """
        out = out.replacingOccurrences(of: "</body>", with: retry)
        return out
    }

    private static func escape(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }

    private static func js(_ s: String) -> String {
        let d = try? JSONSerialization.data(withJSONObject: [s])
        let a = d.flatMap { String(data: $0, encoding: .utf8) } ?? "[\"\"]"
        return String(a.dropFirst().dropLast())
    }
}

enum Template {
    private static func text(_ name: String, _ ext: String) -> String? {
        Config.webFile(name, ext)
    }

    static let wait: String = text("wait", "html") ?? fallback

    static let icon: String = text("icon", "txt") ?? ""

    /// цвета: из темы сайта, если она уже известна, иначе дневные из main.rs
    static func colors() -> [String] {
        if let saved = Keeper.shared.string("theme"),
           let d = saved.data(using: .utf8),
           let a = try? JSONSerialization.jsonObject(with: d) as? [Any],
           a.count >= 4,
           let bg = a[0] as? String, let tx = a[1] as? String,
           let mu = a[2] as? String, let lk = a[3] as? String {
            return [bg, tx, mu, lk]
        }
        let day = Config.day
        return [day[0], day[4], day[5], day[6]]
    }

    private static let fallback = """
    <!doctype html><html lang="{LANG}"><head><meta charset="utf-8">
    <meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
    <title>spaceten</title><style>
    html,body{height:100%;margin:0;background:{bg};color:{text};
    font:16px/1.45 -apple-system,BlinkMacSystemFont,sans-serif}
    main{height:100%;display:flex;flex-direction:column;align-items:center;justify-content:center;
    gap:14px;padding:28px;text-align:center}
    p{max-width:22em}small{color:{muted}}
    a{color:{link};text-decoration:none;border:1px solid currentColor;border-radius:999px;padding:9px 18px}
    </style></head><body><main>
    <div style="opacity:.5;font-size:34px">{ICON}</div>
    <p>{DOWN}</p><small>{DOWN_SUB}</small><a href="#">{RETRY}</a>
    </main></body></html>
    """
}


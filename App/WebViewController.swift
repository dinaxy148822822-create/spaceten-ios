import UIKit
import WebKit

final class WebViewController: UIViewController, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    private(set) var web: WKWebView!
    private var pull: UIRefreshControl!

    /// куда идти, если путь пришёл извне (клик по уведомлению, схема spaceten://)
    var pendingPath: String?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        let cfg = WKWebViewConfiguration()
        cfg.websiteDataStore = .default()
        cfg.defaultWebpagePreferences.allowsContentJavaScript = true
        cfg.preferences.javaScriptCanOpenWindowsAutomatically = false
        cfg.allowsInlineMediaPlayback = false
        cfg.allowsPictureInPictureMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []
        cfg.userContentController.add(self, name: "ipc")
        for s in Bridge.scripts() { cfg.userContentController.addUserScript(s) }

        let w = WKWebView(frame: .zero, configuration: cfg)
        w.navigationDelegate = self
        w.uiDelegate = self
        w.allowsBackForwardNavigationGestures = true
        w.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(w)
        NSLayoutConstraint.activate([
            w.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            w.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            w.topAnchor.constraint(equalTo: view.topAnchor),
            w.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        let r = UIRefreshControl()
        r.addTarget(self, action: #selector(reload), for: .valueChanged)
        w.scrollView.refreshControl = r
        pull = r
        web = w

        Bridge.shared.attach(self)
        Notify.shared.onPath = { [weak self] p in self?.open(path: p) }
        open(path: pendingPath)
    }

    /// открыть путь на сайте; nil это главная
    func open(path: String?) {
        let p = path.flatMap(Config.path) ?? "/"
        guard let u = URL(string: Config.siteString + p) else { return }
        web.load(URLRequest(url: u))
    }

    @objc private func reload() {
        if web.url?.absoluteString.hasPrefix(Config.ownBase.absoluteString) == true {
            open(path: nil)
        } else {
            web.reload()
        }
    }

    /// своя страница «сайт не отвечает»
    private func showDown(_ why: String) {
        let html = OwnPage.html(to: nil, reason: why)
        web.loadHTMLString(html, baseURL: Config.ownBase)
        pull.endRefreshing()
    }

    // MARK: - WKNavigationDelegate

    func webView(_ webView: WKWebView,
                 decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url else { return decisionHandler(.allow) }

        if url.absoluteString.hasPrefix(Config.ownBase.absoluteString) {
            return decisionHandler(.allow)
        }
        if url.scheme == "spaceten" {
            open(path: url.path)
            return decisionHandler(.cancel)
        }
        if Config.local(url) != nil {
            return decisionHandler(.allow)
        }

        // чужой адрес или новое окно: у сайта новых окон нет, открываем снаружи
        if action.navigationType == .linkActivated || action.targetFrame == nil {
            UIApplication.shared.open(url)
            return decisionHandler(.cancel)
        }
        return decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        pull.endRefreshing()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        pull.endRefreshing()
    }

    func webView(_ webView: WKWebView,
                 didFailProvisionalNavigation navigation: WKNavigation!,
                 withError error: Error) {
        if (error as NSError).code == NSURLErrorCancelled { return }
        showDown(describe(error))
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()
    }

    private func describe(_ e: Error) -> String {
        let n = e as NSError
        switch n.code {
        case NSURLErrorServerCertificateUntrusted, NSURLErrorServerCertificateHasBadDate,
             NSURLErrorServerCertificateHasUnknownRoot, NSURLErrorServerCertificateNotYetValid:
            return "iOS не доверяет сертификату \(Config.siteString)"
        case NSURLErrorCannotFindHost, NSURLErrorCannotConnectToHost, NSURLErrorNetworkConnectionLost:
            return "нет связи с \(Config.siteString)"
        case NSURLErrorAppTransportSecurityRequiresSecureConnection:
            return "запрещено правилами безопасности iOS (ATS)"
        default:
            return "\(n.domain) \(n.code)"
        }
    }

    // MARK: - WKUIDelegate

    /// окон у сайта нет: ссылки с target=_blank уходят в Safari
    func webView(_ webView: WKWebView,
                 createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction,
                 windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let u = navigationAction.request.url {
            if Config.local(u) != nil, let p = Config.local(u) {
                open(path: p)
            } else {
                UIApplication.shared.open(u)
            }
        }
        return nil
    }

    func webView(_ webView: WKWebView,
                 runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping () -> Void) {
        let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "ok", style: .default) { _ in completionHandler() })
        present(a, animated: true)
    }

    func webView(_ webView: WKWebView,
                 runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping (Bool) -> Void) {
        let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "ok", style: .default) { _ in completionHandler(true) })
        a.addAction(UIAlertAction(title: "cancel", style: .cancel) { _ in completionHandler(false) })
        present(a, animated: true)
    }

    // MARK: - WKScriptMessageHandler

    func userContentController(_ controller: WKUserContentController,
                              didReceive message: WKScriptMessage) {
        guard message.name == "ipc" else { return }
        if let s = message.body as? String {
            Bridge.shared.handle(s, from: web)
        } else if JSONSerialization.isValidJSONObject(message.body),
                  let d = try? JSONSerialization.data(withJSONObject: message.body) {
            Bridge.shared.handle(String(data: d, encoding: .utf8) ?? "", from: web)
        }
    }
}

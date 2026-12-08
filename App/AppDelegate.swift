import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        Notify.shared.setup()
        let controller = WebViewController()
        let w = UIWindow(frame: UIScreen.main.bounds)
        w.rootViewController = controller
        w.makeKeyAndVisible()
        window = w

        if let a = launchOptions?[.url] as? URL {
            controller.open(path: a.path)
        }
        return true
    }

    func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
        guard url.scheme == Config.id else { return false }
        (window?.rootViewController as? WebViewController)?.open(path: url.path)
        return true
    }

    func applicationDidBecomeActive(_ application: UIApplication) {
        // как клик по значку: ничего не чистим, счётчик живёт как на десктопе
    }
}

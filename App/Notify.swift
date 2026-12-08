import UIKit
import UserNotifications

/// локальные уведомления. Push с сервера у iOS без своего бэкенда нет,
/// поэтому всё, что происходит при открытом приложении, показываем сразу.
final class Notify: NSObject, UNUserNotificationCenterDelegate {
    static let shared = Notify()

    /// нажали на уведомление: нужно открыть этот путь
    var onPath: ((String) -> Void)?

    func setup() {
        let c = UNUserNotificationCenter.current()
        c.delegate = self
        c.requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    func show(title: String, body: String, path: String?) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        if let path { content.userInfo = ["path": path] }
        let req = UNNotificationRequest(identifier: UUID().uuidString,
                                        content: content,
                                        trigger: UNTimeIntervalNotificationTrigger(timeInterval: 0.7, repeats: false))
        UNUserNotificationCenter.current().add(req)
    }

    func clear() {
        let c = UNUserNotificationCenter.current()
        c.removeAllDeliveredNotifications()
    }

    func badge(_ n: Int) {
        if #available(iOS 16.0, *) {
            UNUserNotificationCenter.current().setBadgeCount(max(0, n))
        } else {
            UIApplication.shared.applicationIconBadgeNumber = max(0, n)
        }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                              willPresent notification: UNNotification,
                              withCompletionHandler completion: @escaping (UNNotificationPresentationOptions) -> Void) {
        completion([.banner, .sound, .list])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                              didReceive response: UNNotificationResponse,
                              withCompletionHandler completion: @escaping () -> Void) {
        if let p = response.notification.request.content.userInfo["path"] as? String {
            onPath?(p)
        }
        completion()
    }
}

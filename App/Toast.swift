import UIKit

/// то же, что тосты на десктопе, только внутри окна
final class Toast {
    static let shared = Toast()
    private var window: UIWindow?
    private var hideWork: DispatchWorkItem?

    func show(_ text: String, seconds: Double = 3.0) {
        guard !text.isEmpty else { return }
        DispatchQueue.main.async { self.present(text, seconds: seconds) }
    }

    private func present(_ text: String, seconds: Double) {
        dismiss()
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        guard let scene else { return }

        let w = UIWindow(windowScene: scene)
        w.windowLevel = .alert + 1
        w.backgroundColor = .clear
        w.rootViewController = UIViewController()
        w.rootViewController?.view.backgroundColor = .clear

        let label = UILabel()
        label.text = text
        label.numberOfLines = 0
        label.textAlignment = .center
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.textColor = .white

        let box = UIView()
        box.backgroundColor = UIColor.black.withAlphaComponent(0.82)
        box.layer.cornerRadius = 18
        box.layer.cornerCurve = .continuous
        box.translatesAutoresizingMaskIntoConstraints = false
        label.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(label)
        w.rootViewController?.view.addSubview(box)

        let safe = w.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            box.centerXAnchor.constraint(equalTo: w.centerXAnchor),
            box.topAnchor.constraint(equalTo: safe.topAnchor, constant: 8),
            box.widthAnchor.constraint(lessThanOrEqualTo: safe.widthAnchor, constant: -24),
            label.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 16),
            label.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -16),
            label.topAnchor.constraint(equalTo: box.topAnchor, constant: 12),
            label.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -12)
        ])

        box.alpha = 0
        w.isHidden = false
        UIView.animate(withDuration: 0.18) { box.alpha = 1 }
        window = w

        let work = DispatchWorkItem { [weak self] in self?.dismiss() }
        hideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + max(1.2, seconds), execute: work)
    }

    private func dismiss() {
        hideWork?.cancel()
        hideWork = nil
        guard let w = window else { return }
        window = nil
        UIView.animate(withDuration: 0.16, animations: {
            w.rootViewController?.view.alpha = 0
        }, completion: { _ in w.isHidden = true })
    }
}

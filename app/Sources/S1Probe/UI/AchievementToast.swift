// SPDX-License-Identifier: GPL-3.0-or-later
// The achievement toast (decision 0222): when the Steam client shim records an
// unlock during a play, the host shows it over the game, as Steam's overlay
// would; the overlay itself stays off. Emulator-mode unlocks are the
// emulator's own and do not toast here.

#if canImport(UIKit)
import UIKit

@MainActor
enum AchievementToast {
    private static var queue: [String] = []
    private static var showing = false

    /// An unlock the shim just recorded, by its display name.
    static func show(_ name: String) {
        queue.append(name)
        next()
    }

    private static func next() {
        guard !showing, !queue.isEmpty,
              let window = UIApplication.shared.connectedScenes
                  .compactMap({ $0 as? UIWindowScene })
                  .flatMap(\.windows)
                  .first(where: \.isKeyWindow) else { return }
        showing = true
        let name = queue.removeFirst()
        let card = UIView()
        card.backgroundColor = UIColor(red: 21 / 255, green: 26 / 255, blue: 33 / 255, alpha: 0.94)
        card.layer.cornerRadius = 16
        card.layer.borderWidth = 1
        card.layer.borderColor = UIColor(red: 42 / 255, green: 51 / 255, blue: 64 / 255, alpha: 1).cgColor
        card.isUserInteractionEnabled = false
        let title = UILabel()
        title.text = "Achievement unlocked"
        title.font = .systemFont(ofSize: 12, weight: .semibold)
        title.textColor = UIColor(red: 245 / 255, green: 181 / 255, blue: 68 / 255, alpha: 1)
        let label = UILabel()
        label.text = name
        label.font = .systemFont(ofSize: 15, weight: .semibold)
        label.textColor = UIColor(red: 238 / 255, green: 245 / 255, blue: 245 / 255, alpha: 1)
        label.numberOfLines = 2
        for v in [title, label] {
            v.translatesAutoresizingMaskIntoConstraints = false
            card.addSubview(v)
        }
        card.translatesAutoresizingMaskIntoConstraints = false
        window.addSubview(card)
        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: window.safeAreaLayoutGuide.topAnchor, constant: 12),
            card.centerXAnchor.constraint(equalTo: window.centerXAnchor),
            card.widthAnchor.constraint(lessThanOrEqualTo: window.widthAnchor, constant: -48),
            title.topAnchor.constraint(equalTo: card.topAnchor, constant: 10),
            title.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            title.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            label.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 2),
            label.leadingAnchor.constraint(equalTo: title.leadingAnchor),
            label.trailingAnchor.constraint(equalTo: title.trailingAnchor),
            label.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -10),
        ])
        card.alpha = 0
        card.transform = CGAffineTransform(translationX: 0, y: -16)
        UIView.animate(withDuration: 0.3) {
            card.alpha = 1
            card.transform = .identity
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.5) {
            UIView.animate(withDuration: 0.3, animations: { card.alpha = 0 }) { _ in
                card.removeFromSuperview()
                showing = false
                next()
            }
        }
    }
}
#endif

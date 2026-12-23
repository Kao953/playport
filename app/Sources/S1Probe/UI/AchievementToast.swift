// SPDX-License-Identifier: GPL-3.0-or-later
// The achievement toast (decision 0222): when the Steam client shim records an
// unlock during a play, the host shows it over the game, as Steam's overlay
// would; the overlay itself stays off. Emulator-mode unlocks are the
// emulator's own and do not toast here.

#if canImport(UIKit)
import UIKit

@MainActor
enum AchievementToast {
    private static var queue: [(name: String, description: String, language: String)] = []
    private static var showing = false

    /// An unlock the shim just recorded: its display name and description,
    /// resolved in the play's language (decision 0223).
    static func show(_ name: String, description: String = "", language: String = "english") {
        queue.append((name, description, language))
        next()
    }

    /// "Achievement unlocked" in the play's language (SteamLanguage codes);
    /// English for a code not listed.
    static func title(language: String) -> String {
        switch language {
        case "tchinese": return "已解鎖成就"
        case "schinese": return "已解锁成就"
        case "japanese": return "実績を解除"
        case "koreana": return "도전 과제 달성"
        case "french": return "Succès débloqué"
        case "german": return "Erfolg freigeschaltet"
        case "spanish", "latam": return "Logro desbloqueado"
        case "italian": return "Obiettivo sbloccato"
        case "portuguese", "brazilian": return "Conquista desbloqueada"
        case "russian": return "Достижение получено"
        case "polish": return "Osiągnięcie odblokowane"
        case "turkish": return "Başarım açıldı"
        case "thai": return "ปลดล็อกความสำเร็จ"
        case "vietnamese": return "Đã mở khóa thành tựu"
        case "ukrainian": return "Досягнення розблоковано"
        default: return "Achievement unlocked"
        }
    }

    private static func next() {
        guard !showing, !queue.isEmpty,
              let window = UIApplication.shared.connectedScenes
                  .compactMap({ $0 as? UIWindowScene })
                  .flatMap(\.windows)
                  .first(where: \.isKeyWindow) else { return }
        showing = true
        let entry = queue.removeFirst()
        let card = UIView()
        card.backgroundColor = UIColor(red: 21 / 255, green: 26 / 255, blue: 33 / 255, alpha: 0.94)
        card.layer.cornerRadius = 16
        card.layer.borderWidth = 1
        card.layer.borderColor = UIColor(red: 42 / 255, green: 51 / 255, blue: 64 / 255, alpha: 1).cgColor
        card.isUserInteractionEnabled = false
        let title = UILabel()
        title.text = Self.title(language: entry.language)
        title.font = .systemFont(ofSize: 12, weight: .semibold)
        title.textColor = UIColor(red: 245 / 255, green: 181 / 255, blue: 68 / 255, alpha: 1)
        let label = UILabel()
        label.text = entry.name
        label.font = .systemFont(ofSize: 15, weight: .semibold)
        label.textColor = UIColor(red: 238 / 255, green: 245 / 255, blue: 245 / 255, alpha: 1)
        label.numberOfLines = 2
        // The description under the name (decision 0223), when the schema
        // carries one that is not just the name again.
        let detail = UILabel()
        detail.text = entry.description
        detail.font = .systemFont(ofSize: 12)
        detail.textColor = UIColor(red: 143 / 255, green: 163 / 255, blue: 184 / 255, alpha: 1)
        detail.numberOfLines = 3
        let hasDetail = !entry.description.isEmpty && entry.description != entry.name
        for v in [title, label] + (hasDetail ? [detail] : []) {
            v.translatesAutoresizingMaskIntoConstraints = false
            card.addSubview(v)
        }
        card.translatesAutoresizingMaskIntoConstraints = false
        window.addSubview(card)
        var constraints = [
            card.topAnchor.constraint(equalTo: window.safeAreaLayoutGuide.topAnchor, constant: 12),
            card.centerXAnchor.constraint(equalTo: window.centerXAnchor),
            card.widthAnchor.constraint(lessThanOrEqualTo: window.widthAnchor, constant: -48),
            title.topAnchor.constraint(equalTo: card.topAnchor, constant: 10),
            title.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            title.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            label.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 2),
            label.leadingAnchor.constraint(equalTo: title.leadingAnchor),
            label.trailingAnchor.constraint(equalTo: title.trailingAnchor),
        ]
        if hasDetail {
            constraints += [
                detail.topAnchor.constraint(equalTo: label.bottomAnchor, constant: 2),
                detail.leadingAnchor.constraint(equalTo: title.leadingAnchor),
                detail.trailingAnchor.constraint(equalTo: title.trailingAnchor),
                detail.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -10),
            ]
        } else {
            constraints.append(label.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -10))
        }
        NSLayoutConstraint.activate(constraints)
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

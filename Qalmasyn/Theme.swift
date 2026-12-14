import UIKit

enum Theme {
    enum Colors {
        static let background = UIColor(hex: 0xF6F2EA)
        static let surface = UIColor(hex: 0xFFFFFF)
        static let surfaceSecondary = UIColor(hex: 0xEDE8DE)
        static let primary = UIColor(hex: 0x1F5E3B)
        static let primarySoft = UIColor(hex: 0xE4F0E8)
        static let accent = UIColor(hex: 0xC2541A)
        static let accentSoft = UIColor(hex: 0xFBECE4)
        static let textPrimary = UIColor(hex: 0x1D1B18)
        static let textSecondary = UIColor(hex: 0x6E685F)
        static let border = UIColor(hex: 0xE5DFD3)
        static let donationSoft = UIColor(hex: 0xEEEAF8)
        static let donationText = UIColor(hex: 0x5E4FA2)
    }

    enum Radius {
        static let small: CGFloat = 10
        static let medium: CGFloat = 14
        static let large: CGFloat = 20
        static let pill: CGFloat = 999
    }

    enum Format {
        private static let priceFormatter: NumberFormatter = {
            let formatter = NumberFormatter()
            formatter.numberStyle = .decimal
            formatter.groupingSeparator = " "
            return formatter
        }()

        private static let timeFormatter: DateFormatter = {
            let formatter = DateFormatter()
            formatter.dateFormat = "HH:mm"
            return formatter
        }()

        static func price(_ value: Int) -> String {
            let formatted = priceFormatter.string(from: NSNumber(value: value)) ?? "\(value)"
            return "\(formatted) ₸"
        }

        static func time(_ date: Date) -> String {
            timeFormatter.string(from: date)
        }

        static func countdown(until date: Date, from now: Date = Date()) -> String {
            let totalSeconds = max(0, Int(date.timeIntervalSince(now)))
            let hours = totalSeconds / 3600
            let minutes = (totalSeconds % 3600) / 60
            let seconds = totalSeconds % 60
            if hours > 0 {
                return "\(hours)h \(minutes)m"
            }
            if minutes > 0 {
                return "\(minutes) min"
            }
            return "\(seconds)s"
        }
    }
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        let red = CGFloat((hex & 0xFF0000) >> 16) / 255
        let green = CGFloat((hex & 0x00FF00) >> 8) / 255
        let blue = CGFloat(hex & 0x0000FF) / 255
        self.init(red: red, green: green, blue: blue, alpha: alpha)
    }
}

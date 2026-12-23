import SwiftUI
import AppIntents

extension Color {
    static let ink = Color(red: 0.11, green: 0.14, blue: 0.36)      // דיו אינדיגו
    static let deep = Color(red: 0.20, green: 0.36, blue: 0.82)     // תכלת עמוק, למילוי
    static let tekhelet = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.56, green: 0.70, blue: 1.0, alpha: 1) : UIColor(red: 0.20, green: 0.36, blue: 0.82, alpha: 1) }) // לכיתוב ולסמלים
    static let paper = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.05, green: 0.06, blue: 0.14, alpha: 1) : UIColor(red: 0.95, green: 0.96, blue: 0.99, alpha: 1) })
    static let card = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.10, green: 0.12, blue: 0.24, alpha: 1) : .white })
}

/// ניווט משותף: גם לקיצור של סירי
final class Router: ObservableObject {
    static let shared = Router()
    @Published var path: [Reading] = []
}

struct TodayIntent: AppIntent {
    static var title: LocalizedStringResource = "התהילים של היום"
    static var openAppWhenRun = true
    @MainActor func perform() async throws -> some IntentResult {
        Router.shared.path = [HebrewDay(Date()).monthly]
        return .result()
    }
}

struct Shortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: TodayIntent(), phrases: ["התהילים של היום ב\(.applicationName)", "\(.applicationName) להיום"],
                    shortTitle: "התהילים של היום", systemImageName: "book")
    }
}

@main
struct TehillimApp: App {
    init() {
        #if DEBUG
        // לבדיקות אוטומטיות בלבד: פתיחה נקייה
        if ProcessInfo.processInfo.environment["TEHILLIM_RESET"] == "1", let id = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: id)
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "he_IL"))
                .tint(.tekhelet)
        }
    }
}

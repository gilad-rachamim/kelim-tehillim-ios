import SwiftUI
import UserNotifications

struct NameSheet: View {
    let azkaraMode: Bool
    let open: (Reading) -> Void
    @Environment(\.dismiss) private var dismiss
    @AppStorage("savedName") private var name = ""
    @State private var neshama = true
    @State private var chosen: Set<Int> = []

    var body: some View {
        NavigationStack {
            Form {
                Section("השם") {
                    TextField("למשל: משה בן שרה", text: $name)
                    if azkaraMode { Toggle("להוסיף את אותיות ״נשמה״", isOn: $neshama) }
                }
                if azkaraMode {
                    Section {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4)) {
                            ForEach(Psalms.azkara, id: \.self) { n in
                                Button(gematria(n)) { chosen.formSymmetricDifference([n]) }
                                    .buttonStyle(.bordered)
                                    .tint(chosen.contains(n) ? .tekhelet : Color.primary)
                                    .accessibilityAddTraits(chosen.contains(n) ? .isSelected : [])
                            }
                        }
                    } header: { Text("מזמורים שנוהגים לומר באזכרה") } footer: { Text("המנהגים שונים – בוחרים את מה שנהוג אצלכם.") }
                }
                Button {
                    open(nameReading(name, addNeshama: azkaraMode && neshama, extra: azkaraMode ? Array(chosen) : []))
                } label: { Text("פתיחת הקריאה").font(.headline).frame(maxWidth: .infinity) }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty && chosen.isEmpty)
            }
            .navigationTitle(azkaraMode ? "לעילוי נשמה" : "תהילים לפי שם")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("סגור") { dismiss() } } }
        }
    }
}

struct AboutSheet: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("remind") private var remind = false
    @AppStorage("remindMinutes") private var minutes = 8 * 60
    @State private var denied = false

    private var time: Binding<Date> {
        Binding(
            get: { Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date() },
            set: {
                let c = Calendar.current.dateComponents([.hour, .minute], from: $0)
                minutes = (c.hour ?? 8) * 60 + (c.minute ?? 0)
            })
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("תזכורת יומית") {
                    Toggle("להזכיר לי לקרוא", isOn: $remind)
                    if remind { DatePicker("בשעה", selection: time, displayedComponents: .hourAndMinute) }
                    if denied { Text("ההתראות חסומות. אפשר לאשר בהגדרות האייפון.").font(.footnote).foregroundStyle(.red) }
                }
                Section("אודות") {
                    Text("בחינם, בלי הגבלה, בלי הרשמה ובלי פרסומות. עובד בלי אינטרנט. חלק ממיזם הכלים של גילעד רחמים – מיזם חסד, בלי כוונת רווח.")
                    Link("עוד כלים באתר", destination: URL(string: "https://hakelim.com/kelim/")!)
                }
                Section("מקור הנוסח") {
                    Text("״מקרא על פי המסורה״, ברישיון CC BY-SA 4.0, דרך ספריא. מנוקד, בלי טעמים; מוצג הקרי.").font(.footnote)
                    Link("תנאי הרישיון", destination: URL(string: "https://creativecommons.org/licenses/by-sa/4.0/deed.he")!)
                }
            }
            .navigationTitle("תזכורת ואודות")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("סגור") { dismiss() } } }
            .onChange(of: remind) { schedule() }
            .onChange(of: minutes) { schedule() }
        }
    }

    private func schedule() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard remind else { return }
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            DispatchQueue.main.async {
                denied = !granted
                guard granted else { remind = false; return }
                let content = UNMutableNotificationContent()
                content.title = "תהילים יומי"
                content.body = "הפרקים של היום מחכים לך."
                content.sound = .default
                var when = DateComponents()
                when.hour = minutes / 60
                when.minute = minutes % 60
                center.add(UNNotificationRequest(identifier: "daily", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: true)))
            }
        }
    }
}

struct GuideView: View {
    let done: () -> Void
    @State private var page = 0
    private let pages: [(String, String, String)] = [
        ("book.fill", "פותחים – וקוראים", "במסך הראשון מחכים הפרקים של היום לפי התאריך העברי. אפשר לעבור לחלוקה לפי ימי השבוע."),
        ("square.grid.3x3.fill", "הספר נצבע", "בסוף הקריאה לוחצים ״קראתי״, והפרקים נצבעים במפה של כל 150 המזמורים."),
        ("flame.fill", "לפי שם ולאזכרה", "כותבים שם ומקבלים את קטעי פרק קי״ט לפי אותיותיו. הכול עובד בלי אינטרנט."),
    ]

    var body: some View {
        VStack(spacing: 20) {
            HStack { Spacer(); Button("דלג", action: done).font(.headline).padding() }
            TabView(selection: $page) {
                ForEach(pages.indices, id: \.self) { i in
                    VStack(spacing: 22) {
                        Image(systemName: pages[i].0).font(.system(size: 84))
                        Text(pages[i].1).font(.largeTitle.bold()).multilineTextAlignment(.center)
                        Text(pages[i].2).font(.title3).multilineTextAlignment(.center)
                    }
                    .padding(32).tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            Button {
                if page < pages.count - 1 { withAnimation { page += 1 } } else { done() }
            } label: {
                Text(page < pages.count - 1 ? "הבא" : "מתחילים").font(.title3.bold())
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(.white, in: Capsule()).foregroundStyle(Color.ink)
            }
            .padding(24)
        }
        .foregroundStyle(.white)
        .tint(.white)
        .background(LinearGradient(colors: [.deep, .ink], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
    }
}

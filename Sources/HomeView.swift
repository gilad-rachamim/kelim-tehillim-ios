import SwiftUI

struct HomeView: View {
    @ObservedObject private var router = Router.shared
    @AppStorage("seenGuide") private var seenGuide = false
    @AppStorage("readChapters") private var readRaw = ""
    @AppStorage("weekly") private var weekly = false
    @AppStorage("lastChapter") private var lastChapter = 0
    @State private var offset = 0
    @State private var sheet: SheetKind?
    @State private var confirmReset = false

    enum SheetKind: String, Identifiable { case name, azkara, about; var id: String { rawValue } }

    private var day: HebrewDay { HebrewDay(Calendar.current.date(byAdding: .day, value: offset, to: Date()) ?? Date()) }
    private var read: Set<Int> { Set(readRaw.split(separator: ",").compactMap { Int($0) }) }

    var body: some View {
        NavigationStack(path: $router.path) {
            ScrollView {
                VStack(spacing: 18) {
                    todayCard
                    if lastChapter > 0 { resumeRow }
                    intentions
                    bookMap
                }
                .padding(16)
            }
            .background(Color.paper)
            .navigationTitle("תהילים יומי")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { seenGuide = false } label: { Image(systemName: "questionmark.circle") }.accessibilityLabel("הדרכה")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { sheet = .about } label: { Image(systemName: "bell") }.accessibilityLabel("תזכורת ואודות")
                }
            }
            .navigationDestination(for: Reading.self) { ReaderView(reading: $0) }
            .onAppear {
                // לצילום האוטומטי בסימולטור בלבד
                if UserDefaults.standard.string(forKey: "shot") == "reader" { router.path = [day.monthly] }
            }
        }
        .sheet(item: $sheet) { kind in
            Group {
                switch kind {
                case .name: NameSheet(azkaraMode: false) { open($0) }
                case .azkara: NameSheet(azkaraMode: true) { open($0) }
                case .about: AboutSheet()
                }
            }
            .environment(\.layoutDirection, .rightToLeft)
        }
        .fullScreenCover(isPresented: Binding(get: { !seenGuide }, set: { seenGuide = !$0 })) {
            GuideView { seenGuide = true }.environment(\.layoutDirection, .rightToLeft)
        }
    }

    private func open(_ reading: Reading) {
        sheet = nil
        router.path = [reading]
    }

    private var todayCard: some View {
        let reading = weekly ? day.weekly : day.monthly
        return VStack(spacing: 14) {
            HStack {
                Button { offset -= 1 } label: { Image(systemName: "chevron.backward").frame(width: 44, height: 44) }.accessibilityLabel("יום קודם")
                Spacer()
                VStack(spacing: 2) {
                    Text(offset == 0 ? "היום" : offset == 1 ? "מחר" : offset == -1 ? "אתמול" : "יום אחר").font(.caption).opacity(0.8)
                    Text(day.title).font(.headline)
                }
                Spacer()
                Button { offset += 1 } label: { Image(systemName: "chevron.forward").frame(width: 44, height: 44) }.accessibilityLabel("יום הבא")
            }
            Text(reading.rangeText)
                .font(.system(.largeTitle, design: .serif).bold())
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)
            NavigationLink(value: reading) {
                Text("קוראים עכשיו").font(.title3.bold()).frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(.white, in: Capsule()).foregroundStyle(Color.ink)
            }
            Picker("חלוקה", selection: $weekly) {
                Text("לפי החודש").tag(false)
                Text("לפי השבוע").tag(true)
            }
            .pickerStyle(.segmented)
            .colorScheme(.dark)
        }
        .foregroundStyle(.white)
        .padding(18)
        .background(LinearGradient(colors: [.deep, .ink], startPoint: .top, endPoint: .bottom), in: RoundedRectangle(cornerRadius: 28))
    }

    private var resumeRow: some View {
        NavigationLink(value: Reading(title: "המשך קריאה", passages: (lastChapter...150).prefix(5).map { Passage(chapter: $0) })) {
            Label("ממשיכים מפרק \(gematria(lastChapter, marks: true))", systemImage: "bookmark.fill")
                .font(.headline).frame(maxWidth: .infinity, alignment: .leading).padding(14)
                .background(Color.card, in: RoundedRectangle(cornerRadius: 16))
        }
    }

    private var intentions: some View {
        HStack(spacing: 10) {
            tile("לפי שם", "character.book.closed") { sheet = .name }
            tile("לאזכרה", "flame") { sheet = .azkara }
            NavigationLink(value: Reading(title: "תיקון הכללי", passages: Psalms.tikkun.map { Passage(chapter: $0) })) {
                tileLabel("תיקון הכללי", "sparkles")
            }
        }
    }

    private func tile(_ title: String, _ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { tileLabel(title, icon) }
    }

    private func tileLabel(_ title: String, _ icon: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon).font(.title2)
            Text(title).font(.subheadline.bold()).lineLimit(2).multilineTextAlignment(.center).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, minHeight: 76)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 18))
    }

    private var bookMap: some View {
        let done = read
        let todays = Set((weekly ? day.weekly : day.monthly).passages.map(\.chapter))
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("הספר שלי").font(.title2.bold())
                Spacer()
                Text("\(done.count) מתוך 150").font(.subheadline).foregroundStyle(.secondary)
                if !done.isEmpty {
                    Button { confirmReset = true } label: { Text("מחדש").frame(minWidth: 44, minHeight: 44) }.font(.subheadline)
                }
            }
            ProgressView(value: Double(done.count), total: 150)
            Text("במסגרת: הפרקים של היום. בצבע: מה שכבר קראתם.").font(.caption).foregroundStyle(.secondary)
            ForEach(Psalms.books, id: \.0) { name, range in
                Text(name).font(.footnote.bold()).foregroundStyle(.secondary).padding(.top, 6)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
                    ForEach(Array(range), id: \.self) { n in
                        NavigationLink(value: Reading(title: "פרק \(gematria(n, marks: true))", passages: [Passage(chapter: n)])) {
                            Text(gematria(n))
                                .font(.system(.body, design: .serif).bold())
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .foregroundStyle(done.contains(n) ? .white : Color.primary)
                                .background(done.contains(n) ? Color.deep : Color.card, in: RoundedRectangle(cornerRadius: 10))
                                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(todays.contains(n) ? Color.tekhelet : .clear, lineWidth: 2.5))
                        }
                        .accessibilityLabel("פרק \(n)" + (done.contains(n) ? ", נקרא" : ""))
                    }
                }
            }
        }
        .confirmationDialog("לאפס את סימוני הקריאה?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("איפוס", role: .destructive) { readRaw = "" }
        }
    }
}

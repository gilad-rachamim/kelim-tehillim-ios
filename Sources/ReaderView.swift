import SwiftUI

struct ReaderView: View {
    let reading: Reading
    @AppStorage("fontSize") private var fontSize = 24.0
    @AppStorage("readChapters") private var readRaw = ""
    @AppStorage("lastChapter") private var lastChapter = 0
    @State private var finished = false
    @State private var pinchStart: Double?

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(Array(reading.passages.enumerated()), id: \.offset) { _, passage in
                    page(passage)
                }
                Button {
                    markRead()
                } label: {
                    Label(finished ? "נצבע בספר שלי" : "קראתי", systemImage: finished ? "checkmark.circle.fill" : "checkmark")
                        .font(.title3.bold()).frame(maxWidth: .infinity).padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .tint(.deep)
                .clipShape(Capsule())
            }
            .padding(14)
        }
        .background(Color.paper)
        .navigationTitle(reading.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { fontSize = max(18, fontSize - 2) } label: { Image(systemName: "textformat.size.smaller") }.accessibilityLabel("הקטנת הכתב")
                Button { fontSize = min(48, fontSize + 2) } label: { Image(systemName: "textformat.size.larger") }.accessibilityLabel("הגדלת הכתב")
            }
        }
        .simultaneousGesture(MagnifyGesture()
            .onChanged { value in
                let base = pinchStart ?? fontSize
                pinchStart = base
                fontSize = min(48, max(18, base * value.magnification))
            }
            .onEnded { _ in pinchStart = nil })
        .sensoryFeedback(.success, trigger: finished) { _, now in now }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private func page(_ passage: Passage) -> some View {
        let verses = Psalms.all.indices.contains(passage.chapter - 1) ? Psalms.all[passage.chapter - 1] : []
        let range = passage.verses ?? 1...max(1, verses.count)
        let body = range.filter { $0 <= verses.count }.reduce(Text("")) { text, n in
            text + Text("\(gematria(n)) ").font(.system(size: fontSize * 0.55, weight: .bold)).foregroundColor(.tekhelet)
                + Text(verses[n - 1] + " ").font(.system(size: fontSize, design: .serif))
        }
        return VStack(spacing: 10) {
            Text(passage.caption ?? "פרק \(gematria(passage.chapter, marks: true))")
                .font(.headline).foregroundStyle(Color.tekhelet)
            body.lineSpacing(fontSize * 0.35)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(18)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 20))
        .contextMenu {
            Button { lastChapter = passage.chapter } label: { Label("סימנייה כאן", systemImage: "bookmark") }
            ShareLink(item: "תהילים פרק \(gematria(passage.chapter, marks: true))\n" + range.filter { $0 <= verses.count }.map { verses[$0 - 1] }.joined(separator: " "))
        }
    }

    private func markRead() {
        var done = Set(readRaw.split(separator: ",").compactMap { Int($0) })
        for passage in reading.passages {
            // חלק מפרק קי״ט (לפי שם או חצי יום) לא צובע את הפרק כולו
            if passage.verses == nil { done.insert(passage.chapter) }
        }
        if reading.passages.contains(where: { $0.verses == 97...176 }) { done.insert(119) }
        readRaw = done.sorted().map(String.init).joined(separator: ",")
        if lastChapter > 0, let last = reading.passages.last, last.verses == nil, last.chapter >= lastChapter {
            lastChapter = last.chapter < 150 ? last.chapter + 1 : 0
        }
        finished = true
    }
}

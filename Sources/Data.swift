import Foundation

/// הנוסח: "מקרא על פי המסורה" (MAM), CC BY-SA 4.0 – ראו מסך "אודות"
enum Psalms {
    static let all: [[String]] = {
        guard let url = Bundle.main.url(forResource: "psalms", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let parsed = try? JSONDecoder().decode([[String]].self, from: data) else { return [] }
        return parsed
    }()

    static let month = [(1,9),(10,17),(18,22),(23,28),(29,34),(35,38),(39,43),(44,48),(49,54),(55,59),(60,65),(66,68),(69,71),(72,76),(77,78),(79,82),(83,87),(88,89),(90,96),(97,103),(104,105),(106,107),(108,112),(113,118),(119,119),(119,119),(120,134),(135,139),(140,144),(145,150)]
    static let week = [(1,29),(30,50),(51,72),(73,89),(90,106),(107,119),(120,150)]
    static let books: [(String, ClosedRange<Int>)] = [("ספר ראשון", 1...41), ("ספר שני", 42...72), ("ספר שלישי", 73...89), ("ספר רביעי", 90...106), ("ספר חמישי", 107...150)]
    static let tikkun = [16,32,41,42,59,77,90,105,137,150]
    static let azkara = [16,17,33,72,91,104,130]
    static let alefbet = Array("אבגדהוזחטיכלמנסעפצקרשת")
}

/// קטע לקריאה: פרק שלם או חלק ממנו
struct Passage: Hashable, Identifiable {
    let chapter: Int
    var verses: ClosedRange<Int>? = nil
    var caption: String? = nil
    var id: String { "\(chapter)-\(verses?.lowerBound ?? 0)-\(caption ?? "")" }
}

struct Reading: Hashable {
    let title: String
    let passages: [Passage]
}

func gematria(_ number: Int, marks: Bool = false) -> String {
    let table: [(Int, String)] = [(400,"ת"),(300,"ש"),(200,"ר"),(100,"ק"),(90,"צ"),(80,"פ"),(70,"ע"),(60,"ס"),(50,"נ"),(40,"מ"),(30,"ל"),(20,"כ"),(10,"י"),(9,"ט"),(8,"ח"),(7,"ז"),(6,"ו"),(5,"ה"),(4,"ד"),(3,"ג"),(2,"ב"),(1,"א")]
    var n = number, s = ""
    while n > 0 {
        if n == 15 { s += "טו"; break }
        if n == 16 { s += "טז"; break }
        guard let (value, letter) = table.first(where: { $0.0 <= n }) else { break }
        s += letter
        n -= value
    }
    guard marks else { return s }
    if s.count < 2 { return s + "׳" }
    s.insert("״", at: s.index(before: s.endIndex))
    return s
}

struct HebrewDay {
    let date: Date
    let day: Int
    let monthLength: Int
    let weekday: Int   // 0 = ראשון
    let title: String

    init(_ date: Date) {
        var cal = Calendar(identifier: .hebrew)
        cal.locale = Locale(identifier: "he_IL")
        self.date = date
        day = cal.component(.day, from: date)
        monthLength = cal.range(of: .day, in: .month, for: date)?.count ?? 30
        weekday = Calendar(identifier: .gregorian).component(.weekday, from: date) - 1
        let f = DateFormatter()
        f.calendar = cal
        f.locale = Locale(identifier: "he_IL")
        f.dateFormat = "EEEE"
        let weekdayName = f.string(from: date)
        f.dateFormat = "MMMM"
        title = "\(weekdayName), \(gematria(day, marks: true)) ב\(f.string(from: date))"
    }

    /// חלוקת החודש; בחודש של 29 יום מצרפים ביום כ״ט את חלק יום ל׳
    var monthly: Reading {
        let name = "תהילים ליום \(gematria(day, marks: true)) בחודש"
        if day == 25 { return Reading(title: name, passages: [Passage(chapter: 119, verses: 1...96)]) }
        if day == 26 { return Reading(title: name, passages: [Passage(chapter: 119, verses: 97...176)]) }
        var (a, b) = Psalms.month[day - 1]
        if day == 29 && monthLength == 29 { b = 150; a = 140 }
        return Reading(title: name, passages: (a...b).map { Passage(chapter: $0) })
    }

    var weekly: Reading {
        let (a, b) = Psalms.week[weekday]
        let names = ["ראשון","שני","שלישי","רביעי","חמישי","שישי","שבת"]
        let name = weekday == 6 ? "תהילים לשבת" : "תהילים ליום \(names[weekday])"
        return Reading(title: name, passages: (a...b).map { Passage(chapter: $0) })
    }
}

extension Reading {
    var rangeText: String {
        guard let first = passages.first, let last = passages.last else { return "" }
        if first.chapter == last.chapter {
            if let v = first.verses { return "פרק \(gematria(first.chapter, marks: true)), פסוקים \(gematria(v.lowerBound))–\(gematria(v.upperBound))" }
            return "פרק \(gematria(first.chapter, marks: true))"
        }
        return "פרקים \(gematria(first.chapter, marks: true))–\(gematria(last.chapter, marks: true))"
    }
}

/// קטעי פרק קי״ט לפי אותיות השם: לכל אות שמונה פסוקים. סופיות נקראות כרגילות.
func nameReading(_ name: String, addNeshama: Bool, extra: [Int]) -> Reading {
    let finals: [Character: Character] = ["ך":"כ","ם":"מ","ן":"נ","ף":"פ","ץ":"צ"]
    let letters = (name + (addNeshama ? "נשמה" : "")).map { finals[$0] ?? $0 }
    var passages = extra.sorted().map { Passage(chapter: $0) }
    for letter in letters {
        guard let i = Psalms.alefbet.firstIndex(of: letter) else { continue }
        let start = i * 8 + 1
        passages.append(Passage(chapter: 119, verses: start...(start + 7), caption: "אות \(letter)"))
    }
    let clean = name.trimmingCharacters(in: .whitespaces)
    return Reading(title: clean.isEmpty ? "תהילים לפי שם" : "תהילים – \(clean)", passages: passages)
}

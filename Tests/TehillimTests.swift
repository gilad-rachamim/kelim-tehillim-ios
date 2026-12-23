import XCTest
@testable import Tehillim

final class TehillimTests: XCTestCase {
    func testText() {
        XCTAssertEqual(Psalms.all.count, 150)
        XCTAssertEqual(Psalms.all[118].count, 176)
        XCTAssertFalse(Psalms.all.contains { $0.isEmpty })
    }

    func testGematria() {
        XCTAssertEqual(gematria(15), "טו")
        XCTAssertEqual(gematria(16), "טז")
        XCTAssertEqual(gematria(115), "קטו")
        XCTAssertEqual(gematria(1, marks: true), "א׳")
        XCTAssertEqual(gematria(119, marks: true), "קי״ט")
    }

    /// שנה וחצי של ימים: כל יום תקין, וכל חודש עברי שלם מכסה את כל הספר
    func testEveryDay() {
        var cal = Calendar(identifier: .hebrew)
        cal.timeZone = .current
        var covered = Set<Int>()
        var full = false
        for i in 0..<560 {
            let day = HebrewDay(Date(timeIntervalSince1970: 1_790_000_000 + Double(i) * 86_400))
            let reading = day.monthly
            XCTAssertFalse(reading.passages.isEmpty, day.title)
            for passage in reading.passages + day.weekly.passages {
                XCTAssertTrue((1...150).contains(passage.chapter))
                if let verses = passage.verses { XCTAssertLessThanOrEqual(verses.upperBound, Psalms.all[passage.chapter - 1].count) }
            }
            if day.day == 1 { covered = []; full = true }
            covered.formUnion(reading.passages.map(\.chapter))
            if full && day.day == day.monthLength { XCTAssertEqual(covered.count, 150, "חודש שנגמר ב-\(day.title)") }
        }
    }

    func testWeekCoversBook() {
        XCTAssertEqual(Set(Psalms.week.flatMap { Array($0.0...$0.1) }).count, 150)
    }

    func testName() {
        let reading = nameReading("חיים", addNeshama: false, extra: [])
        XCTAssertEqual(reading.passages.count, 4)
        XCTAssertEqual(reading.passages.last?.caption, "אות מ")
        XCTAssertEqual(nameReading("דן", addNeshama: true, extra: [16]).passages.count, 7)
    }
}

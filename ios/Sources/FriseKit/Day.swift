import Foundation

/// Un jour du calendrier, sans heure ni fuseau : c'est ce que manipule une frise.
/// Stocké comme un nombre de jours depuis le 1er janvier 1970, écrit « AAAA-MM-JJ » dans les fichiers
/// (le même format que la version web, pour que l'import et l'export restent compatibles).
public struct Day: Hashable, Comparable, Sendable, Codable, CustomStringConvertible {
    public let serial: Int

    public init(serial: Int) { self.serial = serial }

    public init?(y: Int, m: Int, d: Int) {
        guard (1...9999).contains(y), (1...12).contains(m), d >= 1, d <= Day.daysIn(y, m) else { return nil }
        serial = Day.daysFromCivil(y, m, d)
    }

    /// N'accepte que des dates qui existent : « 2023-02-30 » est refusé.
    public init?(iso: String) {
        let p = iso.split(separator: "-", omittingEmptySubsequences: false)
        guard iso.utf8.count == 10, p.count == 3, p[0].count == 4, p[1].count == 2, p[2].count == 2,
              p.allSatisfy({ $0.allSatisfy(\.isASCII) && $0.allSatisfy(\.isNumber) }),
              let y = Int(p[0]), let m = Int(p[1]), let d = Int(p[2]) else { return nil }
        self.init(y: y, m: m, d: d)
    }

    public var ymd: (y: Int, m: Int, d: Int) { Day.civilFromDays(serial) }
    public var year: Int { ymd.y }
    public var month: Int { ymd.m }
    public var day: Int { ymd.d }
    public var iso: String { let c = ymd; return String(format: "%04d-%02d-%02d", c.y, c.m, c.d) }
    public var description: String { iso }

    public static func < (a: Day, b: Day) -> Bool { a.serial < b.serial }

    public func adding(days n: Int) -> Day { Day(serial: serial + n) }
    /// Ajoute des mois en gardant le jour quand c'est possible (31 janvier + 1 mois = 28 ou 29 février).
    public func adding(months n: Int) -> Day {
        let c = ymd, total = c.y * 12 + (c.m - 1) + n
        let y = total / 12, m = total % 12 + 1
        return Day(y: y, m: m, d: min(c.d, Day.daysIn(y, m))) ?? self
    }
    public func adding(years n: Int) -> Day { adding(months: 12 * n) }
    public var startOfMonth: Day { Day(serial: serial - (day - 1)) }
    public var endOfMonth: Day { let c = ymd; return Day(y: c.y, m: c.m, d: Day.daysIn(c.y, c.m))! }
    /// Le même jour une autre année (le 29 février devient le 28 si l'année n'est pas bissextile).
    public func sameDay(inYear y: Int) -> Day? {
        let c = ymd
        return Day(y: y, m: c.m, d: min(c.d, Day.daysIn(y, c.m)))
    }

    /// Âge révolu entre deux jours.
    public static func years(from a: Day, to b: Day) -> Int {
        let x = a.ymd, z = b.ymd
        return z.y - x.y - ((z.m, z.d) < (x.m, x.d) ? 1 : 0)
    }

    // MARK: Conversion avec les dates système (sélecteurs de date, horloge)

    public init(date: Date, calendar: Calendar = .current) {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        self = Day(y: c.year!, m: c.month!, d: c.day!) ?? Day(serial: 0)
    }
    public static func today(_ now: Date = Date(), calendar: Calendar = .current) -> Day { Day(date: now, calendar: calendar) }
    public func date(calendar: Calendar = .current) -> Date {
        let c = ymd
        return calendar.date(from: DateComponents(year: c.y, month: c.m, day: c.d, hour: 12)) ?? Date(timeIntervalSince1970: Double(serial) * 86_400)
    }

    // MARK: Codable : une chaîne « AAAA-MM-JJ »

    public init(from decoder: Decoder) throws {
        let s = try decoder.singleValueContainer().decode(String.self)
        guard let d = Day(iso: s) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Date invalide : \(s)"))
        }
        self = d
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(iso)
    }

    // MARK: Calendrier grégorien (algorithmes de H. Hinnant, sans dépendre du fuseau horaire)

    public static func isLeap(_ y: Int) -> Bool { (y % 4 == 0 && y % 100 != 0) || y % 400 == 0 }
    public static func daysIn(_ y: Int, _ m: Int) -> Int {
        [31, isLeap(y) ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][m - 1]
    }
    static func daysFromCivil(_ y0: Int, _ m: Int, _ d: Int) -> Int {
        let y = m <= 2 ? y0 - 1 : y0
        let era = (y >= 0 ? y : y - 399) / 400
        let yoe = y - era * 400
        let doy = (153 * (m + (m > 2 ? -3 : 9)) + 2) / 5 + d - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        return era * 146_097 + doe - 719_468
    }
    static func civilFromDays(_ z0: Int) -> (y: Int, m: Int, d: Int) {
        let z = z0 + 719_468
        let era = (z >= 0 ? z : z - 146_096) / 146_097
        let doe = z - era * 146_097
        let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365
        let doy = doe - (365 * yoe + yoe / 4 - yoe / 100)
        let mp = (5 * doy + 2) / 153
        let d = doy - (153 * mp + 2) / 5 + 1
        let m = mp + (mp < 10 ? 3 : -9)
        return (yoe + era * 400 + (m <= 2 ? 1 : 0), m, d)
    }
}

public let monthNames = ["janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre", "octobre", "novembre", "décembre"]
public let monthShort = ["janv.", "févr.", "mars", "avr.", "mai", "juin", "juil.", "août", "sept.", "oct.", "nov.", "déc."]

public extension Day {
    /// « 14 mars 1997 »
    var longText: String { "\(day == 1 ? "1er" : String(day)) \(monthNames[month - 1]) \(year)" }
    /// « mars 1997 »
    var monthText: String { "\(monthNames[month - 1]) \(year)" }
}

public func plural(_ n: Int, _ word: String) -> String { "\(n) \(word)\(abs(n) > 1 ? "s" : "")" }

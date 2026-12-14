import Foundation

/// Lecture tolérante d'une frise (fichier de l'app, sauvegarde ou export de la version web) :
/// on garde ce qui est valide, on répare ce qui peut l'être, et on ne plante jamais.
public extension Frise {
    static func load(_ data: Data) -> Frise? {
        guard let any = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) else { return nil }
        return sanitized(any)
    }

    static func sanitized(_ any: Any?) -> Frise? {
        guard let d = any as? [String: Any], let birth = day(d["birth"]) else { return nil }
        var seen = Set<String>()
        func id(_ v: Any?) -> String {
            var s = str(v)
            if s.isEmpty || seen.contains(s) { s = makeID() }   // deux éléments ne partagent jamais un identifiant
            seen.insert(s)
            return s
        }
        func arr(_ k: String) -> [[String: Any]] { (d[k] as? [Any])?.compactMap { $0 as? [String: Any] } ?? [] }
        func span<T: TimeSpan>(_ o: inout T, _ x: [String: Any]) {
            if let e = day(x["end"]) { o.end = e < o.start ? o.start : e } else { o.end = nil }
            o.savedEnd = o.end == nil ? day(x["_end"]) : nil
        }

        var lanes = arr("lanes").map { Lane(id: id($0["id"]), name: str($0["name"]), hue: hue($0["hue"], 22)) }
        if lanes.isEmpty { lanes = defaultLanes() }
        let laneIDs = Set(lanes.map(\.id))
        let lane = { (v: Any?) -> String in let s = str(v); return laneIDs.contains(s) ? s : lanes[0].id }

        let eras: [Era] = arr("eras").compactMap { x in
            guard let s = day(x["start"]) else { return nil }
            var e = Era(id: id(x["id"]), title: str(x["title"]), start: s, end: nil, hue: hue(x["hue"], 205), mood: mood(x["mood"]), note: str(x["note"]))
            span(&e, x); return e
        }
        let arcs: [Arc] = arr("arcs").compactMap { x in
            guard let s = day(x["start"]) else { return nil }
            var a = Arc(id: id(x["id"]), laneId: lane(x["laneId"]), title: str(x["title"]), start: s, end: nil, note: str(x["note"]))
            span(&a, x); return a
        }
        let events: [Moment] = arr("events").compactMap { x in
            guard let dt = day(x["date"]) else { return nil }
            return Moment(id: id(x["id"]), laneId: lane(x["laneId"]), title: str(x["title"]), date: dt, mood: mood(x["mood"]), note: str(x["note"]))
        }
        return Frise(birth: birth, lanes: lanes, eras: eras, arcs: arcs, events: events,
                     sample: isTrue(d["sample"]) ? true : nil,
                     showMood: isBool(d["showMood"]) && !isTrue(d["showMood"]) ? false : nil)
    }

    /// JSON lisible, clés triées, sans le marqueur « exemple ».
    func exportData() -> Data {
        var copy = self; copy.sample = nil
        return copy.jsonData()
    }
    func jsonData() -> Data {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return (try? enc.encode(self)) ?? Data()
    }
}

private func day(_ v: Any?) -> Day? { (v as? String).flatMap(Day.init(iso:)) }
private func isBool(_ v: Any?) -> Bool {
    guard let n = v as? NSNumber else { return false }
    return CFGetTypeID(n) == CFBooleanGetTypeID()
}
private func isTrue(_ v: Any?) -> Bool {
    if isBool(v) { return (v as! NSNumber).boolValue }
    if let n = v as? NSNumber { return n.doubleValue != 0 }
    if let s = v as? String { return !s.isEmpty }
    return false
}
private func str(_ v: Any?) -> String {
    switch v {
    case nil, is NSNull: return ""
    case let s as String: return s
    case let n as NSNumber where isBool(n): return n.boolValue ? "true" : "false"
    case let n as NSNumber:
        let x = n.doubleValue
        return x == x.rounded() && abs(x) < 1e15 ? String(Int(x)) : String(x)
    default: return ""
    }
}
private func hue(_ v: Any?, _ dflt: Double) -> Double {
    if let n = v as? NSNumber, !isBool(n), n.doubleValue.isFinite { return n.doubleValue }
    if let s = v as? String, let x = Double(s), x.isFinite { return x }
    return dflt
}
private func mood(_ v: Any?) -> Mood? {
    guard let n = v as? NSNumber, !isBool(n), n.doubleValue == n.doubleValue.rounded() else { return nil }
    return Mood(rawValue: n.intValue)
}

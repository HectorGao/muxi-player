import Foundation

public enum LibraryStudio {
    public static let featured = ["Disney+", "Netflix", "HBO", "Apple TV+"]

    public static func canonicalName(_ name: String) -> String? {
        let name = name.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        switch key(name) {
        case "disney", "disney+", "disney plus", "disney+ originals", "disney channel",
             "disney television animation", "disney branded television", "disney television studios",
             "the walt disney company", "walt disney television", "walt disney pictures",
             "walt disney animation studios", "迪士尼", "迪士尼+":
            return "Disney+"
        case "netflix", "netflix studios", "netflix animation", "netflix original", "netflix originals", "奈飞", "网飞":
            return "Netflix"
        case "hbo", "hbo max", "hbo original", "hbo originals", "hbo entertainment", "hbo documentary films",
             "home box office", "home box office (hbo)", "max", "max original", "max originals":
            return "HBO"
        case "apple tv", "apple tv+", "apple tv plus", "apple tv+ originals", "apple studios",
             "apple originals", "apple original films", "apple inc.", "苹果":
            return "Apple TV+"
        case "": return nil
        default: return name
        }
    }

    static func key(_ name: String) -> String {
        name.folding(options: [.caseInsensitive, .widthInsensitive], locale: Locale(identifier: "en_US_POSIX"))
    }
}

public extension MediaItem {
    var studioNames: [String] {
        var seen = Set<String>()
        return (Studios ?? []).compactMap { studio in
            guard let name = studio.Name.flatMap(LibraryStudio.canonicalName),
                  seen.insert(LibraryStudio.key(name)).inserted else { return nil }
            return name
        }
    }
}

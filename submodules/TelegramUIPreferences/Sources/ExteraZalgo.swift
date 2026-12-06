import Foundation

private func exteraIsExemptMark(_ value: UInt32) -> Bool {
    if value >= 0xFE00 && value <= 0xFE0F {
        return true
    }
    if value >= 0xE0100 && value <= 0xE01EF {
        return true
    }
    if value == 0x20E3 {
        return true
    }
    return false
}

private func exteraIsStackedMark(_ scalar: Unicode.Scalar) -> Bool {
    if scalar.value < 0x300 {
        return false
    }
    if exteraIsExemptMark(scalar.value) {
        return false
    }
    switch scalar.properties.generalCategory {
    case .nonspacingMark, .enclosingMark:
        return true
    default:
        return false
    }
}

/// EXT-088: drops combining marks stacked more than three in a row ("Zalgo" text); everything else is kept as is.
public func exteraFilterZalgo(_ string: String) -> String {
    let maxRun = 3
    var run = 0
    var needsFiltering = false
    for scalar in string.unicodeScalars {
        if exteraIsStackedMark(scalar) {
            run += 1
            if run > maxRun {
                needsFiltering = true
                break
            }
        } else if !exteraIsExemptMark(scalar.value) {
            run = 0
        }
    }
    if !needsFiltering {
        return string
    }

    var result = String.UnicodeScalarView()
    run = 0
    for scalar in string.unicodeScalars {
        if exteraIsStackedMark(scalar) {
            run += 1
            if run > maxRun {
                continue
            }
        } else if !exteraIsExemptMark(scalar.value) {
            run = 0
        }
        result.append(scalar)
    }
    return String(result)
}

/// Applies the filter only when the setting is on.
public func exteraFilteredText(_ string: String) -> String {
    if ExteraSettingsStore.current.filterZalgo {
        return exteraFilterZalgo(string)
    }
    return string
}

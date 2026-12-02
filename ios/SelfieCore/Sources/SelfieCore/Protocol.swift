import Foundation

/// A command sent from the watch to the phone.
public enum WatchCommand: Equatable {
    case shoot(id: Int)
}

/// Messages sent from the phone back to the watch.
public enum PhoneReply {
    /// Acknowledges a `shoot` command; the countdown is starting.
    public static func countdown(id: Int) -> [String: Any] {
        return ["evt": "countdown", "id": id]
    }
}

/// Parses a message received from the Garmin Connect IQ SDK.
///
/// Accepts `[String: Any]`, `[AnyHashable: Any]` and `NSDictionary` (all keys
/// must be strings). `"cmd"` must be `"shoot"` and `"id"` an integral number
/// (`Int` or `NSNumber`). Booleans (Swift `Bool` or Bool-backed `NSNumber`)
/// and non-integral numbers such as 3.5 are rejected. Returns nil otherwise.
public func parseCommand(_ message: Any) -> WatchCommand? {
    guard let dict = stringKeyedDictionary(from: message),
          let cmd = dict["cmd"] as? String, cmd == "shoot",
          let rawId = dict["id"],
          let id = integerValue(of: rawId)
    else {
        return nil
    }
    return .shoot(id: id)
}

private func stringKeyedDictionary(from message: Any) -> [String: Any]? {
    if let dict = message as? [String: Any] {
        return dict
    }
    if let dict = message as? [AnyHashable: Any] {
        var result = [String: Any]()
        for (key, value) in dict {
            guard let name = key as? String else { return nil }
            result[name] = value
        }
        return result
    }
    if let dict = message as? NSDictionary {
        var result = [String: Any]()
        for key in dict.allKeys {
            guard let name = key as? String, let value = dict[key] else { return nil }
            result[name] = value
        }
        return result
    }
    return nil
}

private func integerValue(of value: Any) -> Int? {
    // A native Swift Bool boxed in Any. (`value is Bool` is not usable here:
    // on Apple platforms it is also true for NSNumber 0 and 1.)
    if type(of: value) == Bool.self {
        return nil
    }
    if let number = value as? NSNumber {
        if isBooleanNumber(number) {
            return nil
        }
        return exactInt(number)
    }
    // Fallback for platforms where a native Int does not bridge to NSNumber.
    return value as? Int
}

private func isBooleanNumber(_ number: NSNumber) -> Bool {
    #if canImport(Darwin)
    return CFGetTypeID(number) == CFBooleanGetTypeID()
    #else
    return String(cString: number.objCType) == "c"
    #endif
}

private func exactInt(_ number: NSNumber) -> Int? {
    let candidate = number.intValue
    // Round-trip checks reject fractions (3.5), NaN/infinity and values that
    // do not fit in Int.
    guard NSNumber(value: candidate) == number,
          number.doubleValue == Double(candidate)
    else {
        return nil
    }
    return candidate
}

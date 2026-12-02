/// Drops a command whose id equals the last accepted one (the watch may
/// resend the same command). Any different id is accepted, including a lower
/// one, because the watch's counter restarts when the watch app restarts.
public struct ShotDeduper {
    private var lastId: Int?

    public init() {}

    public mutating func shouldHandle(id: Int) -> Bool {
        if id == lastId {
            return false
        }
        lastId = id
        return true
    }
}

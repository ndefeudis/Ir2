import Foundation

/// The last status the app read from the car, kept where the widget can read it.
/// The widget never talks to the car itself: the car is only reachable on its own Wi-Fi,
/// and only with the pairing key and counter, which stay with the app.
public struct CarSnapshot: Codable, Sendable, Equatable {
    public var carName: String
    public var status: CarStatus
    /// when the app got this status from the car
    public var at: Date

    public init(carName: String, status: CarStatus, at: Date = Date()) {
        self.carName = carName
        self.status = status
        self.at = at
    }

    /// The colour the car shows while the phone holds the light, nil otherwise.
    public var ambientColor: UInt32? {
        guard status.ambient.holding, let hex = status.ambient.color else { return nil }
        return AmbientPalette.parse(hex)
    }
}

/// A JSON file in the app group's shared folder (or any folder, for tests).
public struct SnapshotStore: Sendable {
    public static let appGroup = "group.dev.ir2.companion"
    public static let widgetKind = "Ir2CarStatus"

    let url: URL?

    /// The app group's store. Without the app group entitlement it reads nothing and saves nothing.
    public init() {
        url = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: Self.appGroup)?
            .appendingPathComponent("car-snapshot.json")
    }

    public init(fileURL: URL) { url = fileURL }

    public func load() -> CarSnapshot? {
        guard let url, let data = try? Data(contentsOf: url) else { return nil }
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        return try? dec.decode(CarSnapshot.self, from: data)
    }

    public func save(_ s: CarSnapshot) {
        guard let url else { return }
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        guard let data = try? enc.encode(s) else { return }
        try? data.write(to: url, options: .atomic)
    }

    public func clear() {
        guard let url else { return }
        try? FileManager.default.removeItem(at: url)
    }
}

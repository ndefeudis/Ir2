import XCTest
@testable import Ir2Kit

final class SnapshotTests: XCTestCase {
    func testRoundTripAndClear() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("ir2-snapshot-\(UUID().uuidString).json")
        let store = SnapshotStore(fileURL: url)
        XCTAssertNil(store.load())

        let status = CarStatus(parked: true,
                               ambient: .init(holding: true, color: "ff321d", brightness: 6),
                               guard: .init(onlyInPark: true))
        let snap = CarSnapshot(carName: "Ioniq 5", status: status, at: Date(timeIntervalSince1970: 1_800_000_000))
        store.save(snap)
        XCTAssertEqual(store.load(), snap)
        XCTAssertEqual(snap.ambientColor, 0xff321d)

        store.clear()
        XCTAssertNil(store.load())
    }

    func testNoColourWhenTheCarHoldsTheLight() {
        let status = CarStatus(parked: nil,
                               ambient: .init(holding: false, color: "ff321d", brightness: 6),
                               guard: .init(onlyInPark: false))
        XCTAssertNil(CarSnapshot(carName: "Car", status: status).ambientColor)
    }
}

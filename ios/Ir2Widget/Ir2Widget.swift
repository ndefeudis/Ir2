import Ir2Kit
import SwiftUI
import WidgetKit

/// The car's status on the Home and Lock Screen. It shows the last status the Ir2 app read
/// from the car (the car only answers on its own Wi-Fi, to the app), with how old it is.
@main
struct Ir2WidgetBundle: WidgetBundle {
    var body: some Widget { CarStatusWidget() }
}

struct CarStatusWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: SnapshotStore.widgetKind, provider: SnapshotProvider()) { entry in
            CarStatusView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Car status")
        .description("Gear, ambient light and Only in Park, as the Ir2 app last read them.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct SnapshotEntry: TimelineEntry {
    let date: Date
    let snapshot: CarSnapshot?
}

struct SnapshotProvider: TimelineProvider {
    static let sample = CarSnapshot(
        carName: "Ioniq 5",
        status: CarStatus(parked: true, ambient: .init(holding: true, color: "10f4fc", brightness: 6), guard: .init(onlyInPark: true)),
        at: Date().addingTimeInterval(-300))

    func placeholder(in context: Context) -> SnapshotEntry { SnapshotEntry(date: Date(), snapshot: Self.sample) }

    func getSnapshot(in context: Context, completion: @escaping (SnapshotEntry) -> Void) {
        let s = SnapshotStore().load()
        completion(SnapshotEntry(date: Date(), snapshot: s ?? (context.isPreview ? Self.sample : nil)))
    }

    /// One entry: the app reloads the widget each time it reads the car, and the age counts up by itself.
    func getTimeline(in context: Context, completion: @escaping (Timeline<SnapshotEntry>) -> Void) {
        completion(Timeline(entries: [SnapshotEntry(date: Date(), snapshot: SnapshotStore().load())], policy: .never))
    }
}

// MARK: - what each status reads as

extension CarSnapshot {
    var gearLetter: String { status.parked == true ? "P" : status.parked == false ? "–" : "?" }
    var gearText: String { status.parked == true ? "In Park" : status.parked == false ? "Not in Park" : "Gear unknown" }
    var gearSymbol: String { status.parked == true ? "parkingsign.circle.fill" : status.parked == false ? "car.side.fill" : "questionmark.circle" }

    var ambientText: String {
        guard status.ambient.holding else { return "Car's own" }
        if status.ambient.brightness == 0 { return "Off" }
        return status.ambient.brightness.map { "Phone · \($0)/10" } ?? "From phone"
    }

    var guardText: String { status.guard.onlyInPark ? "On" : "Off" }
}

extension Color {
    init(rgb: UInt32) {
        self.init(red: Double(rgb >> 16 & 255) / 255, green: Double(rgb >> 8 & 255) / 255, blue: Double(rgb & 255) / 255)
    }
}

// MARK: - views

struct CarStatusView: View {
    @Environment(\.widgetFamily) private var family
    let entry: SnapshotEntry

    var body: some View {
        if let s = entry.snapshot {
            switch family {
            case .accessoryInline: Text("\(s.carName) · \(s.gearText)")
            case .accessoryCircular: Circular(s: s)
            case .accessoryRectangular: Rectangular(s: s)
            case .systemMedium: Medium(s: s)
            default: Small(s: s)
            }
        } else {
            NotConnected(family: family)
        }
    }
}

/// "5 min ago": counts up on its own between reloads.
struct Age: View {
    let at: Date
    var body: some View { Text(at, style: .relative) + Text(" ago") }
}

struct Swatch: View {
    let s: CarSnapshot
    var size: CGFloat = 12
    var body: some View {
        if let c = s.ambientColor, s.status.ambient.brightness != 0 {
            Circle().fill(Color(rgb: c)).frame(width: size, height: size)
                .overlay(Circle().strokeBorder(.primary.opacity(0.25), lineWidth: 1))
        } else {
            Image(systemName: "lightbulb").font(.system(size: size * 0.9)).foregroundStyle(.secondary).frame(width: size, height: size)
        }
    }
}

struct GearBadge: View {
    let s: CarSnapshot
    var size: CGFloat
    var body: some View {
        Text(s.gearLetter)
            .font(.system(size: size * 0.62, weight: .bold, design: .rounded))
            .foregroundStyle(s.status.parked == true ? Color.white : Color.primary)
            .frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: size * 0.24)
                .fill(s.status.parked == true ? AnyShapeStyle(Color.blue) : AnyShapeStyle(.fill.secondary)))
            .widgetAccentable()
            .accessibilityLabel(s.gearText)
    }
}

struct Small: View {
    let s: CarSnapshot
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(s.carName).font(.caption.weight(.semibold)).foregroundStyle(.secondary).lineLimit(1)
            HStack(spacing: 10) {
                GearBadge(s: s, size: 44)
                Text(s.gearText).font(.headline).lineLimit(2).minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
            HStack(spacing: 6) {
                Swatch(s: s)
                Text(s.ambientText).font(.footnote).lineLimit(1).minimumScaleFactor(0.8)
            }
            Age(at: s.at).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

struct Medium: View {
    let s: CarSnapshot
    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text(s.carName).font(.subheadline.weight(.semibold)).lineLimit(1)
                GearBadge(s: s, size: 64)
                Text(s.gearText).font(.footnote).foregroundStyle(.secondary).lineLimit(1)
            }
            .frame(maxHeight: .infinity, alignment: .topLeading)
            VStack(alignment: .leading, spacing: 10) {
                Row(title: "Ambient light") {
                    HStack(spacing: 6) { Swatch(s: s); Text(s.ambientText) }
                }
                Row(title: "Only in Park") {
                    Label(s.guardText, systemImage: s.status.guard.onlyInPark ? "lock.fill" : "lock.open")
                        .labelStyle(.titleAndIcon)
                }
                Spacer(minLength: 0)
                Age(at: s.at).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

struct Row<Value: View>: View {
    let title: String
    @ViewBuilder var value: Value
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title).font(.caption2).foregroundStyle(.secondary)
            value.font(.subheadline.weight(.medium)).lineLimit(1).minimumScaleFactor(0.8)
        }
    }
}

struct Circular: View {
    let s: CarSnapshot
    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                Image(systemName: "car.fill").font(.caption2)
                Text(s.gearLetter).font(.system(size: 22, weight: .bold, design: .rounded))
            }
        }
        .accessibilityLabel("\(s.carName), \(s.gearText)")
    }
}

struct Rectangular: View {
    let s: CarSnapshot
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Label(s.carName, systemImage: s.gearSymbol).font(.headline).lineLimit(1)
            Text("\(s.gearText) · Light: \(s.ambientText)").lineLimit(1).minimumScaleFactor(0.7)
            Age(at: s.at).foregroundStyle(.secondary).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct NotConnected: View {
    let family: WidgetFamily
    var body: some View {
        switch family {
        case .accessoryInline: Text("Ir2: not paired")
        case .accessoryCircular:
            ZStack { AccessoryWidgetBackground(); Image(systemName: "car") }
        case .accessoryRectangular:
            VStack(alignment: .leading) {
                Label("Ir2", systemImage: "car").font(.headline)
                Text("Open Ir2 to pair").foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        default:
            VStack(spacing: 6) {
                Image(systemName: "car.side").font(.title2).foregroundStyle(.secondary)
                Text("Open Ir2 on the car's Wi-Fi to see its status")
                    .font(.footnote).multilineTextAlignment(.center).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

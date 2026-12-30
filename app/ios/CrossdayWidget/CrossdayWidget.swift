//  Crossyear home-screen and lock-screen widgets.
//  Reads the summary the app writes to the shared App Group and shows
//  today, your streak, this week and this month for your first activity.

import WidgetKit
import SwiftUI

// MARK: - Data the app shares

struct WActivity: Codable, Identifiable {
    let id: String
    let name: String
    let today: Bool
    let streak: Int
    let month: [Int]
    let week: [Int]?
}

struct WData: Codable {
    let signedIn: Bool
    let color: String?
    let day: Int?
    let daysInMonth: Int?
    let firstWeekday: Int?
    let monthName: String?
    let activities: [WActivity]
}

enum Store {
    static let appGroup = "group.com.kanpariya.crossyear"
    static func load() -> WData? {
        guard let s = UserDefaults(suiteName: appGroup)?.string(forKey: "widget"),
              let d = s.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(WData.self, from: d)
    }
}

extension Color {
    init(hex: String?) {
        var h = (hex ?? "#e0323f").trimmingCharacters(in: .whitespaces)
        if h.hasPrefix("#") { h.removeFirst() }
        var v: UInt64 = 0
        Scanner(string: h).scanHexInt64(&v)
        self = Color(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
}

// MARK: - Timeline

struct Entry: TimelineEntry {
    let date: Date
    let data: WData?
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: Date(), data: sample) }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(Entry(date: Date(), data: Store.load() ?? sample))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        // Refresh just after midnight so "today" rolls over; the app also refreshes it after every change.
        let next = Calendar.current.startOfDay(for: Date().addingTimeInterval(86400)).addingTimeInterval(60)
        completion(Timeline(entries: [Entry(date: Date(), data: Store.load())], policy: .after(next)))
    }
    var sample: WData {
        WData(signedIn: true, color: "#e0323f", day: 18, daysInMonth: 30, firstWeekday: 6, monthName: "November",
              activities: [WActivity(id: "x", name: "Gym", today: true, streak: 5,
                                     month: (1...30).map { $0 <= 18 && $0 % 3 != 0 ? 1 : 0 },
                                     week: [1, 1, 0, 1, 1, -1, -1])])
    }
}

// MARK: - Pieces

struct DayCell: View {
    let state: Int   // 1 done, 0 not yet, -1 future
    let isToday: Bool
    let color: Color
    var body: some View {
        RoundedRectangle(cornerRadius: 3.5, style: .continuous)
            .fill(state == 1 ? color : Color.primary.opacity(state == -1 ? 0.04 : 0.09))
            .overlay(
                Group {
                    if state == 1 {
                        Image(systemName: "xmark").font(.system(size: 7, weight: .heavy)).foregroundColor(.white)
                    }
                }
            )
            .overlay(RoundedRectangle(cornerRadius: 3.5, style: .continuous).stroke(isToday ? color : .clear, lineWidth: 1.5))
            .aspectRatio(1, contentMode: .fit)
    }
}

struct EmptyStateView: View {
    let text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: "square.grid.3x3.fill").foregroundColor(Color(hex: "#e0323f"))
            Text(text).font(.system(size: 13, weight: .semibold)).foregroundColor(.primary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

// MARK: - Small: streak + this week

struct SmallView: View {
    let a: WActivity
    let color: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(a.name).font(.system(size: 13, weight: .semibold)).lineLimit(1)
            Spacer(minLength: 0)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text("\(a.streak)").font(.system(size: 38, weight: .bold, design: .rounded)).foregroundColor(color)
                Text(a.streak == 1 ? "day" : "days").font(.system(size: 12, weight: .medium)).foregroundColor(.secondary)
            }
            Text(a.today ? "Crossed off today" : "Not logged yet").font(.system(size: 11)).foregroundColor(.secondary)
            HStack(spacing: 3) {
                ForEach(Array((a.week ?? Array(repeating: 0, count: 7)).enumerated()), id: \.offset) { i, s in
                    DayCell(state: s, isToday: i == ((Calendar.current.component(.weekday, from: Date()) + 5) % 7), color: color)
                }
            }
        }
    }
}

// MARK: - Medium: this month grid + streak

struct MediumView: View {
    let d: WData
    let a: WActivity
    let color: Color
    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text(a.name).font(.system(size: 15, weight: .semibold)).lineLimit(1)
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text("\(a.streak)").font(.system(size: 34, weight: .bold, design: .rounded)).foregroundColor(color)
                    Text("day streak").font(.system(size: 12, weight: .medium)).foregroundColor(.secondary)
                }
                Spacer(minLength: 0)
                Label(a.today ? "Done today" : "Log today", systemImage: a.today ? "checkmark.circle.fill" : "plus.circle")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(a.today ? color : .secondary)
            }
            .frame(width: 110, alignment: .leading)
            VStack(alignment: .leading, spacing: 4) {
                Text(d.monthName ?? "").font(.system(size: 11, weight: .semibold)).foregroundColor(.secondary)
                let lead = d.firstWeekday ?? 0
                let n = d.daysInMonth ?? a.month.count
                let today = d.day ?? 0
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 3), count: 7), spacing: 3) {
                    ForEach(0..<(lead + n), id: \.self) { i in
                        if i < lead {
                            Color.clear.aspectRatio(1, contentMode: .fit)
                        } else {
                            let day = i - lead + 1
                            DayCell(state: day > today ? -1 : (a.month.indices.contains(day - 1) ? a.month[day - 1] : 0),
                                    isToday: day == today, color: color)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Lock screen

struct RectView: View {
    let a: WActivity
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(a.name).font(.headline).lineLimit(1)
            Text("\(a.streak)-day streak").font(.caption)
            Text(a.today ? "Done today ✕" : "Not logged yet").font(.caption2)
        }
    }
}

struct CrossdayWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: Entry
    var body: some View {
        let d = entry.data
        let color = Color(hex: d?.color)
        Group {
            if d == nil || d?.signedIn == false {
                EmptyStateView(text: "Open Crossyear and sign in")
            } else if let a = d?.activities.first, let d = d {
                switch family {
                case .systemMedium: MediumView(d: d, a: a, color: color)
                case .accessoryRectangular: RectView(a: a)
                case .accessoryCircular:
                    VStack(spacing: 0) {
                        Text("\(a.streak)").font(.system(size: 20, weight: .bold, design: .rounded))
                        Image(systemName: a.today ? "xmark" : "circle").font(.system(size: 9, weight: .bold))
                    }
                default: SmallView(a: a, color: color)
                }
            } else {
                EmptyStateView(text: "Add your first activity in Crossyear")
            }
        }
        .widgetURL(URL(string: "crossyear://today"))
        .modifier(WidgetBackground())
    }
}

struct WidgetBackground: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            content.containerBackground(for: .widget) { Color(UIColor.systemBackground) }
        } else {
            content.padding().background(Color(UIColor.systemBackground))
        }
    }
}

@main
struct CrossdayWidget: Widget {
    let kind = "CrossdayWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            CrossdayWidgetView(entry: entry)
        }
        .configurationDisplayName("Crossyear")
        .description("Your streak and this month at a glance.")
        .supportedFamilies(supported)
    }
    var supported: [WidgetFamily] {
        if #available(iOSApplicationExtension 16.0, *) {
            return [.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular]
        }
        return [.systemSmall, .systemMedium]
    }
}

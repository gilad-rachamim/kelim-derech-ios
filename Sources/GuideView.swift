import SwiftUI

/// First-run guide: three road stations.
struct GuideView: View {
    var done: () -> Void
    @State private var station = 0

    private let stations = [
        ("road.lanes", "יוצאים לדרך", "לוחצים על הכפתור הצהוב הגדול ותפילת הדרך נפתחת מיד, גם בלי אינטרנט."),
        ("speaker.wave.2.fill", "קוראים או שומעים", "בוחרים נוסח למטה. אפשר לקרוא לבד, או להקשיב להקראה בקול."),
        ("location.north.line.fill", "לאן ירושלים", "בשלט הירוק יש מצפן. רק כשמפעילים אותו נבקש את המיקום, והוא נשאר בטלפון."),
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("תחנה \(station + 1) מתוך \(stations.count)").font(.headline)
                Spacer()
                Button("דלג", action: done).font(.headline).frame(minWidth: 44, minHeight: 44)
            }
            .padding(.horizontal, 24)
            ScrollView {
                VStack(spacing: 22) {
                    let current = stations[station]
                    Image(systemName: current.0).font(.system(size: 64)).foregroundStyle(Palette.returnInk)
                        .accessibilityHidden(true)
                    RoadSign { Text(current.1).font(.title.bold()).multilineTextAlignment(.center) }
                    Text(current.2).font(.title3).multilineTextAlignment(.center)
                }
                .padding(24)
            }
            RoadView().frame(height: 110).background(Palette.sand)
            Button {
                if station < stations.count - 1 { station += 1 } else { done() }
            } label: {
                Text(station < stations.count - 1 ? "לתחנה הבאה" : "מתחילים")
                    .font(.title3.bold())
                    .foregroundStyle(Palette.asphaltText)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(Palette.lane, in: Capsule())
            }
            .buttonStyle(.plain)
            .padding(20)
        }
        .foregroundStyle(Palette.ink)
        .background(Palette.sky.ignoresSafeArea())
    }
}

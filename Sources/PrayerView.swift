import SwiftUI

struct PrayerView: View {
    let nusach: Nusach
    let returning: Bool
    @Environment(\.dismiss) private var dismiss
    @StateObject private var speaker = Speaker()
    @State private var showExtras = false
    @State private var showWhen = false

    var body: some View {
        NavigationStack {
            ScrollView {
                if let prayer = Prayer.all[nusach.rawValue] {
                    VStack(alignment: .leading, spacing: 18) {
                        RoadSign { Text("נוסח \(nusach.title)").font(.title3.bold()) }
                        blessing(prayer)
                            .font(.system(.title2, design: .serif))
                            .lineSpacing(10)
                            .accessibilityIdentifier("blessing")
                        if !returning {
                            Text("\(prayer.condition) מוסיפים: \(prayer.phrase)")
                                .font(.callout)
                        }
                        if !prayer.when.isEmpty {
                            DisclosureGroup("מתי אומרים", isExpanded: $showWhen) {
                                Text(prayer.when).font(.body).lineSpacing(4)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        DisclosureGroup("פסוקים לשמירה", isExpanded: $showExtras) {
                            VStack(alignment: .leading, spacing: 14) {
                                ForEach(Array(prayer.extras.enumerated()), id: \.offset) { _, extra in
                                    Text(extra.text)
                                        .font(extra.note ? .callout : .system(.title3, design: .serif))
                                        .lineSpacing(extra.note ? 2 : 8)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                            }
                            .padding(.top, 8)
                        }
                        Text("הנוסח הועתק מספריא (Sefaria.org), מהדורת \(prayer.version), רישיון \(prayer.license).")
                            .font(.footnote)
                    }
                    .font(.headline)
                    .foregroundStyle(Palette.ink)
                    .padding(20)
                } else {
                    Text("הנוסח לא נטען. התקינו את האפליקציה מחדש.").padding()
                }
            }
            .background(Palette.paper)
            .safeAreaInset(edge: .bottom) { readingBar }
            .navigationTitle("תפילת הדרך")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("סגור") { dismiss() } }
            }
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            speaker.stop()
        }
        .alert("אין בטלפון קול בעברית", isPresented: $speaker.noVoice) {
            Button("הבנתי", role: .cancel) {}
        } message: {
            Text("אפשר להוריד קול בעברית בהגדרות, נגישות, תוכן מוקרא, קולות.")
        }
    }

    private func blessing(_ prayer: Prayer) -> Text {
        if returning {
            return Text(prayer.before)
                + Text(prayer.phrase + " ").foregroundColor(Palette.returnInk).bold()
                + Text(prayer.after)
        }
        return Text(prayer.blessing(returning: false))
    }

    private var readingBar: some View {
        VStack(spacing: 0) {
            if speaker.isReading {
                RoadView(moving: true).frame(height: 54).background(Palette.sand)
            } else if speaker.finished {
                Text("דרך צלחה!").font(.title2.bold()).foregroundStyle(Palette.ink)
                    .frame(maxWidth: .infinity).padding(8).background(Palette.sand)
            }
            Button {
                if speaker.isReading {
                    speaker.stop()
                } else if let prayer = Prayer.all[nusach.rawValue] {
                    speaker.read(prayer.spoken(returning: returning, withExtras: showExtras))
                }
            } label: {
                Label(speaker.isReading ? "עצירה" : "הקראה בקול",
                      systemImage: speaker.isReading ? "stop.fill" : "speaker.wave.2.fill")
                    .font(.title3.bold())
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(Palette.sign, in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("read")
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
        }
        .background(.bar)
    }
}

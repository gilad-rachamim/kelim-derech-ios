import SwiftUI

struct HomeView: View {
    @AppStorage("seenGuide") private var seenGuide = false
    @AppStorage("nusach") private var nusach = Nusach.ashkenaz
    @AppStorage("returning") private var returning = false
    @State private var showPrayer = false
    @State private var showCompass = false
    @State private var departures = 0

    var body: some View {
        GeometryReader { screen in
            ScrollView {
                VStack(spacing: 0) {
                    header
                    compassSign.padding(.horizontal, 20).padding(.top, 8)
                    ZStack {
                        RoadView()
                        startButton(side: min(screen.size.width * 0.58, 230))
                    }
                    .frame(minHeight: 260, maxHeight: .infinity)
                    .background(Palette.sand)
                    .padding(.top, 14)
                    dashboard
                }
                .frame(minHeight: screen.size.height)
            }
        }
        .background(alignment: .top) { Palette.sky.ignoresSafeArea() }
        .sensoryFeedback(.impact(weight: .heavy), trigger: departures)
        .sheet(isPresented: $showPrayer) { PrayerView(nusach: nusach, returning: returning).hebrew() }
        .sheet(isPresented: $showCompass) { CompassView().hebrew() }
        .fullScreenCover(isPresented: Binding(get: { !seenGuide }, set: { seenGuide = !$0 })) {
            GuideView { seenGuide = true }.hebrew()
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Text("תפילת הדרך")
                .font(.largeTitle.bold())
                .foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button { seenGuide = false } label: {
                Image(systemName: "questionmark.circle.fill").font(.title)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel("איך זה עובד")
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    private var compassSign: some View {
        Button { showCompass = true } label: {
            RoadSign {
                HStack(spacing: 14) {
                    Image(systemName: "arrow.up").font(.title.weight(.heavy))
                    VStack(alignment: .leading) {
                        Text("ירושלים").font(.title2.bold())
                        Text("מצפן לכיוון התפילה").font(.subheadline)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 6)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("compass")
    }

    private func startButton(side: CGFloat) -> some View {
        Button {
            departures += 1
            showPrayer = true
        } label: {
            Text("יוצא לדרך")
                .font(.system(size: side * 0.17, weight: .heavy, design: .rounded))
                .multilineTextAlignment(.center)
                .foregroundStyle(Palette.asphaltText)
                .padding(18)
                .frame(width: side, height: side)
                .background(Palette.lane, in: Circle())
                .overlay(Circle().stroke(.white, lineWidth: 8))
                .shadow(color: .black.opacity(0.35), radius: 10, y: 6)
        }
        .buttonStyle(.plain)
        .padding(.vertical, 16)
        .accessibilityIdentifier("depart")
        .accessibilityHint("פותח את תפילת הדרך")
    }

    private var dashboard: some View {
        VStack(spacing: 12) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { nusachButtons }
                VStack(spacing: 8) { nusachButtons }
            }
            if let prayer = Prayer.all[nusach.rawValue] {
                Toggle(isOn: $returning) {
                    VStack(alignment: .leading) {
                        Text("להוסיף תפילה לחזרה").font(.headline)
                        Text(prayer.condition).font(.subheadline)
                    }
                }
                .accessibilityIdentifier("returning")
            }
            Text("מיזם הכלים של גילעד רחמים")
                .font(.footnote)
        }
        .foregroundStyle(Palette.ink)
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(Palette.paper)
    }

    private var nusachButtons: some View {
        ForEach(Nusach.allCases) { option in
            Button { nusach = option } label: {
                Text(option.title)
                    .font(.headline)
                    .lineLimit(1)
                    .foregroundStyle(nusach == option ? .white : Palette.ink)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .padding(.horizontal, 10)
                    .background(nusach == option ? Palette.sign : Color.clear, in: Capsule())
                    .overlay(Capsule().stroke(Palette.ink.opacity(0.35)))
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(nusach == option ? .isSelected : [])
        }
    }
}

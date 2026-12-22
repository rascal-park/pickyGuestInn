import SwiftUI

// MARK: - Book

/// The open ledger on the desk. Content is laid out in the book art's own pixels (672 x 378) times `unit`.
private struct BookSpread<Left: View, Right: View>: View {
    let back: () -> Void
    @ViewBuilder let left: (CGFloat) -> Left
    @ViewBuilder let right: (CGFloat) -> Right

    /// Writable areas of the two pages in book pixels.
    static var leftPage: CGRect { CGRect(x: 96, y: 48, width: 218, height: 266) }
    static var rightPage: CGRect { CGRect(x: 344, y: 48, width: 230, height: 266) }

    var body: some View {
        GeometryReader { proxy in
            let unit = min(proxy.size.width / 672, proxy.size.height / 378)
            ZStack(alignment: .topLeading) {
                if let book = PixelArt.cgImage("codex_book") {
                    Image(decorative: book, scale: 1).interpolation(.none).resizable()
                        .frame(width: 672 * unit, height: 378 * unit)
                }
                page(Self.leftPage, unit: unit) { left(unit) }
                page(Self.rightPage, unit: unit) { right(unit) }
                Button(action: back) { PixelImage(name: "ui_close", unit: 1.6 * unit) }
                    .buttonStyle(.plain)
                    .accessibilityLabel("닫기")
                    .accessibilityIdentifier("codex.close")
                    .offset(x: 600 * unit, y: 14 * unit)
            }
            .frame(width: 672 * unit, height: 378 * unit)
            .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
        .background(innWood.ignoresSafeArea())
    }

    private func page<Content: View>(_ rect: CGRect, unit: CGFloat, @ViewBuilder content: () -> Content) -> some View {
        content()
            .frame(width: rect.width * unit, height: rect.height * unit, alignment: .topLeading)
            .offset(x: rect.minX * unit, y: rect.minY * unit)
    }
}

/// A grid slot: paper card when found, faint dashes when not, lantern frame when chosen.
private struct Slot<Content: View>: View {
    let found: Bool
    let chosen: Bool
    let size: CGFloat
    @ViewBuilder let content: () -> Content

    var body: some View {
        ZStack(alignment: .bottom) {
            PixelImage(name: chosen ? "ui_slot_on" : found ? "ui_slot" : "ui_slot_empty", unit: size / 45)
            content().padding(.bottom, size * 0.1)
        }
        .frame(width: size, height: size)
        .clipped()
    }
}

// MARK: - Cut sprite

/// A looping idle animation made from the cut PNGs (`b_<id>_idle_<n>`), or a dark shape if not found yet.
private struct CutSprite: View {
    let id: String
    var frames = 2
    let height: CGFloat
    var silhouette = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.45)) { clock in
            let index = silhouette ? 0 : Int(clock.date.timeIntervalSinceReferenceDate / 0.45) % max(1, frames)
            if let image = InnArt.image("b_\(id)_idle_\(index)") {
                Image(uiImage: image)
                    .renderingMode(silhouette ? .template : .original)
                    .resizable().interpolation(.high).scaledToFit()
                    .foregroundStyle(innInk.opacity(0.4))
                    .frame(height: height)
            } else {
                Color.clear.frame(height: height)
            }
        }
    }
}

// MARK: - Guestbook

/// The guestbook: the party that has stayed at the inn, and what each wrote when leaving.
struct GuestbookScreen: View {
    let back: () -> Void
    @State private var selected = CodexBook.guests[1]
    @State private var zoomed = false
    @State private var pageIndex = 0
    private static let perPage = 4
    private var pageCount: Int { (CodexBook.guests.count + Self.perPage - 1) / Self.perPage }
    private let farewelled = CodexRecord.farewelled
    private let met = CodexRecord.met

    var body: some View {
        ZStack {
            BookSpread(back: back) { unit in
                leftPage(unit)
            } right: { unit in
                rightPage(unit)
            }
            if zoomed {
                GuestViewer(entry: selected, farewelled: farewelled.contains(selected.id)) { zoomed = false }
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }
        }
        .animation(.easeOut(duration: 0.2), value: zoomed)
    }

    private func leftPage(_ unit: CGFloat) -> some View {
        let size = 40 * unit
        return VStack(alignment: .leading, spacing: 4 * unit) {
            Text("방명록").inkText(19 * unit, bold: true)
            Text("함께한 손님 \(met.count)/\(CodexBook.guests.count) · 떠나간 손님 \(farewelled.count)").inkText(9 * unit, color: innInk.opacity(0.7))
            PixelImage(name: "ui_rule", unit: unit * 0.95).padding(.bottom, 4 * unit)
            VStack(spacing: 4 * unit) {
                ForEach(pageGuests) { entry in
                    let known = met.contains(entry.id)
                    Button {
                        if known { selected = entry; InnHaptic.fire(.select) }
                    } label: {
                        HStack(spacing: 8 * unit) {
                            Slot(found: known, chosen: selected.id == entry.id, size: size) {
                                CutSprite(id: entry.id, height: size * 0.8, silhouette: !known)
                            }
                            VStack(alignment: .leading, spacing: 1 * unit) {
                                Text(known ? entry.name : "???").inkText(11 * unit, bold: true)
                                Text(known ? entry.role : "아직 만나지 못했어요").inkText(7.5 * unit, color: innInk.opacity(0.6)).lineLimit(1)
                            }
                            Spacer(minLength: 0)
                            if farewelled.contains(entry.id) {
                                Circle().fill(innRedInk.opacity(0.85)).frame(width: 6 * unit, height: 6 * unit)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(!known)
                    .accessibilityLabel(known ? entry.name : "아직 만나지 못한 손님")
                    .accessibilityIdentifier("codex." + entry.id)
                }
            }
            Spacer(minLength: 0)
            HStack {
                pageButton("◀", enabled: pageIndex > 0, unit: unit) { pageIndex -= 1 }
                    .accessibilityIdentifier("codex.prev")
                Spacer()
                Text("\(pageIndex + 1) / \(pageCount)").inkText(9 * unit, color: innInk.opacity(0.7))
                Spacer()
                pageButton("▶", enabled: pageIndex < pageCount - 1, unit: unit) { pageIndex += 1 }
                    .accessibilityIdentifier("codex.next")
            }
        }
    }

    private var pageGuests: [CodexEntry] {
        let start = pageIndex * Self.perPage
        return Array(CodexBook.guests[start..<min(start + Self.perPage, CodexBook.guests.count)])
    }

    private func pageButton(_ label: String, enabled: Bool, unit: CGFloat, action: @escaping () -> Void) -> some View {
        Button {
            InnHaptic.fire(.select)
            action()
        } label: {
            Text(label).inkText(13 * unit, bold: true, color: innInk.opacity(enabled ? 0.9 : 0.25))
                .frame(width: 34 * unit, height: 22 * unit)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    /// Right page, top to bottom: photo + name/role/numbers, then wish and partner at full width (bigger type), then the farewell line.
    private func rightPage(_ unit: CGFloat) -> some View {
        let entry = selected
        return VStack(alignment: .leading, spacing: 5 * unit) {
            HStack(alignment: .top, spacing: 12 * unit) {
                Button { zoomed = true } label: {
                    Polaroid(entry: entry, width: 80 * unit, unit: unit)
                }
                .buttonStyle(.plain)
                .rotationEffect(.degrees(-1.5))
                .padding(.top, 4 * unit)
                .accessibilityLabel(entry.name + " 사진 크게 보기")
                .accessibilityIdentifier("codex.photo")
                VStack(alignment: .leading, spacing: 5 * unit) {
                    Text(entry.name).inkText(16 * unit, bold: true)
                    Text(entry.role).inkText(9 * unit, color: innInk.opacity(0.7)).fixedSize(horizontal: false, vertical: true)
                    PixelImage(name: "ui_rule", unit: unit * 0.7)
                    if let spec = entry.spec {
                        HStack(spacing: 10 * unit) {
                            stat("체력", "\(Int(spec.hp))", unit)
                            stat("공격", "\(Int(spec.atk))", unit)
                            stat("간격", String(format: "%.1f초", spec.cooldown), unit)
                        }
                    }
                    Spacer(minLength: 0)
                    Text("사진이나 글을 누르면 크게 볼 수 있어요").inkText(7 * unit, color: innInk.opacity(0.45))
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
            }
            .frame(height: 148 * unit)
            Button { zoomed = true } label: {
                VStack(alignment: .leading, spacing: 4 * unit) {
                    note("소원", entry.wish, unit)
                    note("같은 시너지", SkillBook.partnerLine(entry.id), unit)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("codex.text")
            Spacer(minLength: 0)
            farewellNote(entry, unit: unit)
        }
    }

    @ViewBuilder private func farewellNote(_ entry: CodexEntry, unit: CGFloat) -> some View {
        if entry.farewell.isEmpty {
            Text("이 여관의 주인. 떠나지 않고 아침을 기다립니다.")
                .inkText(8.5 * unit, color: innInk.opacity(0.5))
        } else if farewelled.contains(entry.id) {
            ZStack(alignment: .bottomTrailing) {
                Text("“" + entry.farewell + "”")
                    .inkText(9 * unit)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.trailing, 44 * unit)
                    .frame(maxWidth: .infinity, alignment: .leading)
                InkStamp(text: "다녀갑니다", unit: unit * 0.85)
                    .offset(x: 2 * unit, y: 6 * unit)
            }
        } else {
            Text("소원을 이루고 떠나면 이 자리에 한마디를 남겨요.")
                .inkText(8.5 * unit, color: innInk.opacity(0.5))
        }
    }

    private func stat(_ head: String, _ value: String, _ unit: CGFloat) -> some View {
        VStack(spacing: 1 * unit) {
            Text(head).inkText(8 * unit, color: innInk.opacity(0.6))
            Text(value).inkText(12 * unit, bold: true)
        }
    }

    private func note(_ head: String, _ body: String, _ unit: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 1 * unit) {
            Text(head).inkText(8 * unit, bold: true, color: innRedInk)
            Text(body).inkText(10 * unit).fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// A taped instant photo of a character's illustration (`p_<id>`, 2:3), the name written under it.
private struct Polaroid: View {
    let entry: CodexEntry
    /// Width of the picture itself.
    let width: CGFloat
    let unit: CGFloat

    private static let paper = Color(red: 0.99, green: 0.96, blue: 0.88)

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                innNight
                if let picture = InnArt.image("p_" + entry.id) {
                    Image(uiImage: picture).resizable().interpolation(.high).scaledToFill()
                }
            }
            .frame(width: width, height: width * 1.5)
            .clipped()
            .overlay(Rectangle().strokeBorder(Color.black.opacity(0.25), lineWidth: max(1, unit * 0.5)))
            Text(entry.name)
                .inkText(min(13 * unit, width * 0.12), bold: true)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(width: width, height: width * 0.16)
        }
        .padding(.horizontal, width * 0.045)
        .padding(.top, width * 0.045)
        .background(Self.paper)
        .shadow(color: .black.opacity(0.35), radius: 0, x: 2 * unit, y: 3 * unit)
        .overlay(alignment: .topLeading) {
            PixelImage(name: "ui_tape", unit: width / 70).rotationEffect(.degrees(-35)).offset(x: -width * 0.1, y: -width * 0.02)
        }
        .overlay(alignment: .topTrailing) {
            PixelImage(name: "ui_tape", unit: width / 70).rotationEffect(.degrees(35)).offset(x: width * 0.1, y: -width * 0.02)
        }
    }
}

/// Full-screen portrait view. The app stays landscape, so the portrait page is drawn rotated 90 degrees:
/// turn the phone to read it. Illustration on top, the whole record below; tap anywhere to close.
/// (No Android-side orientation change is needed when porting.)
private struct GuestViewer: View {
    let entry: CodexEntry
    let farewelled: Bool
    let close: () -> Void

    var body: some View {
        GeometryReader { proxy in
            // The portrait page has width = screen height and height = screen width.
            let w = proxy.size.height, h = proxy.size.width
            ZStack {
                Color.black.opacity(0.92).ignoresSafeArea()
                portrait(width: w, height: h)
                    .frame(width: w, height: h)
                    .rotationEffect(.degrees(90))
                    .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
                    .allowsHitTesting(false)
                Color.clear.contentShape(Rectangle()).onTapGesture(perform: close)
            }
            .overlay(alignment: .topTrailing) {
                Button(action: close) { PixelImage(name: "ui_close", unit: 2.2) }
                    .buttonStyle(.plain)
                    .padding(14)
                    .accessibilityLabel("닫기")
                    .accessibilityIdentifier("codex.viewer.close")
            }
            .ignoresSafeArea()
        }
    }

    private func portrait(width w: CGFloat, height h: CGFloat) -> some View {
        let pictureHeight = h * 0.62
        return VStack(spacing: 8) {
            ZStack {
                innNight
                if let picture = InnArt.image("p_" + entry.id) {
                    Image(uiImage: picture).resizable().interpolation(.high).scaledToFill()
                }
            }
            .frame(width: min(w - 24, pictureHeight / 1.5 * 1.0), height: min(pictureHeight, (w - 24) * 1.5))
            .clipped()
            .overlay(Rectangle().strokeBorder(Color.white.opacity(0.25), lineWidth: 1))
            sheet.frame(width: w - 24)
            Spacer(minLength: 0)
        }
        .padding(.top, 10)
    }

    private var sheet: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(entry.name).inkText(18, bold: true)
                Text(entry.role).inkText(10, color: innInk.opacity(0.65))
            }
            if let spec = entry.spec {
                Text("체력 \(Int(spec.hp)) · 공격 \(Int(spec.atk)) · 간격 \(String(format: "%.1f", spec.cooldown))초").inkText(10, bold: true)
            }
            Text(entry.note).inkText(10).fixedSize(horizontal: false, vertical: true)
            Text("소원 · " + entry.wish).inkText(10, bold: true).fixedSize(horizontal: false, vertical: true)
            Text("같은 시너지 · " + SkillBook.partnerLine(entry.id)).inkText(10, color: innRedInk)
            if farewelled && !entry.farewell.isEmpty {
                Text("“" + entry.farewell + "”").inkText(10).fixedSize(horizontal: false, vertical: true)
            }
        }
        .paper(padding: 10)
    }
}

/// A relic's icon, or a red diamond until the icon art exists.
struct RelicMark: View {
    let relic: Relic
    let size: CGFloat

    var body: some View {
        if let icon = PixelArt.cgImage("relic_" + relic.rawValue) {
            Image(decorative: icon, scale: 1).interpolation(.none).resizable().frame(width: size, height: size)
        } else {
            Text("◆").inkText(size * 0.7, color: innRedInk).frame(width: size, height: size)
        }
    }
}

// MARK: - Observation diary

/// The observation diary: one room per spread. Left page = the room and its monsters, right page = the chosen monster.
/// The arrows turn to the next room (11 rooms, order of `CodexBook.rooms`).
struct BestiaryScreen: View {
    let back: () -> Void
    @State private var roomIndex = 0
    @State private var selected = CodexBook.rooms[0].foes[0]
    private let seen = CodexRecord.seen
    private var room: CodexRoom { CodexBook.rooms[roomIndex] }
    private var roomCount: Int { CodexBook.rooms.count }

    var body: some View {
        BookSpread(back: back) { unit in
            leftPage(unit)
        } right: { unit in
            rightPage(unit)
        }
    }

    private func turn(_ step: Int) {
        roomIndex = min(max(roomIndex + step, 0), roomCount - 1)
        selected = room.foes.first { seen.contains($0.id) } ?? room.foes[0]
        InnHaptic.fire(.select)
    }

    private func leftPage(_ unit: CGFloat) -> some View {
        let size = 46 * unit
        let met = room.foes.filter { seen.contains($0.id) }.count
        return VStack(alignment: .leading, spacing: 4 * unit) {
            Text("관찰 일지").inkText(19 * unit, bold: true)
            Text("발견한 몬스터 \(seen.count) / \(CodexBook.foes.count)").inkText(9 * unit, color: innInk.opacity(0.7))
            PixelImage(name: "ui_rule", unit: unit * 0.95).padding(.bottom, 2 * unit)
            HStack(alignment: .firstTextBaseline) {
                Text(room.name).inkText(14 * unit, bold: true)
                Spacer()
                Text("\(met) / \(room.foes.count)").inkText(9 * unit, color: innInk.opacity(0.7))
            }
            Text(room.intro).inkText(8.5 * unit, color: innInk.opacity(0.7)).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 6 * unit) {
                ForEach(room.foes) { entry in
                    let known = seen.contains(entry.id)
                    Button {
                        selected = entry
                        InnHaptic.fire(.select)
                    } label: {
                        Slot(found: known, chosen: selected.id == entry.id, size: size) {
                            CutSprite(id: entry.id, height: size * (entry.role == "보스" ? 0.82 : 0.6), silhouette: !known)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(known ? entry.name : "아직 보지 못한 몬스터")
                    .accessibilityIdentifier("bestiary." + entry.id)
                }
            }
            .padding(.top, 4 * unit)
            Spacer(minLength: 0)
            HStack {
                pageButton("◀", enabled: roomIndex > 0, unit: unit) { turn(-1) }
                    .accessibilityIdentifier("bestiary.prev")
                Spacer()
                Text("\(roomIndex + 1) / \(roomCount)").inkText(9 * unit, color: innInk.opacity(0.7))
                Spacer()
                pageButton("▶", enabled: roomIndex < roomCount - 1, unit: unit) { turn(1) }
                    .accessibilityIdentifier("bestiary.next")
            }
        }
    }

    private func pageButton(_ label: String, enabled: Bool, unit: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label).inkText(13 * unit, bold: true, color: innInk.opacity(enabled ? 0.9 : 0.25))
                .frame(width: 44 * unit, height: 26 * unit)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    @ViewBuilder private func rightPage(_ unit: CGFloat) -> some View {
        let entry = selected
        if seen.contains(entry.id), let spec = entry.spec {
            VStack(alignment: .leading, spacing: 5 * unit) {
                HStack(alignment: .firstTextBaseline, spacing: 6 * unit) {
                    Text(entry.name).inkText(17 * unit, bold: true)
                    if !entry.role.isEmpty { trait(entry.role, unit) }
                }
                Text(entry.note).inkText(9.5 * unit, color: innInk.opacity(0.8)).fixedSize(horizontal: false, vertical: true)
                PixelImage(name: "ui_rule", unit: unit)
                ZStack(alignment: .bottom) {
                    PixelImage(name: "ui_stump", unit: unit * 1.2)
                    CutSprite(id: entry.id, height: (50 + spec.height * 0.3) * unit)
                        .padding(.bottom, 30 * unit)
                }
                .frame(maxWidth: .infinity)
                HStack(spacing: 8 * unit) {
                    stat("체력", "\(Int(spec.hp))", unit)
                    stat("피해", "\(Int(spec.atk))", unit)
                    stat("간격", String(format: "%.1f초", spec.cooldown), unit)
                    stat("사거리", "\(Int(spec.range))", unit)
                    trait(spec.ranged ? "원거리" : "근접", unit)
                }
                if !entry.tip.isEmpty {
                    VStack(alignment: .leading, spacing: 1 * unit) {
                        Text("대처 · " + entry.tip).inkText(9 * unit, bold: true, color: innRedInk)
                        Rectangle().fill(innRedInk.opacity(0.6)).frame(height: 1.5 * unit)
                    }
                }
            }
        } else {
            VStack(spacing: 8 * unit) {
                Text("???").inkText(17 * unit, bold: true)
                CutSprite(id: entry.id, height: 100 * unit, silhouette: true)
                Text("밤의 전투에서 마주치면\n관찰 일지에 기록돼요.")
                    .inkText(9 * unit, color: innInk.opacity(0.7))
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func stat(_ head: String, _ value: String, _ unit: CGFloat) -> some View {
        VStack(spacing: 1 * unit) {
            Text(head).inkText(7.5 * unit, color: innInk.opacity(0.6))
            Text(value).inkText(11 * unit, bold: true)
        }
    }

    private func trait(_ text: String, _ unit: CGFloat) -> some View {
        Text(text)
            .inkText(8 * unit, bold: true)
            .padding(.horizontal, 5 * unit)
            .padding(.vertical, 2 * unit)
            .overlay(Rectangle().strokeBorder(innInk.opacity(0.55), lineWidth: 1))
    }
}

// MARK: - Words in the books

/// Old guests still use their farewell line in the previous run screen.
extension Guest {
    var guestbookLine: String {
        switch self {
        case .hunt: return "등불 덕에 과녁이 잘 보였어요. 다음 사냥철에 또 올게요."
        case .witch: return "주문 없이 끓인 차도 맛있다는 걸 배웠어요."
        case .tailor: return "커튼 끝단 터진 곳, 몰래 꿰매 두었어요."
        default: return "이 여관에서 보낸 밤을 잊지 않을게요."
        }
    }
}

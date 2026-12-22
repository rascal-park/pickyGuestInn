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

/// Section names at the top of a right page. The open one is underlined in red ink.
private struct PageTabs<T: Hashable>: View {
    let items: [(T, String)]
    @Binding var open: T
    let unit: CGFloat

    var body: some View {
        HStack(spacing: 4 * unit) {
            ForEach(items, id: \.0) { item in
                Button { open = item.0; InnHaptic.fire(.select); InnSound.play("page", volume: 0.6) } label: {
                    VStack(spacing: 1 * unit) {
                        Text(item.1).inkText(11 * unit, bold: true, color: innInk.opacity(open == item.0 ? 1 : 0.5))
                        Rectangle().fill(open == item.0 ? innRedInk : Color.clear).frame(height: 1.5 * unit)
                    }
                    .frame(maxWidth: .infinity, minHeight: 24 * unit).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(open == item.0 ? .isSelected : [])
            }
        }
    }
}

/// Red heading with ink text under it.
private struct InkNote: View {
    let head: String, text: String, unit: CGFloat
    var dim = false
    var body: some View {
        VStack(alignment: .leading, spacing: 1 * unit) {
            Text(head).inkText(8.5 * unit, bold: true, color: innRedInk)
            Text(text).inkText(9.5 * unit, color: innInk.opacity(dim ? 0.5 : 1)).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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
    private enum Tab { case intro, fight, story }
    @State private var tab = Tab.intro
    private let joins = MetaProgress.load().joins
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
                GuestViewer(entry: selected) { zoomed = false }
                    .transition(.opacity)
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
                        if known { selected = entry; InnHaptic.fire(.select); InnSound.play("page", volume: 0.6) }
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
            InnHaptic.fire(.select); InnSound.play("page", volume: 0.6)
            action()
        } label: {
            Text(label).inkText(13 * unit, bold: true, color: innInk.opacity(enabled ? 0.9 : 0.25))
                .frame(width: 34 * unit, height: 22 * unit)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    /// Right page: name, three sections, and the open section. Everything the picture does not say stands here.
    private func rightPage(_ unit: CGFloat) -> some View {
        let entry = selected
        return VStack(alignment: .leading, spacing: 4 * unit) {
            HStack(alignment: .firstTextBaseline, spacing: 6 * unit) {
                Text(entry.name).inkText(16 * unit, bold: true)
                Text(entry.role).inkText(8.5 * unit, color: innInk.opacity(0.65)).lineLimit(1).minimumScaleFactor(0.7)
            }
            PageTabs(items: [(Tab.intro, "소개"), (.fight, "전투"), (.story, "이야기")], open: $tab, unit: unit)
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 6 * unit) {
                    switch tab {
                    case .intro: introPage(entry, unit)
                    case .fight: fightPage(entry, unit)
                    case .story: storyPage(entry, unit)
                    }
                }
                .padding(.vertical, 4 * unit).frame(maxWidth: .infinity, alignment: .topLeading)
            }
            .id(entry.id + "\(tab)")          // a new page starts at its top
        }
    }

    private func introPage(_ entry: CodexEntry, _ unit: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 12 * unit) {
            Button { zoomed = true } label: { Polaroid(entry: entry, width: 88 * unit, unit: unit) }
                .buttonStyle(.plain)
                .rotationEffect(.degrees(-1.5))
                .padding(.top, 4 * unit).padding(.leading, 4 * unit)
                .accessibilityLabel(entry.name + " 그림 크게 보기")
                .accessibilityIdentifier("codex.photo")
            VStack(alignment: .leading, spacing: 6 * unit) {
                Text(entry.note).inkText(9.5 * unit).fixedSize(horizontal: false, vertical: true)
                InkNote(head: "여관에 온 이유", text: entry.wish, unit: unit)
                if entry.id != "innkeeper" { InkNote(head: "함께한 여정", text: "\(joins[entry.id] ?? 0)번", unit: unit) }
                Text("그림을 누르면 화면 가득 볼 수 있어요").inkText(7 * unit, color: innInk.opacity(0.45)).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
    }

    /// Numbers come from the tables the battle uses, so this page is right after every balance change.
    @ViewBuilder private func fightPage(_ entry: CodexEntry, _ unit: CGFloat) -> some View {
        let id = entry.id, notes = CodexNotes.guests[id]
        if let spec = entry.spec {
            HStack(spacing: 12 * unit) {
                stat("체력", "\(Int(spec.hp))", unit)
                stat("공격", String(format: "%g", Double(spec.atk)), unit)
                stat("간격", String(format: "%.1f초", spec.cooldown), unit)
                stat("거리", spec.ranged ? "원거리" : "근접", unit)
            }
        }
        InkNote(head: "시너지", text: SkillBook.partnerLine(id), unit: unit)
        if id == "innkeeper" {
            skillNote(id, front: true, title: "앞열 스킬", unit)
            skillNote(id, front: false, title: "뒷열 스킬", unit)
        } else {
            skillNote(id, front: true, title: "스킬", unit)
        }
        if let w = SkillBook.wishes[id], let b = SkillBook.bonds[id] {
            InkNote(head: "소망 · 스킬 +30%", text: (notes.map { $0.hope + "\n" } ?? "") + SkillBook.hopeText(id, since: 1), unit: unit)
            InkNote(head: "소원 · 스킬 +60%, 인연", text: (notes.map { $0.wish + "\n" } ?? "") + w.scene, unit: unit)
            InkNote(head: "인연 · " + b.name, text: b.text, unit: unit)
            if let t = SkillBook.theme(id, front: true) { InkNote(head: "배웅 선물 · " + t.giftName, text: t.giftText(), unit: unit) }
        }
        if let n = notes { InkNote(head: "어울리는 자리", text: n.seat, unit: unit) }
    }

    @ViewBuilder private func skillNote(_ id: String, front: Bool, title: String, _ unit: CGFloat) -> some View {
        if let s = SkillBook.skill(id, front: front) {
            InkNote(head: "\(title) · \(s.name) · 마나 \(Int(s.mana))", text: s.text + (CodexNotes.damageLine(id, front: front).map { "\n" + $0 } ?? ""), unit: unit)
        }
    }

    /// Three short stories, one more after 1, 3 and 6 journeys together, then the farewell letter.
    @ViewBuilder private func storyPage(_ entry: CodexEntry, _ unit: CGFloat) -> some View {
        let together = entry.id == "innkeeper" ? MetaProgress.load().journeys : (joins[entry.id] ?? 0)
        let open = ProcessInfo.processInfo.arguments.contains("-revealAll")
        ForEach(Array((CodexNotes.guests[entry.id]?.stories ?? []).enumerated()), id: \.offset) { i, story in
            let need = CodexNotes.storySteps[min(i, CodexNotes.storySteps.count - 1)]
            if open || together >= need { InkNote(head: "\(i + 1)번째 이야기", text: story, unit: unit) }
            else { InkNote(head: "\(i + 1)번째 이야기", text: "여정을 \(need)번 함께하면 읽을 수 있어요. (\(together)/\(need))", unit: unit, dim: true) }
        }
        farewellNote(entry, unit: unit)
    }

    @ViewBuilder private func farewellNote(_ entry: CodexEntry, unit: CGFloat) -> some View {
        if entry.farewell.isEmpty {
            Text("이 칸은 비워 두었습니다. 루미에는 배웅하는 쪽이니까요.")
                .inkText(8.5 * unit, color: innInk.opacity(0.5))
        } else if farewelled.contains(entry.id) {
            VStack(alignment: .leading, spacing: 2 * unit) {
                InkNote(head: "떠나며 남긴 글", text: "“" + entry.farewell + "”", unit: unit)
                HStack { Spacer(); InkStamp(text: "다녀갑니다", unit: unit * 0.85) }
            }
        } else {
            InkNote(head: "떠나며 남긴 글", text: "아직 빈칸이에요. 소원을 이룬 뒤 배웅하면 여기에 한마디를 남기고 가요.", unit: unit, dim: true)
        }
    }

    private func stat(_ head: String, _ value: String, _ unit: CGFloat) -> some View {
        VStack(spacing: 1 * unit) {
            Text(head).inkText(8 * unit, color: innInk.opacity(0.6))
            Text(value).inkText(12 * unit, bold: true)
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

/// The illustration alone, filling the whole phone. The app stays landscape, so the picture is turned 90 degrees: turn the phone upright to see it.
/// The figure is always whole from head to feet; what is wider than the screen can be dragged into view. Tap to close.
/// (No Android-side orientation change is needed when porting.)
private struct GuestViewer: View {
    let entry: CodexEntry
    let close: () -> Void
    /// false = the whole picture, true = no edges left empty (the sides are cut and can be dragged into view).
    @State private var filled = false
    @State private var pan: CGFloat = 0
    @GestureState private var drag: CGFloat = 0

    var body: some View {
        GeometryReader { proxy in
            // The upright page has width = screen height and height = screen width.
            let w = proxy.size.height, h = proxy.size.width
            let picture = InnArt.image("p_" + entry.id)
            let ratio = picture.map { $0.size.width / max(1, $0.size.height) } ?? 2 / 3
            let pw = filled ? max(w, h * ratio) : min(w, h * ratio), ph = pw / ratio
            let limit = max(0, (pw - w) / 2)
            ZStack {
                Color.black
                if let picture {
                    ZStack {
                        // Whatever the phone's shape, the rest of the screen is the same picture out of focus: no black bars.
                        Image(uiImage: picture).resizable().scaledToFill().frame(width: w, height: h).clipped()
                            .blur(radius: 26).scaleEffect(1.2).overlay(Color.black.opacity(0.38))
                        Image(uiImage: picture).resizable().interpolation(.high).frame(width: pw, height: ph)
                            .mask(LinearGradient(stops: softEdge(ph < h - 1), startPoint: .top, endPoint: .bottom))
                            .mask(LinearGradient(stops: softEdge(pw < w - 1), startPoint: .leading, endPoint: .trailing))
                            .offset(x: clamp(pan + drag, limit))
                    }
                    .frame(width: w, height: h).clipped()
                    .rotationEffect(.degrees(90))
                    .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
                    .accessibilityElement().accessibilityLabel(entry.name + " 전신 그림")
                }
                Color.clear.contentShape(Rectangle())
                    .onTapGesture(perform: close)
                    .gesture(DragGesture(minimumDistance: 8)
                        .updating($drag) { v, s, _ in s = v.translation.height }          // down on the screen = right on the turned page
                        .onEnded { v in pan = clamp(pan + v.translation.height, limit) })
                    .accessibilityElement().accessibilityAddTraits(.isButton)
                    .accessibilityLabel("닫기").accessibilityHint("누르면 닫힙니다")
                    .accessibilityIdentifier("codex.viewer.close")
                // Lower corner of the upright page: the middle can be under the camera.
                Button { withAnimation(.easeInOut(duration: 0.25)) { filled.toggle(); pan = 0 } } label: {
                    Text(filled ? "전체 보기" : "꽉 채우기").font(.system(size: 13, weight: .bold)).foregroundColor(.white.opacity(0.9))
                        .padding(.horizontal, 14).frame(minHeight: 34).background(Capsule().fill(Color.black.opacity(0.45)))
                        .frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain).accessibilityIdentifier("codex.viewer.fill")
                .padding(.trailing, 22).padding(.bottom, 20)
                .frame(width: w, height: h, alignment: .bottomTrailing)
                .rotationEffect(.degrees(90))
                .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
            }
        }
        .ignoresSafeArea()
    }

    private func softEdge(_ on: Bool) -> [Gradient.Stop] {
        let edge = Color.black.opacity(on ? 0 : 1)
        return [.init(color: edge, location: 0), .init(color: .black, location: 0.06), .init(color: .black, location: 0.94), .init(color: edge, location: 1)]
    }

    private func clamp(_ v: CGFloat, _ limit: CGFloat) -> CGFloat { min(limit, max(-limit, v)) }
}

// MARK: - Observation diary

/// The observation diary: one room per spread. Left page = the room and its monsters, right page = the chosen monster.
/// The arrows turn to the next room (11 rooms, order of `CodexBook.rooms`).
struct BestiaryScreen: View {
    let back: () -> Void
    @State private var roomIndex = 0
    @State private var selected = CodexBook.rooms[0].foes[0]
    private let seen = CodexRecord.seen
    private let beaten = CodexRecord.beaten
    private enum Tab { case look, moves, tips }
    @State private var tab = Tab.look
    @State private var playing: String?
    @AppStorage(InnSound.musicKey) private var musicOn = true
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
        InnHaptic.fire(.select); InnSound.play("page", volume: 0.6)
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
                        InnHaptic.fire(.select); InnSound.play("page", volume: 0.6)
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
            songs(unit).padding(.top, 5 * unit)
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

    /// The songs of the room and its boss. A song keeps playing while the pages turn; tapping it again brings the title song back.
    private func songs(_ unit: CGFloat) -> some View {
        let open = room.foes.last.map { beaten.contains($0.id) } ?? false
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(CodexSong.list(room)) { song in
                let on = playing == song.file
                Button {
                    playing = on ? nil : song.file
                    InnSound.listen(playing)
                    InnHaptic.fire(.select)
                } label: {
                    HStack(spacing: 5 * unit) {
                        Text(on ? "■" : "♪").inkText(10 * unit, bold: true).frame(width: 12 * unit)
                        Text(open ? song.name : "???").inkText(10 * unit, bold: true)
                        Spacer(minLength: 4 * unit)
                        Text(on ? "재생 중" : open || song.place == room.name ? song.place : "보스").inkText(8 * unit, color: innInk.opacity(0.65))
                    }
                    .lineLimit(1)
                    .padding(.horizontal, 5 * unit).frame(height: 25 * unit)
                    .background(innInk.opacity(on ? 0.12 : 0))
                    .contentShape(Rectangle())
                    .opacity(open && musicOn ? 1 : 0.45)
                }
                .buttonStyle(.plain)
                .disabled(!open || !musicOn)
                .accessibilityLabel(open ? song.name + (on ? " 멈추기" : " 듣기") : "잠긴 곡")
                .accessibilityIdentifier("bestiary.song." + song.file)
            }
            if !open || !musicOn {
                Text(open ? "설정에서 음악을 켜면 들을 수 있어요." : "이 방의 보스를 이기면 들을 수 있어요.")
                    .inkText(8 * unit, color: innInk.opacity(0.6)).padding(.leading, 5 * unit)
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
            VStack(alignment: .leading, spacing: 4 * unit) {
                HStack(alignment: .firstTextBaseline, spacing: 6 * unit) {
                    Text(entry.name).inkText(16 * unit, bold: true)
                    if !entry.role.isEmpty { trait(entry.role, unit) }
                }
                PageTabs(items: [(Tab.look, "모습"), (.moves, "기술"), (.tips, "공략")], open: $tab, unit: unit)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 6 * unit) {
                        switch tab {
                        case .look: lookPage(entry, spec, unit)
                        case .moves: movesPage(entry, spec, unit)
                        case .tips: tipsPage(entry, unit)
                        }
                    }
                    .padding(.vertical, 4 * unit).frame(maxWidth: .infinity, alignment: .topLeading)
                }
                .id(entry.id + "\(tab)")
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

    @ViewBuilder private func lookPage(_ entry: CodexEntry, _ spec: BattleScene.Spec, _ unit: CGFloat) -> some View {
        Text(entry.note).inkText(9.5 * unit, color: innInk.opacity(0.85)).fixedSize(horizontal: false, vertical: true)
        ZStack(alignment: .bottom) {
            PixelImage(name: "ui_stump", unit: unit)
            CutSprite(id: entry.id, height: (46 + spec.height * 0.26) * unit).padding(.bottom, 25 * unit)
        }
        .frame(maxWidth: .infinity)
        HStack(spacing: 8 * unit) {
            stat("체력", "\(Int(spec.hp))", unit)
            stat("피해", "\(Int(spec.atk))", unit)
            stat("간격", String(format: "%.1f초", spec.cooldown), unit)
            trait(spec.ranged ? "원거리" : "근접", unit)
        }
    }

    @ViewBuilder private func movesPage(_ entry: CodexEntry, _ spec: BattleScene.Spec, _ unit: CGFloat) -> some View {
        InkNote(head: "기본 공격", text: (spec.ranged ? "떨어진 곳에서 쏨" : "다가와 때림") + String(format: " · %.1f초마다 %d 피해", spec.cooldown, Int(spec.atk)), unit: unit)
        if spec.isBoss {
            ForEach(CodexNotes.moves(entry.id)) { m in
                InkNote(head: (m.late ? "분노 · " : "") + m.name, text: m.text, unit: unit)
            }
            InkNote(head: entry.id == "dawn_guardian" ? "체력 66% · 33%에서 단계가 바뀜" : "체력 절반에서 분노", text: BossMove.phaseNote(entry.id) + (entry.id == "dawn_guardian" ? ". 마지막 단계에는 모든 적이 빨라진다" : ""), unit: unit)
        } else {
            InkNote(head: "붉은 문에서", text: "방벽, 돌진, 소환, 격노 가운데 하나를 쓰는 정예로 나오기도 합니다. 돌진과 소환은 예고가 보일 때 끊을 수 있습니다.", unit: unit)
        }
        Text("밤이 깊어질수록 체력과 피해가 커집니다.").inkText(8 * unit, color: innInk.opacity(0.5)).fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder private func tipsPage(_ entry: CodexEntry, _ unit: CGFloat) -> some View {
        if beaten.contains(entry.id) {
            InkNote(head: "이렇게 상대했다", text: CodexNotes.tip(entry), unit: unit)
        } else {
            InkNote(head: "이렇게 상대했다", text: "이 몬스터가 나온 밤을 이기면 적어 둘 수 있어요.", unit: unit, dim: true)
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

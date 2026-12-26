import SwiftUI

// MARK: - Book

/// The open ledger on the desk (`codex_book` = assets/ui/common/codex_book_wide.png, 1955 x 1202).
/// Content is laid out in book units: the art's width is 672 units, so one unit = 2.909 art pixels.
private struct BookSpread<Left: View, Right: View>: View {
    let back: () -> Void
    @ViewBuilder let left: (CGFloat) -> Left
    @ViewBuilder let right: (CGFloat) -> Right

    static var size: CGSize { CGSize(width: 672, height: 413) }
    /// Writable areas of the two pages in book units (paper measured at x 146-928 / 1028-1817, y 59-1043 art pixels, minus a margin).
    static var leftPage: CGRect { CGRect(x: 64, y: 32, width: 245, height: 315) }
    static var rightPage: CGRect { CGRect(x: 364, y: 32, width: 249, height: 315) }

    var body: some View {
        GeometryReader { proxy in
            let w = Self.size.width, h = Self.size.height
            let unit = min(proxy.size.width / w, proxy.size.height / h)
            ZStack(alignment: .topLeading) {
                if let book = PixelArt.cgImage("codex_book") {
                    // Drawn smaller than the art on every phone: smooth down-sampling keeps the dots even.
                    Image(decorative: book, scale: 1).interpolation(.high).resizable()
                        .frame(width: w * unit, height: h * unit)
                }
                page(Self.leftPage, unit: unit) { left(unit) }
                page(Self.rightPage, unit: unit) { right(unit) }
            }
            .frame(width: w * unit, height: h * unit)
            .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
            .overlay(alignment: .topTrailing) {
                // Outside the book, in the free strip at the side, so it never covers writing.
                Button(action: back) { PixelImage(name: "ui_close", unit: 1.15 * unit) }
                    .buttonStyle(.plain)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
                    .accessibilityLabel("닫기")
                    .accessibilityIdentifier("codex.close")
            }
        }
        .ignoresSafeArea(edges: .vertical)      // landscape: only the home bar strip, the book may sit over it
        .background(innWood.ignoresSafeArea())
    }

    private func page<Content: View>(_ rect: CGRect, unit: CGFloat, @ViewBuilder content: () -> Content) -> some View {
        content()
            .frame(width: rect.width * unit, height: rect.height * unit, alignment: .topLeading)
            .offset(x: rect.minX * unit, y: rect.minY * unit)
    }
}

/// The shaded box a story or a note is written in, red ink bar on the left (book_spread_mockup.html `.story-box`).
private struct StoryBox<Content: View>: View {
    let unit: CGFloat
    @ViewBuilder let content: () -> Content
    var body: some View {
        content()
            .padding(.vertical, 6 * unit).padding(.leading, 9 * unit).padding(.trailing, 7 * unit)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .background(innInk.opacity(0.07))
            .overlay(alignment: .leading) { Rectangle().fill(innRedInk.opacity(0.8)).frame(width: 2.5 * unit) }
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
    let height: CGFloat
    var width: CGFloat?
    /// One standing picture (the guestbook grid): no idle loop.
    var still = false
    var silhouette = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: still || silhouette ? 3600 : 0.45)) { clock in
            let n = MonsterArt.table[id]?.counts["idle"] ?? 2, index = still || silhouette ? 0 : Int(clock.date.timeIntervalSinceReferenceDate / 0.45) % 2 * n / 2
            if let image = InnArt.guest(id, index) {
                if let e = MonsterArt.table[id] {       // `height` is the creature itself; its cut has room around it for the attacks
                    let wide = 2 * (BodyWidth.front[id] ?? 0.4) * e.size.width / e.dots
                    let k = min(height / e.body, (width ?? height * 1.6) / wide), box = CGSize(width: e.size.width / e.dots * k, height: e.size.height / e.dots * k)
                    picture(image).interpolation(k * 3 / e.dots < 1.9 ? .high : .none)
                        .foregroundStyle(innInk.opacity(0.4))
                        .frame(width: box.width, height: box.height).offset(y: box.height * (1 - e.feet))
                        .frame(width: wide * k, height: e.body * k, alignment: .bottom)
                } else {
                    picture(image).interpolation(GuestArt.table[id] == nil ? .high : .none).scaledToFit()
                        .foregroundStyle(innInk.opacity(0.4))
                        .frame(height: height)
                }
            } else {
                Color.clear.frame(height: height)
            }
        }
    }

    private func picture(_ image: UIImage) -> Image {
        Image(uiImage: image).renderingMode(silhouette ? .template : .original).resizable()
    }
}

// MARK: - Guestbook

/// The guestbook (docs/design/book_spread_mockup.html, tab 1).
/// Left page: the guests as a 3 x 3 grid of still pictures (9 a page), dots = stories opened. Right page: picture, who they are,
/// and three clear steps (첫 클리어 · 2번째 클리어 · 3번째 클리어): each clear with the guest opens one story; the farewell letter sits under the 3rd.
/// Skill numbers are not here: the recruit and battle screens show them where they are used.
struct GuestbookScreen: View {
    let back: () -> Void
    @State private var selected = CodexBook.guests[1]
    @State private var zoomed = false
    @State private var pageIndex = 0
    @State private var step = 0
    private let meta = MetaProgress.load()
    private static let columns = 3, perPage = 9
    private var pageCount: Int { (CodexBook.guests.count + Self.perPage - 1) / Self.perPage }
    private let farewelled = CodexRecord.farewelled
    private let met = CodexRecord.met
    private let revealAll = ProcessInfo.processInfo.arguments.contains("-revealAll")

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
        .onAppear {
            step = lastOpen(selected)
            if TestMode.shotPanel == "photo" { zoomed = true } else if TestMode.shotPanel == "story" { step = 2 }      // screen captures only
        }
    }

    // MARK: Left page

    private func leftPage(_ unit: CGFloat) -> some View {
        let gap = 5 * unit, cell = (BookSpread<EmptyView, EmptyView>.leftPage.width * unit - gap * CGFloat(Self.columns - 1)) / CGFloat(Self.columns)
        return VStack(alignment: .leading, spacing: 3 * unit) {
            HStack(alignment: .firstTextBaseline) {
                Text("방명록").inkText(19 * unit, bold: true)
                Spacer()
                Text("만난 손님 \(met.count) / \(CodexBook.guests.count)").inkText(10 * unit, bold: true, color: innInk.opacity(0.7))
            }
            PixelImage(name: "ui_rule", unit: unit * 1.08).padding(.bottom, 4 * unit)
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(cell), spacing: gap), count: Self.columns), spacing: gap) {
                ForEach(pageGuests) { entry in guestCell(entry, width: cell, unit: unit) }
            }
            Spacer(minLength: 0)
            HStack {
                pageButton("◀", enabled: pageIndex > 0, unit: unit) { pageIndex -= 1 }
                    .accessibilityIdentifier("codex.prev")
                Spacer()
                Text("\(pageIndex + 1) / \(pageCount)").inkText(10 * unit, color: innInk.opacity(0.7))
                Spacer()
                pageButton("▶", enabled: pageIndex < pageCount - 1, unit: unit) { pageIndex += 1 }
                    .accessibilityIdentifier("codex.next")
            }
        }
    }

    private func guestCell(_ entry: CodexEntry, width: CGFloat, unit: CGFloat) -> some View {
        let known = met.contains(entry.id), chosen = selected.id == entry.id, open = opened(entry)
        let box = min(width * 0.92, 57 * unit)
        return Button {
            guard known else { return }
            selected = entry; step = lastOpen(entry)
            InnHaptic.fire(.select); InnSound.play("page", volume: 0.6)
        } label: {
            VStack(spacing: 2 * unit) {
                Slot(found: known, chosen: chosen, size: box) {
                    CutSprite(id: entry.id, height: box * 0.84, still: true, silhouette: !known)
                }
                Text(known ? entry.name : "???").inkText(11 * unit, bold: true)
                    .lineLimit(1).minimumScaleFactor(0.7)
                HStack(spacing: 2 * unit) {
                    ForEach(0..<3, id: \.self) { i in
                        Circle().fill(i < open ? innRedInk : Color.clear)
                            .overlay(Circle().strokeBorder(innRedInk.opacity(known ? 0.7 : 0.25), lineWidth: max(1, 0.8 * unit)))
                            .frame(width: 5 * unit, height: 5 * unit)
                    }
                }
            }
            .frame(width: width)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!known)
        .accessibilityLabel(known ? "\(entry.name), 이야기 \(open)개 읽음" : "아직 만나지 못한 손님")
        .accessibilityIdentifier("codex." + entry.id)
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
            Text(label).inkText(14 * unit, bold: true, color: innInk.opacity(enabled ? 0.9 : 0.25))
                .frame(width: 44 * unit, height: 26 * unit).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    // MARK: Steps and stories

    /// Clears together (the innkeeper is on every journey).
    private func together(_ entry: CodexEntry) -> Int { meta.clearCount(entry.id) }
    private func need(_ i: Int) -> Int { CodexNotes.storySteps[min(i, CodexNotes.storySteps.count - 1)] }
    /// Stories that can be read (0...3).
    private func opened(_ entry: CodexEntry) -> Int {
        guard met.contains(entry.id) else { return 0 }
        let n = CodexNotes.guests[entry.id]?.stories.count ?? 0
        return revealAll ? n : (0..<n).filter { together(entry) >= need($0) }.count
    }
    /// The page opens on the newest story read (or the first step when none).
    private func lastOpen(_ entry: CodexEntry) -> Int { max(0, opened(entry) - 1) }

    private static let stepNames = ["첫 클리어", "2번째 클리어", "3번째 클리어"]

    // MARK: Right page

    private func rightPage(_ unit: CGFloat) -> some View {
        let entry = selected
        return VStack(alignment: .leading, spacing: 6 * unit) {
            HStack(alignment: .top, spacing: 10 * unit) {
                Button { zoomed = true } label: { Polaroid(entry: entry, width: 70 * unit, unit: unit) }
                    .buttonStyle(.plain)
                    .rotationEffect(.degrees(-1.5))
                    .padding(.top, 3 * unit).padding(.leading, 3 * unit)
                    .accessibilityLabel(entry.name + " 그림 크게 보기")
                    .accessibilityIdentifier("codex.photo")
                VStack(alignment: .leading, spacing: 3 * unit) {
                    Text(entry.name).inkText(17 * unit, bold: true).lineLimit(1).minimumScaleFactor(0.7)
                    Text(entry.role).inkText(9.5 * unit, bold: true, color: innInk.opacity(0.65)).lineLimit(1).minimumScaleFactor(0.75)
                    let mates = SkillBook.partnerLine(entry.id)
                    if entry.id != "innkeeper" && !mates.isEmpty {
                        Text("시너지 · " + mates).inkText(9 * unit, color: innRedInk).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    Text(entry.note).inkText(10 * unit, color: innInk.opacity(0.9))
                        .lineSpacing(1.5 * unit).fixedSize(horizontal: false, vertical: true)
                    Text(entry.id == "innkeeper" ? "새벽까지 버틴 밤 \(together(entry))번" : "함께 클리어 \(together(entry))번")
                        .inkText(8.5 * unit, color: innInk.opacity(0.55))
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
            }
            .frame(height: 132 * unit, alignment: .top)
            .clipped()
            stepTabs(entry, unit)
            ScrollView(showsIndicators: false) {
                StoryBox(unit: unit) { stepPage(entry, step, unit) }
            }
            .id(entry.id + "\(step)")          // a new page starts at its top
        }
    }

    private func stepTabs(_ entry: CodexEntry, _ unit: CGFloat) -> some View {
        let names = Self.stepNames, open = opened(entry)
        return HStack(spacing: 4 * unit) {
            ForEach(0..<3, id: \.self) { i in
                let on = step == i
                Button { step = i; InnHaptic.fire(.select); InnSound.play("page", volume: 0.6) } label: {
                    Text("\(i + 1). " + names[i])
                        .inkText(10 * unit, bold: true, color: on ? innRedInk : innInk.opacity(i < open ? 0.75 : 0.4))
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, minHeight: 24 * unit)
                        .background(on ? Color.white.opacity(0.45) : innInk.opacity(0.05))
                        .overlay(Rectangle().strokeBorder(on ? innRedInk.opacity(0.8) : innInk.opacity(0.25), lineWidth: max(1, unit)))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
                .accessibilityIdentifier("codex.step\(i + 1)")
            }
        }
    }

    @ViewBuilder private func stepPage(_ entry: CodexEntry, _ i: Int, _ unit: CGFloat) -> some View {
        let stories = CodexNotes.guests[entry.id]?.stories ?? []
        VStack(alignment: .leading, spacing: 5 * unit) {
            if i < stories.count {
                if i < opened(entry) {
                    Text(stories[i]).inkText(10.5 * unit).lineSpacing(2 * unit).fixedSize(horizontal: false, vertical: true)
                } else {
                    Text((entry.id == "innkeeper" ? "새벽까지 \(need(i))번 클리어하면" : "이 손님과 함께 \(need(i))번 클리어하면") + " 읽을 수 있어요. (\(together(entry))/\(need(i)))")
                        .inkText(10 * unit, color: innInk.opacity(0.5)).fixedSize(horizontal: false, vertical: true)
                }
            }
            if i == 2 { farewellNote(entry, unit: unit).padding(.top, 3 * unit) }
        }
    }

    @ViewBuilder private func farewellNote(_ entry: CodexEntry, unit: CGFloat) -> some View {
        if entry.farewell.isEmpty {
            Text("떠나며 남긴 글은 비워 두었습니다. 루미에는 배웅하는 쪽이니까요.")
                .inkText(9 * unit, color: innInk.opacity(0.5)).fixedSize(horizontal: false, vertical: true)
        } else if farewelled.contains(entry.id) || revealAll {
            VStack(alignment: .leading, spacing: 2 * unit) {
                HStack { Text("떠나며 남긴 글").inkText(9.5 * unit, bold: true, color: innRedInk); Spacer(); InkStamp(text: "다녀갑니다", unit: unit * 0.6).offset(y: -5 * unit) }
                Text("“" + entry.farewell + "”").inkText(10.5 * unit).lineSpacing(2 * unit).fixedSize(horizontal: false, vertical: true)
            }
        } else {
            VStack(alignment: .leading, spacing: 2 * unit) {
                Text("떠나며 남긴 글").inkText(9.5 * unit, bold: true, color: innRedInk.opacity(0.5))
                Text("소원을 이룬 뒤 배웅하면 여기에 한마디를 남기고 가요.")
                    .inkText(10 * unit, color: innInk.opacity(0.5)).fixedSize(horizontal: false, vertical: true)
            }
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
        .compositingGroup()      // one shadow for the whole photo, none behind the name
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
/// The figure is always whole from head to feet. Tap anywhere to close.
/// (No Android-side orientation change is needed when porting.)
private struct GuestViewer: View {
    let entry: CodexEntry
    let close: () -> Void

    var body: some View {
        GeometryReader { proxy in
            // The upright page has width = screen height and height = screen width.
            let w = proxy.size.height, h = proxy.size.width
            let picture = InnArt.image("p_" + entry.id)
            let ratio = picture.map { $0.size.width / max(1, $0.size.height) } ?? 2 / 3
            let pw = min(w, h * ratio), ph = pw / ratio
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
                    }
                    .frame(width: w, height: h).clipped()
                    .rotationEffect(.degrees(90))
                    .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
                    .accessibilityElement().accessibilityLabel(entry.name + " 전신 그림")
                }
                Color.clear.contentShape(Rectangle())
                    .onTapGesture(perform: close)
                    .accessibilityElement().accessibilityAddTraits(.isButton)
                    .accessibilityLabel("닫기").accessibilityHint("누르면 닫힙니다")
                    .accessibilityIdentifier("codex.viewer.close")
            }
        }
        .ignoresSafeArea()
    }

    private func softEdge(_ on: Bool) -> [Gradient.Stop] {
        let edge = Color.black.opacity(on ? 0 : 1)
        return [.init(color: edge, location: 0), .init(color: .black, location: 0.06), .init(color: .black, location: 0.94), .init(color: edge, location: 1)]
    }
}

// MARK: - Observation diary

/// The observation diary, kept room by room (docs/design/book_spread_mockup.html, tab 2).
/// Left page: every room with how many of its monsters were seen. Right page: the room, its monsters, the chosen one
/// and the innkeeper's note on it, then the room's songs. No numbers or tactics: the fight is automatic.
struct BestiaryScreen: View {
    let back: () -> Void
    @State private var roomIndex: Int
    @State private var selected: CodexEntry
    private let seen = CodexRecord.seen
    @State private var playing: String?
    @State private var pageIndex: Int
    @AppStorage(InnSound.musicKey) private var musicOn = true
    private static let perPage = 5
    private var pageCount: Int { (CodexBook.rooms.count + Self.perPage - 1) / Self.perPage }
    private var room: CodexRoom { CodexBook.rooms[roomIndex] }

    init(back: @escaping () -> Void) {
        self.back = back
        let seen = CodexRecord.seen
        let first = CodexBook.rooms.firstIndex { $0.foes.contains { seen.contains($0.id) } } ?? 0
        _roomIndex = State(initialValue: first)
        _pageIndex = State(initialValue: first / Self.perPage)
        let foes = CodexBook.rooms[first].foes
        _selected = State(initialValue: foes.first { seen.contains($0.id) } ?? foes[0])
    }

    var body: some View {
        BookSpread(back: back) { unit in
            leftPage(unit)
        } right: { unit in
            rightPage(unit)
        }
    }

    private func found(_ r: CodexRoom) -> Int { r.foes.filter { seen.contains($0.id) }.count }

    private func open(_ index: Int) {
        roomIndex = index
        selected = room.foes.first { seen.contains($0.id) } ?? room.foes[0]
        InnHaptic.fire(.select); InnSound.play("page", volume: 0.6)
    }

    // MARK: Left page

    private func leftPage(_ unit: CGFloat) -> some View {
        let start = pageIndex * Self.perPage
        let end = min(start + Self.perPage, CodexBook.rooms.count)
        return VStack(alignment: .leading, spacing: 3 * unit) {
            HStack(alignment: .firstTextBaseline) {
                Text("관찰 일지").inkText(19 * unit, bold: true)
                Spacer()
                Text("발견 \(seen.intersection(CodexBook.foes.map(\.id)).count) / \(CodexBook.foes.count)").inkText(10 * unit, bold: true, color: innInk.opacity(0.7))
            }
            PixelImage(name: "ui_rule", unit: unit * 1.08).padding(.bottom, 4 * unit)
            VStack(spacing: 6 * unit) {
                ForEach(start..<end, id: \.self) { i in roomRow(i, CodexBook.rooms[i], unit) }
            }
            Spacer(minLength: 0)
            HStack {
                roomPageButton("◀", enabled: pageIndex > 0, unit: unit) { pageIndex -= 1 }
                    .accessibilityIdentifier("bestiary.prev")
                Spacer()
                Text("\(pageIndex + 1) / \(pageCount)").inkText(10 * unit, color: innInk.opacity(0.7))
                Spacer()
                roomPageButton("▶", enabled: pageIndex < pageCount - 1, unit: unit) { pageIndex += 1 }
                    .accessibilityIdentifier("bestiary.next")
            }
        }
    }

    private func roomPageButton(_ label: String, enabled: Bool, unit: CGFloat, action: @escaping () -> Void) -> some View {
        Button {
            InnHaptic.fire(.select); InnSound.play("page", volume: 0.6)
            action()
        } label: {
            Text(label).inkText(14 * unit, bold: true, color: innInk.opacity(enabled ? 0.9 : 0.25))
                .frame(width: 44 * unit, height: 26 * unit).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private func roomRow(_ i: Int, _ r: CodexRoom, _ unit: CGFloat) -> some View {
        let n = found(r), visited = n > 0, chosen = i == roomIndex
        let bossBeaten = r.foes.last.map { CodexRecord.beaten.contains($0.id) } ?? false
        return Button { if visited { open(i) } } label: {
            HStack(spacing: 6 * unit) {
                Text(visited ? r.name : "???").inkText(12.5 * unit, bold: true, color: innInk.opacity(visited ? 1 : 0.45))
                    .lineLimit(1).minimumScaleFactor(0.75)
                Spacer(minLength: 4 * unit)
                if bossBeaten {
                    Text("보스 기록").inkText(9 * unit, bold: true, color: .white)
                        .padding(.horizontal, 5 * unit).padding(.vertical, 2 * unit).background(innRedInk)
                }
                Text(visited ? "\(n) / \(r.foes.count)" : "미방문").inkText(10 * unit, bold: true, color: innInk.opacity(visited ? 0.75 : 0.4))
            }
            .padding(.horizontal, 9 * unit)
            .frame(height: 34 * unit)
            .background(chosen ? Color.white.opacity(0.45) : innInk.opacity(visited ? 0.06 : 0.03))
            .overlay(Rectangle().strokeBorder(chosen ? innRedInk.opacity(0.8) : innInk.opacity(0.2), lineWidth: max(1, unit)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!visited)
        .accessibilityLabel(visited ? "\(r.name), \(n)마리 발견" : "아직 가 보지 못한 방")
        .accessibilityAddTraits(chosen ? .isSelected : [])
        .accessibilityIdentifier("bestiary.room." + r.id)
    }

    // MARK: Right page

    private func rightPage(_ unit: CGFloat) -> some View {
        let size = 40 * unit
        return VStack(alignment: .leading, spacing: 5 * unit) {
            HStack(alignment: .firstTextBaseline) {
                Text(room.name).inkText(15 * unit, bold: true).lineLimit(1).minimumScaleFactor(0.7)
                Spacer()
                Text("\(found(room)) / \(room.foes.count) 기록").inkText(9.5 * unit, bold: true, color: innInk.opacity(0.7))
            }
            Text(room.intro).inkText(9 * unit, color: innInk.opacity(0.7)).lineSpacing(1 * unit).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 5 * unit) {
                ForEach(room.foes) { entry in
                    let known = seen.contains(entry.id)
                    Button {
                        selected = entry
                        InnHaptic.fire(.select); InnSound.play("page", volume: 0.6)
                    } label: {
                        Slot(found: known, chosen: selected.id == entry.id, size: size) {
                            CutSprite(id: entry.id, height: size * (entry.role == "보스" ? 0.78 : 0.6), width: size * 0.84, silhouette: !known)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(known ? entry.name : "아직 보지 못한 몬스터")
                    .accessibilityIdentifier("bestiary." + entry.id)
                }
            }
            ScrollView(showsIndicators: false) { foePage(selected, unit) }
                .id(selected.id)
            songs(unit)
        }
    }

    @ViewBuilder private func foePage(_ entry: CodexEntry, _ unit: CGFloat) -> some View {
        let known = seen.contains(entry.id)
        VStack(alignment: .leading, spacing: 4 * unit) {
            HStack(alignment: .firstTextBaseline, spacing: 6 * unit) {
                Text(known ? entry.name : "???").inkText(13.5 * unit, bold: true)
                if known { tag(entry.role == "보스" ? "보스" : "몬스터", boss: entry.role == "보스", unit) }
            }
            StoryBox(unit: unit) {
                Text(known ? entry.note : "밤의 전투에서 마주치면 여관주인이 이 칸에 적어 둬요.")
                    .inkText(10.5 * unit, color: innInk.opacity(known ? 1 : 0.5))
                    .lineSpacing(2 * unit).fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    private func tag(_ text: String, boss: Bool, _ unit: CGFloat) -> some View {
        Text(text)
            .inkText(8.5 * unit, bold: true, color: boss ? .white : innInk)
            .padding(.horizontal, 5 * unit).padding(.vertical, 1.5 * unit)
            .background(boss ? innRedInk : Color.clear)
            .overlay(Rectangle().strokeBorder(innInk.opacity(boss ? 0 : 0.55), lineWidth: 1))
    }

    /// The songs of the room and its boss. A song keeps playing while the pages turn; tapping it again brings the title song back.
    private func songs(_ unit: CGFloat) -> some View {
        let open = room.foes.last.map { CodexRecord.beaten.contains($0.id) } ?? false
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
                        Text(on ? "재생 중" : open || song.place == room.name ? song.place : "보스").inkText(8.5 * unit, color: innInk.opacity(0.65))
                    }
                    .lineLimit(1)
                    .padding(.horizontal, 5 * unit).frame(height: 22 * unit)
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
                Text(open ? "설정에서 음악을 켜면 들을 수 있어요." : "이 방의 보스를 이기면 곡을 들을 수 있어요.")
                    .inkText(8.5 * unit, color: innInk.opacity(0.6)).padding(.leading, 5 * unit)
            }
        }
        .overlay(alignment: .top) { Rectangle().fill(innInk.opacity(0.2)).frame(height: max(1, 0.6 * unit)) }
    }
}

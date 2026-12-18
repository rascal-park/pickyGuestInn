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

// MARK: - Guestbook

struct GuestbookScreen: View {
    let back: () -> Void
    @State private var selected = Guest.giant
    @State private var zoomed = false
    private let met = InnRecord.met
    private let farewelled = InnRecord.farewelled

    var body: some View {
        ZStack {
            BookSpread(back: back) { unit in
                leftPage(unit)
            } right: { unit in
                rightPage(unit)
            }
            if zoomed {
                GuestViewer(guest: selected, farewelled: farewelled.contains(selected)) { zoomed = false }
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }
        }
        .animation(.easeOut(duration: 0.2), value: zoomed)
    }

    private func leftPage(_ unit: CGFloat) -> some View {
        let size = 48 * unit
        return VStack(alignment: .leading, spacing: 4 * unit) {
            Text("방명록").inkText(19 * unit, bold: true)
            Text("만난 손님 \(met.count) / \(Guest.allCases.count) · 배웅 \(farewelled.count)").inkText(9 * unit, color: innInk.opacity(0.7))
            PixelImage(name: "ui_rule", unit: unit * 0.95).padding(.bottom, 4 * unit)
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(size), spacing: 6 * unit), count: 4), spacing: 5 * unit) {
                ForEach(Guest.allCases) { guest in
                    Button {
                        selected = guest
                    } label: {
                        Slot(found: met.contains(guest), chosen: selected == guest, size: size) {
                            TimelineView(.periodic(from: .now, by: 0.3)) { clock in
                                let pose = selected == guest ? Int(clock.date.timeIntervalSinceReferenceDate / 0.3) % 4 : 0
                                GuestSprite(guest: guest, pose: pose, height: size * 0.78, silhouette: !met.contains(guest))
                            }
                        }
                        .overlay(alignment: .topTrailing) {
                            if farewelled.contains(guest) {
                                Circle().fill(innRedInk.opacity(0.85)).frame(width: 6 * unit, height: 6 * unit).padding(4 * unit)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(met.contains(guest) ? guest.name : "아직 만나지 못한 손님")
                    .accessibilityIdentifier("codex." + guest.rawValue)
                }
            }
        }
    }

    /// The photo is the prize: a big taped polaroid of the whole illustration, with a few notes beside it.
    private func rightPage(_ unit: CGFloat) -> some View {
        let guest = selected
        let known = met.contains(guest)
        let spec = guest.spec
        return VStack(alignment: .leading, spacing: 6 * unit) {
            HStack(alignment: .top, spacing: 10 * unit) {
                Button {
                    if known { zoomed = true }
                } label: {
                    Polaroid(guest: guest, known: known, width: 118 * unit, unit: unit)
                }
                .buttonStyle(.plain)
                .disabled(!known)
                .rotationEffect(.degrees(-1.5))
                .padding(.top, 4 * unit)
                .accessibilityLabel(known ? guest.name + " 사진 크게 보기" : "아직 만나지 못한 손님")
                .accessibilityIdentifier("codex.photo")
                VStack(alignment: .leading, spacing: 5 * unit) {
                    if known {
                        Text(guest.role).inkText(8.5 * unit, color: innInk.opacity(0.65))
                        HStack(spacing: 3 * unit) {
                            PixelImage(name: "icon_heart", unit: 1.4 * unit)
                            Text("\(spec.hp)").inkText(10 * unit, bold: true)
                        }
                        note("소원", spec.wish.text, unit)
                        if !spec.disturbedBy.isEmpty {
                            note("싫어함", spec.disturbedBy.map(\.name).joined(separator: ", "), unit, color: innRedInk)
                        }
                        VStack(alignment: .leading, spacing: 2 * unit) {
                            Text("선물").inkText(7.5 * unit, bold: true, color: innInk.opacity(0.6))
                            HStack(spacing: 3 * unit) {
                                RelicMark(relic: spec.relic, size: 14 * unit)
                                Text(spec.relic.name).inkText(8.5 * unit, bold: true)
                            }
                        }
                        Spacer(minLength: 0)
                        Text("사진을 누르면\n크게 볼 수 있어요").inkText(7 * unit, color: innInk.opacity(0.45))
                    } else {
                        Text("???").inkText(15 * unit, bold: true)
                        Text("여정에서 이 손님을 맞이하면 사진이 붙어요.")
                            .inkText(8.5 * unit, color: innInk.opacity(0.7))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
            .frame(height: 208 * unit)
            farewellNote(guest, known: known, unit: unit)
        }
    }

    @ViewBuilder private func farewellNote(_ guest: Guest, known: Bool, unit: CGFloat) -> some View {
        if farewelled.contains(guest) {
            ZStack(alignment: .bottomTrailing) {
                Text("“" + guest.guestbookLine + "”")
                    .inkText(9 * unit)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.trailing, 44 * unit)
                    .frame(maxWidth: .infinity, alignment: .leading)
                InkStamp(text: "다녀갑니다", unit: unit * 0.85)
                    .offset(x: 2 * unit, y: 6 * unit)
            }
        } else if known {
            Text("소원을 이루고 배웅하면 이 자리에 한마디를 남겨요.")
                .inkText(8.5 * unit, color: innInk.opacity(0.5))
        }
    }

    private func note(_ head: String, _ body: String, _ unit: CGFloat, color: Color = innInk) -> some View {
        VStack(alignment: .leading, spacing: 1 * unit) {
            Text(head).inkText(7.5 * unit, bold: true, color: innInk.opacity(0.6))
            Text(body).inkText(8.5 * unit, color: color).fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// A taped instant photo of a guest's illustration, the name written under it.
private struct Polaroid: View {
    let guest: Guest
    let known: Bool
    /// Width of the picture itself; the picture is 2:3 like the art.
    let width: CGFloat
    let unit: CGFloat

    private static let paper = Color(red: 0.99, green: 0.96, blue: 0.88)

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                if known, let picture = InnArt.portrait(guest) {
                    Image(uiImage: picture).resizable().interpolation(.high).scaledToFill()
                } else {
                    innNight
                    GuestSprite(guest: guest, height: width * 0.9, silhouette: true)
                }
            }
            .frame(width: width, height: width * 1.5)
            .clipped()
            .overlay(Rectangle().strokeBorder(Color.black.opacity(0.25), lineWidth: max(1, unit * 0.5)))
            Text(known ? guest.name : "???")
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

/// The illustration as large as the screen allows, with the guest's whole record on a sheet beside it.
private struct GuestViewer: View {
    let guest: Guest
    let farewelled: Bool
    let close: () -> Void

    var body: some View {
        GeometryReader { proxy in
            let pictureWidth = min((proxy.size.height - 70) / 1.66, proxy.size.width * 0.42)
            let unit = pictureWidth / 118
            ZStack {
                Color.black.opacity(0.8).ignoresSafeArea()
                    .onTapGesture(perform: close)
                HStack(alignment: .center, spacing: 22) {
                    Polaroid(guest: guest, known: true, width: pictureWidth, unit: unit)
                        .rotationEffect(.degrees(-1.2))
                    sheet
                        .frame(width: min(300, proxy.size.width - pictureWidth - 90))
                }
            }
            .overlay(alignment: .topTrailing) {
                Button(action: close) { PixelImage(name: "ui_close", unit: 2.2) }
                    .buttonStyle(.plain)
                    .padding(14)
                    .accessibilityLabel("닫기")
                    .accessibilityIdentifier("codex.viewer.close")
            }
        }
    }

    private var sheet: some View {
        let spec = guest.spec
        return VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(guest.name).inkText(20, bold: true)
                Text(guest.role).inkText(11, color: innInk.opacity(0.65))
            }
            PixelImage(name: "ui_rule", unit: 1.15)
            HStack(spacing: 5) {
                PixelImage(name: "icon_heart", unit: 2)
                Text("체력 \(spec.hp)").inkText(12, bold: true)
            }
            Text(guest.detail).inkText(12).fixedSize(horizontal: false, vertical: true)
            Text("소원 · " + spec.wish.text).inkText(12, bold: true).fixedSize(horizontal: false, vertical: true)
            if !spec.disturbedBy.isEmpty {
                Text("싫어하는 이웃 · " + spec.disturbedBy.map(\.name).joined(separator: ", "))
                    .inkText(12, color: innRedInk)
            }
            HStack(alignment: .top, spacing: 6) {
                RelicMark(relic: spec.relic, size: 26)
                VStack(alignment: .leading, spacing: 1) {
                    Text("선물 · " + spec.relic.name).inkText(12, bold: true)
                    Text(spec.relic.detail).inkText(10.5, color: innInk.opacity(0.75)).fixedSize(horizontal: false, vertical: true)
                }
            }
            if farewelled {
                ZStack(alignment: .bottomTrailing) {
                    Text("“" + guest.guestbookLine + "”")
                        .inkText(12)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.trailing, 50)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    InkStamp(text: "다녀갑니다", unit: 1.1).offset(x: 6, y: 10)
                }
                .padding(.top, 4)
            }
        }
        .paper(padding: 14)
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

// MARK: - Bestiary

struct BestiaryScreen: View {
    let back: () -> Void
    @State private var selected = EnemyKind.slime
    private let seen = InnRecord.seen

    var body: some View {
        BookSpread(back: back) { unit in
            leftPage(unit)
        } right: { unit in
            rightPage(unit)
        }
    }

    private func leftPage(_ unit: CGFloat) -> some View {
        let size = 48 * unit
        return ZStack(alignment: .bottomLeading) {
            VStack(alignment: .leading, spacing: 4 * unit) {
                Text("관찰 일지").inkText(19 * unit, bold: true)
                Text("발견한 몬스터 \(seen.count) / \(EnemyKind.allCases.count)").inkText(9 * unit, color: innInk.opacity(0.7))
                PixelImage(name: "ui_rule", unit: unit * 0.95).padding(.bottom, 4 * unit)
                HStack(spacing: 6 * unit) {
                    ForEach(EnemyKind.allCases, id: \.self) { kind in
                        Button {
                            selected = kind
                        } label: {
                            Slot(found: seen.contains(kind), chosen: selected == kind, size: size) {
                                FoeSprite(kind: kind, height: size * 0.95, silhouette: !seen.contains(kind))
                                    .padding(.bottom, -size * 0.12)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(seen.contains(kind) ? kind.name : "아직 보지 못한 몬스터")
                    }
                }
                Text("밤마다 숲에서 오는 손님 아닌 손님들.\n모습과 버릇을 적어 둔다.")
                    .inkText(8.5 * unit, color: innInk.opacity(0.6))
                    .padding(.top, 8 * unit)
            }
            .frame(maxHeight: .infinity, alignment: .top)
            PixelImage(name: "ui_leaf", unit: unit * 1.1)
                .rotationEffect(.degrees(-12))
                .opacity(0.9)
        }
    }

    @ViewBuilder private func rightPage(_ unit: CGFloat) -> some View {
        let kind = selected
        if seen.contains(kind) {
            VStack(alignment: .leading, spacing: 5 * unit) {
                Text(kind.name).inkText(17 * unit, bold: true)
                Text(kind.note).inkText(8.5 * unit, color: innInk.opacity(0.7))
                PixelImage(name: "ui_rule", unit: unit)
                ZStack(alignment: .bottom) {
                    PixelImage(name: "ui_stump", unit: unit * 1.2)
                    TimelineView(.periodic(from: .now, by: kind == .moth ? 0.12 : 0.4)) { clock in
                        let idle = kind.frames(.idle)
                        let index = Int(clock.date.timeIntervalSinceReferenceDate / (kind == .moth ? 0.12 : 0.4)) % idle.count
                        FoeSprite(kind: kind, art: idle[index], height: 100 * unit)
                    }
                    .padding(.bottom, 30 * unit)
                }
                .frame(maxWidth: .infinity)
                HStack(spacing: 8 * unit) {
                    stat("체력", "\(kind.hp)", unit)
                    stat("피해", "\(kind.damage)", unit)
                    stat("간격", String(format: "%.1f초", kind.cooldown), unit)
                    stat("사거리", "\(kind.reach)", unit)
                }
                HStack(spacing: 6 * unit) {
                    trait(kind.targetsBack ? "뒷줄을 노림" : "앞줄을 노림", unit)
                    if kind.hidden { trait("숨음", unit) }
                    if kind.flying { trait("비행", unit) }
                }
                VStack(alignment: .leading, spacing: 1 * unit) {
                    Text("대처 · " + kind.tip).inkText(9 * unit, bold: true, color: innRedInk)
                    Rectangle().fill(innRedInk.opacity(0.6)).frame(height: 1.5 * unit)
                }
            }
        } else {
            VStack(spacing: 8 * unit) {
                Text("???").inkText(17 * unit, bold: true)
                FoeSprite(kind: kind, height: 110 * unit, silhouette: true)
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

extension Guest {
    /// What the guest writes in the guestbook when seen off.
    var guestbookLine: String {
        switch self {
        case .hunt: return "등불 덕에 과녁이 잘 보였어요. 다음 사냥철에 또 올게요."
        case .guide: return "길 잃은 사람에게 이 여관 불빛을 알려 줄게요."
        case .giant: return "서리 낀 산에 돌아가도 이 난롯가는 잊지 못할 거예요."
        case .bard: return "이 밤들로 노래 한 곡을 지었어요. 제목은 비밀이에요."
        case .dragon: return "처음으로 푹 잤어요. 비늘이 아직 따뜻해요."
        case .rabbit: return "약초밭 당근, 몰래 하나 남겨 두고 가요."
        case .swordsman: return "칼을 뽑지 않아도 되는 밤이 이렇게 길 줄은 몰랐네요."
        case .witch: return "주문 없이 끓인 차도 맛있다는 걸 배웠어요."
        case .tailor: return "커튼 끝단 터진 곳, 몰래 꿰매 두었어요."
        case .ferryman: return "강을 건너는 손님들에게 이 여관 이야기를 할게요."
        case .courier: return "이 방명록이 제가 받은 가장 따뜻한 편지예요."
        case .potter: return "부엌 선반에 찻잔 하나 두고 가요. 금이 가면 불러 주세요."
        case .librarian: return "여기서 보낸 밤들은 책갈피로 끼워 둘게요."
        case .bathkeeper: return "다음엔 온천물 한 통 들고 올게요. 피로가 싹 풀릴 거예요."
        case .cook: return "수프 냄비는 깨끗이 닦아 두었어요. 육수 비법은 다음에."
        case .clockmaker: return "괘종시계가 이제 정확해요. 다음 방문 시간도 맞춰 둘게요."
        }
    }
}

extension EnemyKind {
    /// One line from the observation diary.
    var note: String {
        switch self {
        case .slime: return "등의 새싹이 통통 튈 때마다 흔들린다."
        case .imp: return "버섯갓을 푹 눌러쓰고 뒷줄로 파고든다."
        case .moth: return "달빛 가루 속에 숨어 날갯짓 소리만 들린다."
        }
    }

    var tip: String {
        switch self {
        case .slime: return "앞줄에 튼튼한 손님을 세운다."
        case .imp: return "뒷줄에도 버틸 손님을 둔다."
        case .moth: return "안내원의 등불로 모습을 드러낸다."
        }
    }
}

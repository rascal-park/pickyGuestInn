import Foundation

/// Texts of the two books that are not rules: what a 작은 소원 and a 소원 mean to the guest, the best place, three short stories (docs/game/04 §2), and what each boss does.
/// Every guest has a voice of their own: keep it when editing. Clue sentences come from docs/game/13 §7. Skill and move numbers are read from SkillBook, BossMove and BattleScene.
struct GuestNote {
    let hope: String, wish: String, seat: String
    /// Share of the attack one hit of the skill deals; nil = the skill deals no damage.
    let damage: CGFloat?
    let stories: [String]
}

enum CodexNotes {
    /// Clears together (journeys seen through to dawn) before the 1st, 2nd and 3rd story can be read. 대표 결정 2026-12-26: 3단계 = 클리어 단계.
    static let storySteps = [1, 2, 3]

    static let guests: [String: GuestNote] = [
        "innkeeper": GuestNote(hope: "", wish: "", seat: "앞열에서는 열쇠로 동료를 지키고, 뒷열에서는 랜턴으로 적 전체를 비춥니다.", damage: nil, stories: [
            "열쇠를 물려받던 날, 문패에는 이미 다른 이름이 긁혀 있었다. 새로 파 주겠다는 말에 루미에는 고개를 저었다. 지워진 사람이 돌아왔을 때 제자리를 못 찾으면 곤란하니까.",
            "객실마다 차를 두 잔씩 놓는다. 한 잔은 손님 것이고, 다른 한 잔은 물려받은 규칙이다. 누구 몫인지는 장부 어디에도 없다. 두 번째 잔은 늘 식은 채 그대로 돌아온다. 그런데 딱 하룻밤, 빈 잔으로 돌아왔다. 루미에 말고 누가 이 여관에 있다는 뜻이다.",
            "“나가는 문도 제가 열어 드려요.” 가장 자주 하는 말이고, 아직 지키지 못한 약속이다. 그래서 매일 밤 그 문의 손잡이를 닦는다. 열리는 날 녹슬어 있으면 부끄러우니까."]),
        "hunter": GuestNote(hope: "식은 활시위를 다시 손에 익힌다.", wish: "놓쳤던 큰 사냥감 앞에서 숨을 멈춘다.", seat: "뒷열. 보스 밤에 가장 빛납니다.", damage: 3.7, stories: [
            "방에 들어오면 창문부터 연다. 바람이 어디로 부는지 알아야 잠이 온다고 한다. 그런데 이 여관의 바람은 며칠째 한 방향으로만 분다. 시간이 멈춘 것처럼. 사냥꾼은 말없이 화살을 하나 더 챙겼다. 뭔가 잘못됐다는 뜻이다.",
            "화살통 맨 아래에 깃이 다 닳은 화살이 하나 있다. 빗나간 바로 그 화살이다. 왜 안 버리느냐고 물었더니 사흘 뒤에 답이 왔다. “맞혔으면 잊었을 거라서요.”",
            "“제가 말 한마디 없이 사흘을 묵은 적이 있어요. 그분은 사흘 내내 아침마다 차를 두 잔 내주셨죠. 나흘째에 제가 말했어요. 잘 마셨다고. 그게 뭐라고, 그분이 우시더라고요.”"]),
        "tailor": GuestNote(hope: "해진 곳마다 한 땀씩 덧댄다.", wish: "모두가 제 솜씨를 두른 채 아침을 맞는다.", seat: "앞열과 뒷열 어디든. 다친 동료가 많을수록 좋습니다.", damage: nil, stories: [
            "처음 온 손님의 소매부터 살핀다. 실밥이 보이면 방 열쇠보다 바늘이 먼저 나온다. 거인의 외투를 꿰맨 날에는 실이 모자라 커튼을 풀었다. 루미에는 아직 모른다.",
            "가방 속 옷 한 벌은 몇 년째 소매가 한쪽뿐이다. 치수는 다 아는데 입을 사람이 누군지 모른다. 꿈에서 잰 치수라고 했다. 루미에에게 대 보니 조금 크다. 이 여관에 루미에 말고 그 옷이 맞는 사람이 있다는 뜻이다.",
            "“예전 주인님은 제가 해진 소매를 숨길 때마다 바느질감을 조용히 옆에 두고 가셨어요. 그런데 그분 소매도 해져 있었거든요. 왜 그날 말을 못 했을까요.”"]),
        "witch": GuestNote(hope: "흩어진 불꽃을 한자리에 모은다.", wish: "별 하나로 문 너머를 전부 밝힌다.", seat: "뒷열. 불을 붙이는 동료와 함께 두세요.", damage: 2.1, stories: [
            "방 앞에 신발 대신 흙 묻은 붓이 놓인다. 유물은 급하게 닦으면 안 된다고 한다. 청소하러 온 루미에가 문고리를 닦자 비명을 질렀다. 삼백 년 묵은 때였단다.",
            "문마다 같은 글자가 새겨져 있다는 것을 가장 먼저 알아챘다. 뜻을 묻자 처음으로 대답을 피했다. 그날부터 마녀는 문을 소리 없이 닫는다. 누가 듣고 있을까 봐서다.",
            "“읽었어. 문에 적힌 건 주문이 아니라 부탁이더라. ‘조금만 더.’ 그뿐이었어. 나, 무덤도 저주도 많이 봤는데. 그렇게 무서운 글은 처음이었어. 누가 우리를 여기 붙잡아 두려고 문마다 써 놓은 거야.”"]),
        "clockmaker": GuestNote(hope: "멈춘 것들에 조금씩 태엽을 감는다.", wish: "네 사람의 움직임이 한 번에 맞물린다.", seat: "뒷열. 스킬이 센 동료가 많을수록 좋습니다.", damage: nil, stories: [
            "여관의 멈춘 시계를 보고 고장이 아니라고 했다. 고장 난 시계는 저렇게 조용하지 않단다. 귀를 대 보라기에 대 보았다. 아무 소리도 안 났다. “거 봐요. 참고 있잖아요. 누가 일부러 멈춰 둔 거예요.”",
            "시계를 고치면 늘 톱니가 하나 남는다. 시계는 잘만 간다. 남은 톱니를 모아 만든 시계가 하나 있는데, 그것만은 거꾸로 간다. 주머니에서 꺼내는 일은 좀처럼 없다. 보면 돌아가고 싶은 날이 떠올라서란다.",
            "“그날은 태엽보다 문 쪽에서 먼저 소리가 났어요. 열쇠가 돌아가고, 초침이 멈췄죠. 시계는 고장 난 게 아닙니다. 누가 시계한테 멈춰 달라고 부탁한 겁니다. 아침이 오지 않게요.”"]),
        "bard": GuestNote(hope: "잊어버린 후렴을 다시 불러 본다.", wish: "노래가 끝나기 전에 두 사람이 따라 부른다.", seat: "뒷열. 공격이 센 동료와 함께 두세요.", damage: nil, stories: [
            "노래가 늘 마지막 한 소절 앞에서 끊긴다. 식당의 손님들은 처음에는 야유했고, 다음 날에는 저마다 끝을 지어 불렀다. 음유시인은 그걸 전부 받아 적었다.",
            "악보에 음표보다 이름이 더 많다. 묵었던 손님, 떠난 손님, 떠나지 못한 손님. 한 줄은 이름 대신 “차를 두 잔 따르는 사람”이라고 적혀 있다. 루미에를 만나기 전에 쓴 줄이다. 루미에보다 먼저 이 여관에서 차를 두 잔 따르던 사람이 있었다는 뜻이다.",
            "“끝을 못 쓴 게 아니라 안 쓴 거예요. 노래가 끝나면 다들 일어나 가 버리잖아요. 그런데 있죠, 가는 사람 등에 대고 부르는 노래도 꽤 근사할 것 같아요.”"]),
        "cook": GuestNote(hope: "빈 그릇을 하나씩 따뜻하게 채운다.", wish: "한 사람도 빠짐없이 아침 밥상에 앉는다.", seat: "앞열. 체력이 넉넉해 버티면서 회복합니다.", damage: nil, stories: [
            "손님이 몇이든 한 그릇을 더 뜬다. 남으면 누가 먹느냐고 물었더니 남은 적이 없다고 했다. 정말로 다음 밤이면 비어 있다. 부엌에는 요리사밖에 없었는데도. 우리 말고 누가 이 여관에 있다.",
            "국자 손잡이에 눈금이 새겨져 있다. 간을 재는 게 아니다. 많이 다친 손님에게 더 줄 양이다. 가장 위의 눈금 옆에는 작게 “울었을 때”라고 적혀 있다.",
            "“맛있다는 말은 됐어요. 다 먹은 그릇 내려놓는 소리, 저는 그게 제일 좋아요. 어릴 때 우리 집 상에는 그 소리가 하나씩 줄었거든요. 그래서 한 그릇 더 뜨는 거예요.”"]),
        "swordsman": GuestNote(hope: "흔들리는 상대를 끝까지 살핀다.", wish: "마지막 하나를 제 손으로 벤다.", seat: "앞열. 적이 약해졌을 때 마무리합니다.", damage: 3.3, stories: [
            "식탁에서도 등을 벽에 붙이고 앉는다. 습관이라고 한다. 그런데 사냥꾼이 들어오면 벽 쪽 자리를 비워 준다. 그것도 습관이냐고 묻자 국이 식는다며 말을 돌렸다.",
            "칼집에 금이 하나 있다. 비긴 승부의 자국이라며 고치지 않고 매일 닦는다. 도공이 메워 주겠다고 하자 칼집을 꼭 끌어안았다. 칼을 뺏길 때도 저러지는 않을 것이다.",
            "“이겨도 져도 다음 날 같이 아침을 먹는다. 그런 승부를 하고 싶었습니다. 그날은 비겼습니다. 다음 날 식탁에는 저 혼자였고요.”"]),
        "librarian": GuestNote(hope: "읽던 자리에 빠짐없이 표시한다.", wish: "흩어진 세 장을 하룻밤에 찾아낸다.", seat: "뒷열. 단단한 적이 많은 밤에 좋습니다.", damage: 3.0, stories: [
            "방명록을 하룻밤 만에 다 읽고 돌려주었다. 쪽지가 한 장 끼워져 있었다. ‘47쪽과 48쪽 사이, 한 장이 없습니다. 찢은 사람은 아주 조심스러웠습니다. 누가 일부러 숨긴 겁니다.’",
            "귀퉁이가 접힌 책을 보면 한참 말이 없다. 화가 난 줄 알고 다들 숨을 죽였다. 알고 보니 그 사람이 왜 하필 거기서 멈췄을지 상상하는 중이었다. 가장 좋아하는 놀이란다.",
            "“마지막 장은 찢긴 게 아니었어요. 쓰다 만 거예요. 쓰던 사람이 끝내기 싫었던 거죠. 저도 그런 책이 한 권 있습니다. 반납일이 십 년 지났어요.”"]),
        "potter": GuestNote(hope: "금 간 그릇을 다시 불에 올린다.", wish: "깨진 뒤에도 자리에 서 있다.", seat: "앞열. 앞을 함께 지킬 동료를 옆에 세우세요.", damage: nil, stories: [
            "찻잔을 받으면 마시기 전에 두드려 본다. 이 여관의 잔은 모두 한 사람이 빚은 소리가 난다고 한다. “솜씨는 서툰데, 똑같은 잔을 백 개나 구웠어요. 늘 둘씩. 같이 마실 사람을 기다리며 구운 잔이에요.”",
            "처음 구운 그릇을 아직 갖고 있다. 물이 새서 쓸 수 없지만 꽃은 꽂을 수 있다. 물이 새는데 꽃이 살겠느냐고 물었더니, 그래서 매일 물을 준다고 했다.",
            "“안 깨지는 그릇을 굽겠다고 스무 해를 보냈습니다. 그런 건 없더군요. 깨져도 다시 붙이면 되는 그릇, 이제 그걸 만듭니다. 사람도 비슷하지 않습니까.”"]),
        "courier": GuestNote(hope: "밀린 편지를 한 통씩 돌린다.", wish: "종이 울리기 전에 마지막 편지를 전한다.", seat: "뒷열. 짧게 끝나는 밤에 가장 빠릅니다.", damage: 2.2, stories: [
            "복도에서도 뛴다. 계단은 열두 칸인데 발소리는 늘 네 번만 난다. 뛰지 말라고 써 붙였더니 그 종이까지 옆방에 배달해 버렸다.",
            "가슴 주머니의 편지는 받는 사람 칸이 번져 있다. 비 오는 날, 제 몸보다 편지를 먼저 덮었는데도 그랬다. 물이 하늘이 아니라 안에서 배어 나왔단다. 쓴 사람이 울었던 모양이다.",
            "“받는 분 이름이 읽혔어요. 주소는 이 여관이에요. 그런데 문패에 그 이름이 없더라고요. 긁힌 자국만 있었어요. 글자 수는 딱 맞던데요. 누가 그 이름을 일부러 지운 거예요.”"]),
        "ferryman": GuestNote(hope: "모두 태우고 무사히 건넌다.", wish: "물에 빠질 뻔한 이까지 놓치지 않는다.", seat: "앞열과 뒷열 어디든. 공격과 회복을 함께 합니다.", damage: 1.6, stories: [
            "마룻바닥이 흔들리지 않으면 잠을 설친다. 그래서 침대 다리 하나 밑에 종이를 접어 넣는다. 다음 손님이 침대가 고장 났다고 하기에, 루미에는 그 방에 ‘강가 방’이라는 이름을 붙였다.",
            "노의 한쪽에는 건너 준 사람 수만큼 눈금이 있다. 돌아온 사람은 반대쪽에 새긴다. 건너 준 사람보다 돌아온 사람이 적다. 뱃사공은 매일 밤 두 번씩 센다. 잘못 세었기를 바라는 사람처럼.",
            "“첫배를 놓칠까 봐 깨워 달랬더니, 그분이 그러시더군요. ‘오늘은 새벽에 서두르지 않으셔도 돼요.’ 친절한 말이라고 생각했습니다. 그 뒤로 새벽이 없었지요.”"]),
        "giant": GuestNote(hope: "작은 이들 앞에서 묵묵히 버틴다.", wish: "여섯 번을 맞고도 비켜서지 않는다.", seat: "앞열. 보스의 예고가 보이면 쿵!으로 끊습니다.", damage: 2.4, stories: [
            "문을 지날 때마다 문틀에 사과한다. 문틀에는 이마 자국이 세 개 있다. 루미에가 문을 높여 주겠다고 하자, 자국이 없어지면 서운할 것 같다고 했다.",
            "식당 구석의 작은 의자를 매일 닦아 둔다. 앉지는 않는다. 앉으면 부서질 테니까. 어느 날 의자 다리에 쇠테가 둘러져 있었다. 아무도 자기가 했다고 말하지 않았다.",
            "“발을 구르면 다들 멈춰요. 예전에는 무서워서 멈췄어요. 여기서는 달라요. 제가 앞에 있다는 걸 알고 멈춰요. 그 둘은 소리가 달라요. 정말로요.”"]),
        "bathkeeper": GuestNote(hope: "식은 몸을 조금씩 데운다.", wish: "반쯤 식은 이를 끝까지 따뜻하게 한다.", seat: "앞열. 오래 끄는 밤에 좋습니다.", damage: nil, stories: [
            "손등으로 물 온도를 잰다. 얼굴을 보면 뜨겁게 할지 미지근하게 할지 안다고 한다. 루미에를 보고는 말없이 가장 뜨거운 물을 받았다. 루미에는 그날 처음으로 늦잠을 잤다. 그만큼 오래 지쳐 있었다는 뜻이다.",
            "수건은 늘 하나가 남게 갠다. 마지막 손님이 두 장을 쓸지도 모르니까. 남은 수건에는 이름표가 달려 있는데 비어 있다. 이름을 여쭤보기 전에 나가셨단다.",
            "“마지막 손님이 나간 뒤에도 물을 데워 달라고 하셨어요. 돌아왔을 때 식어 있으면 서운할 거라고요. 그런데 그분은, 정작 당신 몸은 한 번도 안 담그셨어요.”"]),
        "guide": GuestNote(hope: "갈림길마다 손을 들어 알려 준다.", wish: "가장 위험한 문을 먼저 열고 돌아온다.", seat: "뒷열. 센 적 하나를 다 함께 노릴 때 좋습니다.", damage: 1.2, stories: [
            "처음 온 여관에서도 화장실 위치를 먼저 안다. 물어보는 사람이 제일 많아서란다. 두 번째로 많이 받는 질문은 “여기서 나가려면요?”다. 여기서는 아무도 그걸 묻지 않는다. 다들 나갈 생각을 잊은 것처럼.",
            "지도에는 길보다 쉬어 갈 자리가 더 많이 그려져 있다. 여백에는 이름이 적혀 있다. 데려다준 사람들이다. 한 명만 연필로 적혀 있다. 아직 가는 중이라서.",
            "“나가는 길을 묻는 손님이 없어요. 이상하지 않아요? 여관인데. 그래서 제가 먼저 물어봤어요. 다들 웃더니, 내일 가겠대요. 어제도 그러셨거든요. 누가 우리를 못 나가게 붙잡는 것 같아요.”"]),
        "rabbit": GuestNote(hope: "높이 뛰어 달까지의 거리를 잰다.", wish: "세 번을 피하고도 제자리에 내려앉는다.", seat: "뒷열. 뒤에 숨은 약한 적부터 노립니다.", damage: 3.2, stories: [
            "절구 이야기만 나오면 귀가 선다. 부엌의 절구를 보고 한참 냄새를 맡다가 고개를 저었다. “이건 마늘 냄새 나.” 요리사가 조금 상처받았다.",
            "보름달이 뜬 밤에는 지붕에 있다. 이 여관의 달이 며칠째 같은 모양이라는 것도 토끼가 먼저 알았다. 무섭지 않느냐고 하니 달은 원래 약속을 잘 지킨다고 했다. 이번만 빼고. 밤이 다음 밤으로 넘어가지 않는다는 뜻이다.",
            "“절구, 달에 두고 온 게 아닌 것 같아. 누가 빌려 간 거야. 떡은 혼자 먹으려고 찧는 거 아니잖아. 같이 먹을 사람을 기다리는 누가, 빌려 간 거야.”"]),
        "dragon": GuestNote(hope: "작은 불씨를 꺼뜨리지 않고 옮긴다.", wish: "셋을 한꺼번에 태울 만큼 크게 숨 쉰다.", seat: "뒷열. 적이 많이 나오는 밤에 좋습니다.", damage: 1.7, stories: [
            "벽난로 바로 앞자리를 고른다. 추워서가 아니라 불에게 말을 거는 중이라고 한다. 무슨 이야기를 하느냐고 물었더니, 요즘 젊은 불은 대답이 짧다고 했다.",
            "예전에는 산 하나를 밝혔다고 한다. 지금은 촛불 하나를 켜고 조금 으쓱한다. 루미에는 방마다 초를 한 자루씩 더 꽂아 두었다. 용은 밤마다 바쁘다.",
            "“큰 불은 다들 멀리서 보았다. 작은 불은 가까이 와서 쬐더구나. 산을 밝힐 때는 몰랐다. 사람 손이 이렇게 작고, 이렇게 자주 시리다는 것을.”"]),
    ]

    /// Damage of one hit of the skill: as it is, after the 작은 소원, after the 소원.
    static func damageLine(_ id: String, front: Bool) -> String? {
        guard let spec = BattleScene.specs[id] else { return nil }
        let share: CGFloat
        if id == "innkeeper" { if front { return nil }; share = 3 * JourneyState.keeperAtk(row: 1) }
        else if let d = guests[id]?.damage { share = d } else { return nil }
        let n = { (k: CGFloat) -> Int in Int((spec.atk * share * k).rounded()) }
        if id == "innkeeper" { return "한 번에 \(n(1)) 피해" }
        return "한 번에 \(n(1)) 피해 → 작은 소원 \(n(SkillBook.hopeUp)) → 소원 \(n(SkillBook.wishUp))"
    }

    /// Moves of a boss for the diary: name, whom it hits, warning length, what stops it. The same table the battle uses.
    struct MoveLine: Identifiable { let id: Int, name: String, text: String, late: Bool }
    static func moves(_ boss: String) -> [MoveLine] {
        if boss == "slime_king" { return [line(0, .slam, every: "여덟 번째 공격마다", late: false), line(1, .leap, every: "여덟 번째 공격마다", late: false)] }
        var out: [MoveLine] = [], known: Set<String> = []
        for (phase2, phase3) in [(false, false), (true, false), (true, true)] {
            guard let every = BossMove.every(boss, phase2: phase2, phase3: phase3) else { continue }
            let turns = (1...2).map { BossMove.turn(boss, phase2: phase2, phase3: phase3, n: $0) }
            for m in turns.joined() where known.insert(m.name + target(m.aim)).inserted {
                let both = turns.allSatisfy { $0.contains { $0.name == m.name } }
                out.append(line(out.count, m, every: "\(Int(every) * (both ? 1 : 2))초마다", late: phase2))
            }
        }
        return out
    }
    private static func line(_ i: Int, _ m: BossMove, every: String, late: Bool) -> MoveLine {
        var parts = [every, target(m.aim)]
        if m.mult > 0 { parts.append("공격의 \(Int((m.mult * 100).rounded()))%") }
        let left = effect(m.after); if !left.isEmpty { parts.append(left) }
        return MoveLine(id: i, name: m.name, text: parts.joined(separator: " · "), late: late)
    }
    private static func effect(_ after: BossMove.After) -> String {
        switch after {
        case .none: return ""
        case .melt: return "방벽을 녹이고 5초 동안 받는 피해 +20%"
        case .venom: return "3초 중독"
        case .burn: return "3초 화상"
        case .grip: return "1.5초 붙잡음"
        case .drink: return "체력 3% 회복"
        case .smoke: return "5초 동안 공격이 두 번에 한 번 빗나감"
        case .gust: return "마나 20 감소"
        case .shield: return "체력 5%만큼 방벽"
        case .rewind: return "체력 6% 회복"
        }
    }
    private static func target(_ aim: BossMove.Aim) -> String {
        switch aim {
        case .front: return "앞열 전원"
        case .firstFront: return "앞열 한 명"
        case .line: return "앞열 한 명과 그 뒤 손님"
        case .back: return "뒷열 한 명"
        case .weakest: return "체력이 가장 적은 한 명"
        case .own: return "자신"
        case .anyone: return "아무나 한 명"
        case .two: return "두 명"
        case .everyone: return "전원"
        case .sealable: return "한 명을 10초 봉인"
        case .pack: return "졸개 공격 가속"
        case .places(let n): return "졸개 \(n)마리"
        }
    }
}

/// Fixed words along the way: bosses, the first morning, the last screen, the counter. What guests say in between is in TalkLines.
enum InnVoice {
    /// 루미에 after a boss night.
    static let bossDown: [String: String] = [
        "slime_king": "왕관을 벗기니 작은 새싹이 나왔어요. 화분에 심어 줄까요?",
        "skeleton_captain": "교대할 사람을 계속 기다리고 있었나 봐요. 이제 쉬어도 된다고 말해 줬어요.",
        "ant_queen": "개미굴이 조용해졌어요. 남은 개미들은 줄을 맞춰 돌아갔어요.",
        "wolf_alpha": "마지막 울음소리는 새끼들에게 집에 가자고 부르는 소리였어요.",
        "mushroom_lord": "다들 옷에 묻은 포자를 털고 들어오세요. 식당에 버섯이 자라면 곤란해요.",
        "orc_chief": "북소리가 멈추니 조용하네요. 이제야 창밖 별이 눈에 들어와요.",
        "nol_captain": "놀 대장이 뿔피리를 두고 갔어요. 떠난 배를 부르던 피리였나 봐요.",
        "clock_keeper": "누군가 시간을 멈춰 달라고 부탁했대요. 누구인지는 끝까지 말해 주지 않았어요.",
        "dragon_king": "뜨겁던 산이 식고 있어요. 이제 안전하게 지나갈 수 있겠어요.",
        "frost_stag": "뿔에 걸린 등불을 다시 켜 주었어요. 길 잃은 손님이 또 있을지 모르니까요.",
        "puppet_master": "막을 내려 주고 왔어요. 다들 이제 쉬어도 되겠죠?",
        "blank_archivist": "지워진 장부를 가져왔어요. 이름은 제가 기억하는 대로 다시 적을게요.",
        "empty_butler": "방 열쇠를 모두 돌려받았어요. 빈방도 언젠가 손님을 맞을 거예요.",
        "abyss_being": "저 아래에서 우리 여관 차 향기가 났어요. 예전에 누가 지나간 걸까요?",
    ]
    /// The first thing each of them says after the very first clear.
    static let morning: [String: String] = [
        "innkeeper": "새벽이 왔어요! 그런데 아침은 오지 않아요. 누가 막고 있는 걸까요.",
        "hunter": "새벽입니다. 그런데 문 너머에서 누가 우릴 지켜보고 있습니다.",
        "tailor": "새벽빛에 보니까 실 색이 다 틀렸네! 앉아 봐요, 다시 할게요.",
        "witch": "문이 조금 열렸어. 근데 반대쪽에서 누가 못 열게 잡고 있어.",
        "clockmaker": "시계가 다섯 시에서 멈췄습니다. 누가 아침이 못 오게 막고 있습니다.",
        "bard": "새벽까지 노래했어요! 마지막 줄은 아침이 오면 쓸게요. 꼭요.",
        "cook": "새벽밥이다! 아침밥 차릴 날도 이제 멀지 않았어요.",
        "swordsman": "새벽입니다. 하지만 아침을 막는 자가 아직 남았습니다.",
        "librarian": "장부에서 이름 하나가 지워져 있습니다. 이 여관 예전 주인의 이름입니다.",
        "potter": "문 앞에 찻잔이 두 개 있습니다. 우리 중 누구 것도 아닙니다.",
        "courier": "새벽 우편이요! 근데 받는 주소가 이 여관이에요. 누구한테 온 거죠?",
        "ferryman": "돌아온 사람을 세어 보니 한 명이 더 있습니다. 모르는 얼굴입니다.",
        "giant": "문이 조금 열렸어요. 아직은 제가 나가기엔 좁아요.",
        "bathkeeper": "탕에 새벽빛이 들어요. 그런데 문 앞에 모르는 발자국이 있어요.",
        "guide": "새벽까진 왔어요! 근데 지도에서 나가는 길만 누가 지워 놨어요.",
        "rabbit": "달이 졌다! 근데 해가 안 떠! 누가 해를 숨긴 거야?",
        "dragon": "새벽이군. 해는 산 뒤에 있다. 누군가 해를 붙들고 놓지 않는구나.",
    ]

    /// Shown the moment a night is won.
    static let nightPassed = ["문 하나를 넘었다", "새벽에 한 걸음 가까워졌다", "이번 밤도 이겨 냈다", "모두 등불 아래로 다시 모였다"]

    /// Under the title of the last screen. `clears` counts this dawn too. 새벽은 오지만 아침은 아직: 흑막(docs/game/24 §1).
    static func dawn(_ clears: Int) -> String {
        switch clears {
        case ...1: return "새벽이 왔습니다. 손님은 아무도 사라지지 않았습니다. 그런데 아침은 오지 않습니다."
        case 2: return "두 번째 새벽입니다. 문 앞 열쇠가 다른 자리에 있습니다. 밤사이 누가 다녀갔습니다."
        case 3: return "세 번째 새벽입니다. 예전 주인의 빈 의자가 따뜻합니다. 방금까지 누가 앉아 있었습니다."
        default: return ["아무도 안 쓴 찻잔 두 개가 비어 있습니다. 누가 몰래 마시고 갔습니다.", "창문을 모두 열었습니다. 빛은 들어오는데 해는 끝내 보이지 않습니다.", "장부 날짜가 또 고쳐져 있습니다. 루미에의 글씨가 아닙니다."][clears % 3]
        }
    }
    static func lost(_ night: Int) -> String {
        switch night {
        case 15: return "마지막 문 하나만 남았었습니다. 다음에는 꼭 열 수 있어요."
        case 11...: return "새벽이 코앞이었습니다. 거의 다 왔었어요."
        case 6...: return "여관을 절반쯤 지나왔습니다. 다음엔 더 멀리 갈 수 있어요."
        default: return "찻물도 안 식었을 만큼 짧은 여정이었습니다. 등불은 다시 켜면 돼요."
        }
    }
    static let quit = "오늘은 여기까지 걷기로 했습니다. 문은 잠그지 않고 기다릴게요."

    static let lobelHello = ["천천히 둘러봐요. 밤은 길잖아요.", "사연 있는 물건만 가져왔어요. 훔친 건 아니고요.", "값은 깎아도 귀는 못 깎아요.", "또 만났네요. 제가 따라다니는 건 아니에요.", "만져 봐도 돼요. 깨지면 사는 거고요."]
    static let lobelThanks = ["잘 골랐어요. 안목 있네요.", "환불은 아침에 해 드려요. 아침이 오면요.", "그 아이, 좋은 주인 만났네요.", "하나 더 고르면 귀를 흔들어 줄게요."]
}

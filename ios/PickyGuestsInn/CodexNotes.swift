import Foundation

/// Texts of the two books that are not rules: what a 소망 and a 소원 mean to the guest, the best place, three short stories (docs/39 §2), and how to deal with each foe.
/// Every guest has a voice of their own: keep it when editing. Clue sentences come from docs/19 §7. Skill and move numbers are read from SkillBook, BossMove and BattleScene.
struct GuestNote {
    let hope: String, wish: String, seat: String
    /// Share of the attack one hit of the skill deals; nil = the skill deals no damage.
    let damage: CGFloat?
    let stories: [String]
}

enum CodexNotes {
    /// Journeys together before the 1st, 2nd and 3rd story can be read.
    static let storySteps = [1, 3, 6]

    static let guests: [String: GuestNote] = [
        "innkeeper": GuestNote(hope: "", wish: "", seat: "앞열에서는 열쇠로 동료를 지키고, 뒷열에서는 랜턴으로 적 전체를 비춥니다.", damage: nil, stories: [
            "열쇠를 물려받던 날, 문패에는 이미 다른 이름이 긁혀 있었다. 새로 파 주겠다는 말에 루미에는 고개를 저었다. 지워진 사람이 돌아왔을 때 제자리를 못 찾으면 곤란하니까.",
            "객실마다 차를 두 잔씩 놓는다. 한 잔은 손님 것이고, 다른 한 잔은 물려받은 규칙이다. 누구 몫인지는 장부 어디에도 없다. 두 번째 잔은 늘 식은 채 돌아온다. 딱 하룻밤만 빼고.",
            "“나가는 문도 제가 열어 드려요.” 가장 자주 하는 말이고, 아직 지키지 못한 약속이다. 그래서 매일 밤 그 문의 손잡이를 닦는다. 열리는 날 녹슬어 있으면 부끄러우니까."]),
        "hunter": GuestNote(hope: "식은 활시위를 다시 손에 익힌다.", wish: "놓쳤던 큰 사냥감 앞에서 숨을 멈춘다.", seat: "뒷열. 보스 밤에 가장 빛납니다.", damage: 3.4, stories: [
            "방에 들어오면 창문부터 연다. 바람이 어디로 부는지 알아야 잠이 온다고 한다. 그런데 이 여관의 바람은 며칠째 한 방향으로만 분다. 사냥꾼은 말없이 화살깃만 하나 더 묶었다.",
            "화살통 맨 아래에 깃이 다 닳은 화살이 하나 있다. 빗나간 바로 그 화살이다. 왜 안 버리느냐고 물었더니 사흘 뒤에 답이 왔다. “맞혔으면 잊었을 거라서요.”",
            "“제가 말 한마디 없이 사흘을 묵은 적이 있어요. 그분은 사흘 내내 아침마다 차를 두 잔 내주셨죠. 나흘째에 제가 말했어요. 잘 마셨다고. 그게 뭐라고, 그분이 우시더라고요.”"]),
        "tailor": GuestNote(hope: "해진 곳마다 한 땀씩 덧댄다.", wish: "모두가 제 솜씨를 두른 채 아침을 맞는다.", seat: "앞열과 뒷열 어디든. 다친 동료가 많을수록 좋습니다.", damage: nil, stories: [
            "처음 온 손님의 소매부터 살핀다. 실밥이 보이면 방 열쇠보다 바늘이 먼저 나온다. 거인의 외투를 꿰맨 날에는 실이 모자라 커튼을 풀었다. 루미에는 아직 모른다.",
            "가방 속 옷 한 벌은 몇 년째 소매가 한쪽뿐이다. 치수는 다 아는데 입을 사람이 누군지 모른다. 꿈에서 잰 치수라고 했다. 그 옷은 루미에에게 조금 크다.",
            "“예전 주인님은 제가 해진 소매를 숨길 때마다 바느질감을 조용히 옆에 두고 가셨어요. 그런데 그분 소매도 해져 있었거든요. 왜 그날 말을 못 했을까요.”"]),
        "witch": GuestNote(hope: "흩어진 불꽃을 한자리에 모은다.", wish: "별 하나로 문 너머를 전부 밝힌다.", seat: "뒷열. 불을 붙이는 동료와 함께 두세요.", damage: 2.1, stories: [
            "방 앞에 신발 대신 흙 묻은 붓이 놓인다. 유물은 급하게 닦으면 안 된다고 한다. 청소하러 온 루미에가 문고리를 닦자 비명을 질렀다. 삼백 년 묵은 때였단다.",
            "문마다 같은 글자가 새겨져 있다는 것을 가장 먼저 알아챘다. 뜻을 묻자 처음으로 대답을 피했다. 그날부터 마녀는 문을 닫을 때 소리가 나지 않게 닫는다.",
            "“읽었어. 문에 적힌 건 주문이 아니라 부탁이더라. ‘조금만 더.’ 그뿐이었어. 나, 무덤도 저주도 많이 봤는데. 그렇게 무서운 글은 처음이었어.”"]),
        "clockmaker": GuestNote(hope: "멈춘 것들에 조금씩 태엽을 감는다.", wish: "네 사람의 움직임이 한 번에 맞물린다.", seat: "뒷열. 스킬이 센 동료가 많을수록 좋습니다.", damage: nil, stories: [
            "여관의 멈춘 시계를 보고 고장이 아니라고 했다. 고장 난 시계는 저렇게 조용하지 않단다. 귀를 대 보라기에 대 보았다. 아무 소리도 안 났다. “거 봐요. 참고 있잖아요.”",
            "시계를 고치면 늘 톱니가 하나 남는다. 시계는 잘만 간다. 남은 톱니를 모아 만든 시계가 하나 있는데, 그것만은 거꾸로 간다. 주머니에서 꺼내는 일은 좀처럼 없다.",
            "“그날은 태엽보다 문 쪽에서 먼저 소리가 났어요. 열쇠가 돌아가고, 초침이 멈췄죠. 시계는 고장 난 게 아닙니다. 부탁을 받은 겁니다.”"]),
        "bard": GuestNote(hope: "잊어버린 후렴을 다시 불러 본다.", wish: "노래가 끝나기 전에 두 사람이 따라 부른다.", seat: "뒷열. 공격이 센 동료와 함께 두세요.", damage: nil, stories: [
            "노래가 늘 마지막 한 소절 앞에서 끊긴다. 식당의 손님들은 처음에는 야유했고, 다음 날에는 저마다 끝을 지어 불렀다. 음유시인은 그걸 전부 받아 적었다.",
            "악보에 음표보다 이름이 더 많다. 묵었던 손님, 떠난 손님, 떠나지 못한 손님. 한 줄은 이름 대신 “차를 두 잔 따르는 사람”이라고 적혀 있다. 루미에를 만나기 전에 쓴 줄이다.",
            "“끝을 못 쓴 게 아니라 안 쓴 거예요. 노래가 끝나면 다들 일어나 가 버리잖아요. 그런데 있죠, 가는 사람 등에 대고 부르는 노래도 꽤 근사할 것 같아요.”"]),
        "cook": GuestNote(hope: "빈 그릇을 하나씩 따뜻하게 채운다.", wish: "한 사람도 빠짐없이 아침 밥상에 앉는다.", seat: "앞열. 체력이 넉넉해 버티면서 회복합니다.", damage: nil, stories: [
            "손님이 몇이든 한 그릇을 더 뜬다. 남으면 누가 먹느냐고 물었더니 남은 적이 없다고 했다. 정말로 아침이면 비어 있다. 부엌에는 요리사밖에 없었는데도.",
            "국자 손잡이에 눈금이 새겨져 있다. 간을 재는 게 아니다. 많이 다친 손님에게 더 줄 양이다. 가장 위의 눈금 옆에는 작게 “울었을 때”라고 적혀 있다.",
            "“맛있다는 말은 됐어요. 다 먹은 그릇 내려놓는 소리, 저는 그게 제일 좋아요. 어릴 때 우리 집 상에는 그 소리가 하나씩 줄었거든요. 그래서 한 그릇 더 뜨는 거예요.”"]),
        "swordsman": GuestNote(hope: "흔들리는 상대를 끝까지 살핀다.", wish: "마지막 하나를 제 손으로 벤다.", seat: "앞열. 적이 약해졌을 때 마무리합니다.", damage: 2.7, stories: [
            "식탁에서도 등을 벽에 붙이고 앉는다. 습관이라고 한다. 그런데 사냥꾼이 들어오면 벽 쪽 자리를 비워 준다. 그것도 습관이냐고 묻자 국이 식는다며 말을 돌렸다.",
            "칼집에 금이 하나 있다. 비긴 승부의 자국이라며 고치지 않고 매일 닦는다. 도공이 메워 주겠다고 하자 칼집을 꼭 끌어안았다. 칼을 뺏길 때도 저러지는 않을 것이다.",
            "“이겨도 져도 다음 날 같이 아침을 먹는다. 그런 승부를 하고 싶었습니다. 그날은 비겼습니다. 다음 날 식탁에는 저 혼자였고요.”"]),
        "librarian": GuestNote(hope: "읽던 자리에 빠짐없이 표시한다.", wish: "흩어진 세 장을 하룻밤에 찾아낸다.", seat: "뒷열. 단단한 적이 많은 밤에 좋습니다.", damage: 2.4, stories: [
            "방명록을 하룻밤 만에 다 읽고 돌려주었다. 쪽지가 한 장 끼워져 있었다. ‘47쪽과 48쪽 사이, 한 장이 없습니다. 찢은 사람은 아주 조심스러웠습니다.’",
            "귀퉁이가 접힌 책을 보면 한참 말이 없다. 화가 난 줄 알고 다들 숨을 죽였다. 알고 보니 그 사람이 왜 하필 거기서 멈췄을지 상상하는 중이었다. 가장 좋아하는 놀이란다.",
            "“마지막 장은 찢긴 게 아니었어요. 쓰다 만 거예요. 쓰던 사람이 끝내기 싫었던 거죠. 저도 그런 책이 한 권 있습니다. 반납일이 십 년 지났어요.”"]),
        "potter": GuestNote(hope: "금 간 그릇을 다시 불에 올린다.", wish: "깨진 뒤에도 자리에 서 있다.", seat: "앞열. 앞을 함께 지킬 동료를 옆에 세우세요.", damage: nil, stories: [
            "찻잔을 받으면 마시기 전에 두드려 본다. 이 여관의 잔은 모두 한 사람이 빚은 소리가 난다고 한다. “솜씨는 서툰데, 똑같은 잔을 백 개나 구웠어요. 늘 둘씩.”",
            "처음 구운 그릇을 아직 갖고 있다. 물이 새서 쓸 수 없지만 꽃은 꽂을 수 있다. 물이 새는데 꽃이 살겠느냐고 물었더니, 그래서 매일 물을 준다고 했다.",
            "“안 깨지는 그릇을 굽겠다고 스무 해를 보냈습니다. 그런 건 없더군요. 깨져도 다시 붙이면 되는 그릇, 이제 그걸 만듭니다. 사람도 비슷하지 않습니까.”"]),
        "courier": GuestNote(hope: "밀린 편지를 한 통씩 돌린다.", wish: "종이 울리기 전에 마지막 편지를 전한다.", seat: "뒷열. 짧게 끝나는 밤에 가장 빠릅니다.", damage: 1.8, stories: [
            "복도에서도 뛴다. 계단은 열두 칸인데 발소리는 늘 네 번만 난다. 뛰지 말라고 써 붙였더니 그 종이까지 옆방에 배달해 버렸다.",
            "가슴 주머니의 편지는 받는 사람 칸이 번져 있다. 비 오는 날, 제 몸보다 편지를 먼저 덮었는데도 그랬다. 물이 하늘이 아니라 안에서 배어 나왔단다. 쓴 사람이 울었던 모양이다.",
            "“받는 분 이름이 읽혔어요. 주소는 이 여관이에요. 그런데 문패에 그 이름이 없더라고요. 긁힌 자국만 있었어요. 글자 수는 딱 맞던데요.”"]),
        "ferryman": GuestNote(hope: "모두 태우고 무사히 건넌다.", wish: "물에 빠질 뻔한 이까지 놓치지 않는다.", seat: "앞열과 뒷열 어디든. 공격과 회복을 함께 합니다.", damage: 1.6, stories: [
            "마룻바닥이 흔들리지 않으면 잠을 설친다. 그래서 침대 다리 하나 밑에 종이를 접어 넣는다. 다음 손님이 침대가 고장 났다고 하기에, 루미에는 그 방에 ‘강가 방’이라는 이름을 붙였다.",
            "노의 한쪽에는 건너 준 사람 수만큼 눈금이 있다. 돌아온 사람은 반대쪽에 새긴다. 두 쪽의 수가 다르다. 뱃사공은 매일 밤 두 번씩 센다. 잘못 세었기를 바라는 사람처럼.",
            "“첫배를 놓칠까 봐 깨워 달랬더니, 그분이 그러시더군요. ‘오늘은 새벽에 서두르지 않으셔도 돼요.’ 친절한 말이라고 생각했습니다. 그 뒤로 새벽이 없었지요.”"]),
        "giant": GuestNote(hope: "작은 이들 앞에서 묵묵히 버틴다.", wish: "여섯 번을 맞고도 비켜서지 않는다.", seat: "앞열. 보스의 예고가 보이면 쿵!으로 끊습니다.", damage: 1.2, stories: [
            "문을 지날 때마다 문틀에 사과한다. 문틀에는 이마 자국이 세 개 있다. 루미에가 문을 높여 주겠다고 하자, 자국이 없어지면 서운할 것 같다고 했다.",
            "식당 구석의 작은 의자를 매일 닦아 둔다. 앉지는 않는다. 앉으면 부서질 테니까. 어느 날 의자 다리에 쇠테가 둘러져 있었다. 아무도 자기가 했다고 말하지 않았다.",
            "“발을 구르면 다들 멈춰요. 예전에는 무서워서 멈췄어요. 여기서는 달라요. 제가 앞에 있다는 걸 알고 멈춰요. 그 둘은 소리가 달라요. 정말로요.”"]),
        "bathkeeper": GuestNote(hope: "식은 몸을 조금씩 데운다.", wish: "반쯤 식은 이를 끝까지 따뜻하게 한다.", seat: "앞열. 오래 끄는 밤에 좋습니다.", damage: nil, stories: [
            "손등으로 물 온도를 잰다. 얼굴을 보면 뜨겁게 할지 미지근하게 할지 안다고 한다. 루미에를 보고는 말없이 가장 뜨거운 물을 받았다. 루미에는 그날 처음으로 늦잠을 잤다.",
            "수건은 늘 하나가 남게 갠다. 마지막 손님이 두 장을 쓸지도 모르니까. 남은 수건에는 이름표가 달려 있는데 비어 있다. 이름을 여쭤보기 전에 나가셨단다.",
            "“마지막 손님이 나간 뒤에도 물을 데워 달라고 하셨어요. 돌아왔을 때 식어 있으면 서운할 거라고요. 그런데 그분은, 정작 당신 몸은 한 번도 안 담그셨어요.”"]),
        "guide": GuestNote(hope: "갈림길마다 손을 들어 알려 준다.", wish: "가장 위험한 문을 먼저 열고 돌아온다.", seat: "뒷열. 센 적 하나를 다 함께 노릴 때 좋습니다.", damage: 1.2, stories: [
            "처음 온 여관에서도 화장실 위치를 먼저 안다. 물어보는 사람이 제일 많아서란다. 두 번째로 많이 받는 질문은 “여기서 나가려면요?”다. 여기서는 아무도 그걸 묻지 않는다.",
            "지도에는 길보다 쉬어 갈 자리가 더 많이 그려져 있다. 여백에는 이름이 적혀 있다. 데려다준 사람들이다. 한 명만 연필로 적혀 있다. 아직 가는 중이라서.",
            "“나가는 길을 묻는 손님이 없어요. 이상하지 않아요? 여관인데. 그래서 제가 먼저 물어봤어요. 다들 웃더니, 내일 가겠대요. 어제도 그러셨거든요.”"]),
        "rabbit": GuestNote(hope: "높이 뛰어 달까지의 거리를 잰다.", wish: "세 번을 피하고도 제자리에 내려앉는다.", seat: "뒷열. 뒤에 숨은 약한 적부터 노립니다.", damage: 1.8, stories: [
            "절구 이야기만 나오면 귀가 선다. 부엌의 절구를 보고 한참 냄새를 맡다가 고개를 저었다. “이건 마늘 냄새 나.” 요리사가 조금 상처받았다.",
            "보름달이 뜬 밤에는 지붕에 있다. 이 여관의 달이 며칠째 같은 모양이라는 것도 토끼가 먼저 알았다. 무섭지 않느냐고 하니 달은 원래 약속을 잘 지킨다고 했다. 이번만 빼고.",
            "“절구, 달에 두고 온 게 아닌 것 같아. 누가 빌려 간 거야. 떡은 혼자 먹으려고 찧는 거 아니잖아. 같이 먹을 사람을 기다리는 누가, 빌려 간 거야.”"]),
        "dragon": GuestNote(hope: "작은 불씨를 꺼뜨리지 않고 옮긴다.", wish: "셋을 한꺼번에 태울 만큼 크게 숨 쉰다.", seat: "뒷열. 적이 많이 나오는 밤에 좋습니다.", damage: 1.7, stories: [
            "벽난로 바로 앞자리를 고른다. 추워서가 아니라 불에게 말을 거는 중이라고 한다. 무슨 이야기를 하느냐고 물었더니, 요즘 젊은 불은 대답이 짧다고 했다.",
            "예전에는 산 하나를 밝혔다고 한다. 지금은 촛불 하나를 켜고 조금 으쓱한다. 루미에는 방마다 초를 한 자루씩 더 꽂아 두었다. 용은 밤마다 바쁘다.",
            "“큰 불은 다들 멀리서 보았다. 작은 불은 가까이 와서 쬐더구나. 산을 밝힐 때는 몰랐다. 사람 손이 이렇게 작고, 이렇게 자주 시리다는 것을.”"]),
    ]

    private static let tips: [String: String] = [
        "slime": "앞열에 튼튼한 동료를 세우면 뒤는 조용하다. 통통 튀는 소리에 속아 뒷열을 비워 두지 않는다.",
        "slime_warrior": "방패 뒤로 돌아가려 하지 말고 멀리서 쏜다. 원거리 동료로 먼저 줄인다.",
        "slime_mage": "몸이 약하고 모여 있다. 마녀의 폭발 한 번이면 한꺼번에 정리된다.",
        "slime_king": "네 번째 공격마다 앞열을 내리친다. 세 번 맞았으면 다음이 그것이다. 방벽을 채우거나 거인의 쿵!으로 끊는다.",
        "skeleton": "튼튼하지도 빠르지도 않다. 급할 것 없으니 뒤의 유령부터 줄인다.",
        "zombie": "느리지만 오래 버틴다. 검사의 마무리는 마지막까지 아껴 둔다.",
        "ghost": "몸이 약하고 멀리서 쏜다. 토끼가 먼저 뛰어들면 금세 사라진다.",
        "skeleton_captain": "방패 베기는 앞열 모두를 벤다. 앞열 방벽을 채우고, 분노한 뒤에는 부른 병사부터 재운다.",
        "ant": "빠르고 많다. 한 마리씩 세지 말고 여러 적을 맞히는 스킬로 한꺼번에 줄인다.",
        "ant_soldier": "개미 가운데 가장 단단하다. 사서의 표식을 찍고 함께 때린다.",
        "ant_winged": "뒤에서 쏜다. 앞의 개미에게 시간을 쓰는 만큼 뒷열이 아프다.",
        "ant_queen": "일개미를 두 마리씩 부른다. 여왕만 보다가는 개미에 파묻힌다. 광역 스킬이 있으면 훨씬 쉽다.",
        "wolf": "공격이 아프다. 루미에나 거인이 끌어오면 뒷열이 편해진다.",
        "wolf_pup": "약하지만 빠르다. 귀엽다고 그냥 두면 앞열이 야금야금 깎인다.",
        "bat": "뒤에서 자주 공격한다. 뒷열을 노리는 손님이 잘 잡는다.",
        "wolf_alpha": "분노한 뒤 8초 동안 무리가 빨라진다. 그 전에 새끼들을 줄여 두고, 방벽이나 회복을 아껴 둔다.",
        "mushroom": "느리고 통통하다. 불을 붙여 놓고 다음 적을 노린다. 냄새는 의외로 좋다.",
        "mushroom_toxic": "버섯 가운데 가장 단단하다. 여러 명이 함께 때린다. 먹지는 않는다.",
        "mushroom_vine": "멀리서도 닿는다. 앞열이 버티는 동안 먼저 줄인다.",
        "mushroom_lord": "포자는 약하지만 자주 퍼지고, 분노하면 모두에게 닿는다. 한 명을 고치기보다 전원 회복이 낫다.",
        "orc": "정면으로만 온다. 앞열이 받아 내면 어렵지 않다.",
        "orc_warrior": "체력이 많고 묵직하다. 여기저기 때리지 말고 힘을 한 명에게 모은다.",
        "orc_shaman": "뒤에서 가장 아프게 때린다. 안내인이 손가락으로 가리키기 딱 좋은 상대다.",
        "orc_chief": "돌격은 앞열 한 명을 노리는 강한 한 방이다. 도발한 동료가 대신 맞거나, 거인의 쿵!으로 끊는다.",
        "nol": "빠르게 붙는다. 첫 공격이 오기 전에 앞열 방벽을 채운다.",
        "nol_soldier": "앞을 오래 막는다. 조급해지면 진다. 불과 표식으로 천천히 깎는다.",
        "nol_archer": "뒤에서 쏜다. 놀 대장이 부르는 졸개도 이 궁수다. 얼굴을 익혀 둔다.",
        "nol_captain": "궁수를 부르다가, 분노하면 졸개들을 돌격시킨다. 졸개가 없으면 돌격할 무리도 없다.",
        "gear": "같은 박자로 움직인다. 멈추게 하는 스킬이 그 박자를 끊는다.",
        "gear_soldier": "느리고 단단하다. 앞에서 막히면 뒤가 자유롭다. 여러 적을 맞히는 스킬을 쓴다.",
        "gear_knight": "멀리서도 닿는 공격이 아프다. 셋 중에 가장 먼저 줄인다.",
        "clock_keeper": "한 명의 시간을 3초 멈춘다. 도발로는 막을 수 없다. 목욕탕지기의 인연이나 약초 주머니가 풀어 준다.",
        "dragon_blue": "뒤에서 멀리 쏜다. 토끼나 배달부가 빠르게 닿는다.",
        "dragon_red": "앞에서 버티며 때린다. 다치고 나서 고치는 것보다 방벽이 잘 듣는다.",
        "dragon_black": "용 가운데 가장 단단하다. 표식을 찍고 모두 함께 때린다.",
        "dragon_king": "브레스는 앞열을, 분노한 뒤에는 모두를 태운다. 예고 1.4초 안에 쿵!으로 끊거나 방벽을 두른다.",
        "shade": "단단하고 끈질기다. 불을 붙여 두고 약한 눈알부터 줄인다.",
        "tentacle": "보기보다 멀리 닿는다. 앞열을 비우지 않는다.",
        "eyeball": "몸은 약하지만 공격이 매섭다. 보이는 대로 먼저 감겨 준다.",
        "abyss_being": "분노하면 다섯 번에 한 번은 공격이 빗나간다. 그 전에 센 스킬을 쏟아붓고, 눈알이 쌓이지 않게 한다.",
        "dawn_guardian": "두 번째 단계부터 한 명을 10초 봉인한다. 한 사람에게만 기대지 말고, 마지막 단계가 오기 전에 마나를 모아 둔다.",
    ]
    static func tip(_ e: CodexEntry) -> String { tips[e.id] ?? e.tip }

    /// Damage of one hit of the skill: as it is, after the 소망, after the 소원.
    static func damageLine(_ id: String, front: Bool) -> String? {
        guard let spec = BattleScene.specs[id] else { return nil }
        let share: CGFloat
        if id == "innkeeper" { if front { return nil }; share = 3 * JourneyState.keeperAtk(row: 1) }
        else if let d = guests[id]?.damage { share = d } else { return nil }
        let n = { (k: CGFloat) -> Int in Int((spec.atk * share * k).rounded()) }
        if id == "innkeeper" { return "한 번에 \(n(1)) 피해" }
        return "한 번에 \(n(1)) 피해 → 소망 \(n(SkillBook.hopeUp)) → 소원 \(n(SkillBook.wishUp))"
    }

    /// Moves of a boss for the diary: name, whom it hits, warning length, what stops it. The same table the battle uses.
    struct MoveLine: Identifiable { let id: Int, name: String, text: String, late: Bool }
    static func moves(_ boss: String) -> [MoveLine] {
        if boss == "slime_king" { return [line(0, .slam, every: "네 번째 공격마다", late: false)] }
        var out: [MoveLine] = [], known: Set<String> = []
        for phase2 in [false, true] {
            guard let every = BossMove.every(boss, phase2: phase2) else { continue }
            for n in 1...2 {
                for m in BossMove.turn(boss, phase2: phase2, n: n) {
                    let key = m.name + target(m.aim)
                    if known.insert(key).inserted { out.append(line(out.count, m, every: "\(Int(every))초마다", late: phase2)) }
                }
            }
        }
        return out
    }
    private static func line(_ i: Int, _ m: BossMove, every: String, late: Bool) -> MoveLine {
        var parts = [every, target(m.aim)]
        if m.mult > 0 { parts.append("공격의 \(Int((m.mult * 100).rounded()))%") }
        parts.append(String(format: "예고 %.1f초", m.lead))
        parts.append(m.canBeTaunted ? "쿵!으로 끊기 · 도발로 대신 맞기" : "쿵!으로 끊기")
        return MoveLine(id: i, name: m.name, text: parts.joined(separator: " · "), late: late)
    }
    private static func target(_ aim: BossMove.Aim) -> String {
        switch aim {
        case .front: return "앞열 전원"
        case .firstFront: return "앞열 첫 번째"
        case .anyone: return "아무나 한 명"
        case .two: return "두 명"
        case .everyone: return "전원"
        case .sealable: return "한 명 10초 봉인"
        case .pack: return "졸개 공격 가속"
        case .places(let n): return "졸개 \(n)마리"
        }
    }
}

/// What people say along the way: after a won night, at the end of a journey, at the counter.
enum InnVoice {
    struct Line { let who: String, text: String }

    /// One guest speaks after each won night, in party order; after a boss night Lumière does. The same night always gives the same line.
    static func afterNight(_ night: Int, party: [String], boss: String?) -> Line {
        if let boss, let t = bossDown[boss] { return Line(who: "innkeeper", text: t) }
        let turn = max(0, night - 1), id = party.isEmpty ? "innkeeper" : party[turn % party.count]
        let lines = won[id] ?? won["innkeeper"]!
        return Line(who: id, text: lines[(turn / max(1, party.count)) % lines.count])
    }

    private static let won: [String: [String]] = [
        "innkeeper": ["다들 계시죠? 한 분, 두 분… 네, 찻잔 수가 맞아요.", "문은 제가 잠글게요. 먼저 앉아 계세요.", "방금 그 방 청소, 설마 제가 하는 건가요?"],
        "hunter": ["…맞았습니다.", "바람이 또 같은 방향이네요.", "화살은 주워 왔어요. 전부요."],
        "tailor": ["소매 이리 주세요. 뜯긴 거 다 봤어요!", "실이 남네요? 그럼 다들 덜 다쳤다는 뜻이에요.", "멋지게 이기면 뭐 해요, 단추를 잠가야죠."],
        "witch": ["방금 그 문, 글자 봤어? 아무도? 하, 정말.", "불이 좀 컸지. 사과는 안 할 거야.", "유물은 무사해. 아, 너희도 무사하고."],
        "clockmaker": ["오차 없이 끝났습니다. 시계가 멈춰 있어 증명은 못 합니다만.", "톱니가 또 하나 남았네요. 어디 거지?", "방금 초침 소리 들은 분 계십니까?"],
        "bard": ["방금 그 장면, 2절로 쓸게요!", "후렴에서 박자가 안 맞았어요. 물론 저 말고요.", "누가 콧노래 불렀죠? 적어 둘게요."],
        "cook": ["싸움은 끝났고, 밥은 이제 시작이에요.", "남기면 서운해요. 아주 많이요.", "한 그릇 더 떴는데, 이거 누구 거죠?"],
        "swordsman": ["좋은 승부였습니다. 상대는 동의하지 않겠지만요.", "방금 건 사냥꾼이 봤어야 하는데요.", "칼은 닦았습니다. 식탁에는 안 올리겠습니다."],
        "librarian": ["조용히 이겨 주셔서 감사합니다. 조금 시끄러웠지만요.", "오늘 밤은 214쪽까지 읽었습니다.", "책갈피 하나가 안 돌아왔네요. 연체료를 받을 겁니다."],
        "potter": ["금은 갔습니다. 깨지진 않았고요.", "흙이 남았습니다. 한 겹 더 두를 수 있어요.", "들리십니까? 이게 잘 구워진 소리입니다."],
        "courier": ["배달 완료! 다음 방 주소는요?", "사인 받을 분이 다 쓰러졌는데요?", "뛰지 말라고요? 방금 그게 걸은 건데."],
        "ferryman": ["다 탔습니까? 그럼 다음 물가로 갑시다.", "물살이 세더군요. 배가 없어 다행이었습니다.", "빠진 사람 없습니까? 다시 세겠습니다."],
        "giant": ["죄송해요, 마루가 또 꺼졌어요.", "앞에 서 있었을 뿐이에요. 그게 제일 자신 있어요.", "문틀아, 미안. 이번엔 세게 박았어."],
        "bathkeeper": ["물 데워 놨어요. 다친 분부터요.", "손이 차네요. 이리 주세요.", "수건은 한 장씩. 네, 두 장도 괜찮아요."],
        "guide": ["다음 문은 저쪽이에요. 화장실은 반대쪽이고요.", "길을 잃은 게 아니에요. 아직 안 정한 거죠.", "지도에 한 줄 그었어요. 여기까지 왔다고."],
        "rabbit": ["봤어? 봤지? 나 방금 천장 찍었어!", "절구 없었어. 이 방도 아니야.", "달이 또 그대로야. 재미없게."],
        "dragon": ["조금 그을렸군. 방 말고, 네 소매가.", "예전엔 더 컸다. 정말이다.", "촛불이 꺼졌기에 켜 두었다. 고맙다는 말은 됐다."],
    ]
    private static let bossDown: [String: String] = [
        "slime_king": "왕관은 새싹이었네요. 화분에 심어 둘까요?",
        "skeleton_captain": "교대하러 온 사람이 없었나 봐요. 이제 쉬셔도 된다고 말해 줬어요.",
        "ant_queen": "굴이 조용해졌어요. 나가는 발자국은 자로 잰 것처럼 한 줄이네요.",
        "wolf_alpha": "마지막 울음은 우리에게 한 게 아니었어요. 새끼들에게 집에 가자고 한 거예요.",
        "mushroom_lord": "다들 옷 털고 들어오세요. 식당에 버섯이 자라면 곤란해요.",
        "orc_chief": "북소리가 멎으니 벌판이 넓네요. 저 노을, 계속 저 자리에 있었나요?",
        "nol_captain": "뿔피리는 두고 가셨어요. 돌아올 배를 부르던 거였을까요.",
        "clock_keeper": "부탁받은 일이라고 했죠. 누구의 부탁인지는 끝까지 말하지 않았어요.",
        "dragon_king": "산이 식고 있어요. 용왕도 숨을 오래 참고 있었나 봐요.",
        "abyss_being": "아래에서 차 향이 났어요. 분명히요. 거기 누가 있었던 걸까요.",
    ]
    /// The first thing each of them says when the morning comes.
    static let morning: [String: String] = [
        "innkeeper": "차는 더 드릴게요. 가실 땐 문을 열어 둘게요.",
        "hunter": "바람이 바뀌었어요. 이제 잘 수 있겠습니다.",
        "tailor": "햇빛에서 보니까 실 색이 다 틀렸네! 앉아 봐요, 다시 할게요.",
        "witch": "햇빛으로 읽으니까 별거 아니네. …누가 손수건 좀 줘.",
        "clockmaker": "여섯 시 정각입니다. 이 말을 얼마나 하고 싶었는지 모르실 겁니다.",
        "bard": "자, 처음부터 끝까지 갑니다. 이번엔 진짜 끝까지요.",
        "cook": "아침이다! 저녁밥 말고 아침밥을 차리는 거, 얼마 만인지 몰라요.",
        "swordsman": "드디어 다음 날 아침입니다. 옆자리, 비어 있습니까?",
        "librarian": "마지막 장을 읽었습니다. 결말은 말씀드리지 않을게요. 규칙입니다.",
        "potter": "가마 불을 꺼도 되겠군요. 해가 있으니 볕에 말리면 됩니다.",
        "courier": "아침 우편이요! 이거 진짜 해 보고 싶었어요. 아침 우편!",
        "ferryman": "첫배 시간입니다. 타실 분? …아, 저부터 타야겠군요.",
        "giant": "문이 활짝 열려 있네요. 안 숙이고 나가 봐도 돼요?",
        "bathkeeper": "탕에 해가 드니까 물이 금빛이에요. 다들 와서 보세요, 얼른요.",
        "guide": "나가시는 문은 이쪽입니다! 아, 이 말 정말 하고 싶었어요.",
        "rabbit": "달이 졌다! 드디어 졌다! …어, 나 이제 어디로 가?",
        "dragon": "해가 떴군. 저 녀석은 여전히 크구나. …나도 저만했다.",
    ]

    /// Shown the moment a night is won.
    static let nightPassed = ["문 하나를 넘었다", "밤이 한 칸 짧아졌다", "등불은 아직 켜져 있다", "모두 등불 아래로 다시 모였다"]

    /// Under the title of the last screen. `clears` counts this morning too.
    static func dawn(_ clears: Int) -> String {
        switch clears {
        case ...1: return "멈췄던 시계가 한 칸 움직였습니다. 아무도 사라지지 않았고, 누군가 크게 하품을 했습니다."
        case 2: return "두 번째 아침입니다. 문 앞에 놓인 열쇠가 지난번과 조금 다른 자리에 있습니다."
        case 3: return "세 번째 아침입니다. 늘 비어 있던 의자에 온기가 남아 있습니다. 누가 앉았다 간 걸까요."
        default: return ["빈 찻잔이 둘 놓여 있습니다. 오늘은 두 잔 다 비었습니다.", "창문을 모두 열었습니다. 떠나는 발소리가 이렇게 듣기 좋은 줄 몰랐습니다.", "장부의 퇴실 칸에 처음으로 날짜를 적었습니다. 글씨가 조금 떨렸습니다."][clears % 3]
        }
    }
    static func lost(_ night: Int) -> String {
        switch night {
        case 12: return "문 하나가 남아 있었습니다. 문틈의 빛을 모두가 보았습니다. 다음에는 열 수 있어요."
        case 9...: return "문틈으로 새벽 냄새가 났습니다. 거의 다 왔었다는 뜻입니다."
        case 5...: return "여관을 절반쯤 가로질렀습니다. 한 번 지나온 길은 등불이 기억합니다."
        default: return "아직 찻물도 식지 않았습니다. 불은 다시 켜면 됩니다."
        }
    }
    static let quit = "오늘은 여기까지 걷기로 했습니다. 문은 잠그지 않고 기다릴게요."

    static let lobelHello = ["천천히 둘러봐요. 밤은 길잖아요.", "사연 있는 물건만 가져왔어요. 훔친 건 아니고요.", "값은 깎아도 귀는 못 깎아요.", "또 만났네요. 제가 따라다니는 건 아니에요.", "만져 봐도 돼요. 깨지면 사는 거고요."]
    static let lobelThanks = ["잘 골랐어요. 안목 있네요.", "환불은 아침에 해 드려요. 아침이 오면요.", "그 아이, 좋은 주인 만났네요.", "하나 더 고르면 귀를 흔들어 줄게요."]
}

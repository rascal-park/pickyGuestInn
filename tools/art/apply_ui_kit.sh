#!/bin/bash
# UI 시트 1~4(assets/incoming/pixel-ui/ui_sheet_*.png)를 앱 UI로 자른다. 2026-12-26.
# 저장소 루트에서: bash tools/art/apply_ui_kit.sh
# 1) 시트별 도트 간격(시트 1: 10px, 시트 2·3: 6.45px, 시트 4: 9.44px)으로 한 도트 = 1px 로 되돌린다 (cut_assets dot).
# 2) assets/ui/skin/ 의 같은 이름 파일을 ×2(1도트 = 2pt)로 덮어쓴다: 모든 화면의 창·버튼·카드 틀·칸·값 표가 한 번에 바뀐다.
#    금색·빨강 버튼과 분홍·보라·저주·소품·선택 카드 틀은 시트에 없어서, 같은 그림의 색만 바꿔 만든다 (cut_assets tint).
# 3) 새 부품(일시정지·속도·닫기·아이콘·문 안내판 등)은 assets/ui/kit/ 에 1도트 = 1px 로 둔다 (PixelImage unit 으로 키운다).
set -euo pipefail
swiftc -O tools/art/cut_assets.swift -o /tmp/cut_assets
P=assets/incoming/pixel-ui; T=$(mktemp -d); K=assets/ui/kit; S=assets/ui/skin
c(){ /tmp/cut_assets dot "$1" "$T/$2.png" "$3" "$4" "$5" "$6" "$7" >/dev/null; }
d(){ c "$1" "$2" $(python3 -c "print(' '.join(str(int(v*1.0612)) for v in [$3,$4,$5,$6]))") "$7"; }
S1=$P/ui_sheet_1_hud_controls.png; S2=$P/ui_sheet_2_doors_icons.png; S3=$P/ui_sheet_3_cards_shop.png; S4=$P/ui_sheet_4_tutorial_misc.png
c $S1 panel_sq 90 130 540 580 10;  c $S1 btn 630 130 1210 380 10;  c $S1 btn_down 1260 140 1840 380 10;  c $S1 btn_off 1890 130 2470 380 10
c $S1 gear 630 450 920 730 10;     c $S1 pause 970 450 1260 730 10; c $S1 play 1300 450 1590 730 10;      c $S1 ff 1640 450 1930 730 10
c $S1 panel 80 810 900 1340 10;    c $S1 track 960 830 1740 985 10; c $S1 fill 960 995 1740 1155 10;      c $S1 full 960 1165 1740 1335 10
c $S1 sw_off 1830 830 2130 985 10; c $S1 sw_on 2170 830 2470 985 10
d $S2 board 60 285 755 1355 6.45;  d $S2 board_on 815 285 1510 1355 6.45
i=0; for n in gold scroll bag potion reroll mystery; do x=$((70 + i * 242)); d $S2 icon_$n $x 1485 $((x + 215)) 1690 6.45; i=$((i + 1)); done
d $S2 icon_fight 85 1830 275 2085 6.45; d $S2 icon_elite 310 1830 535 2085 6.45; d $S2 icon_boss 555 1830 775 2085 6.45
d $S2 icon_drop 830 1880 980 2040 6.45; d $S2 icon_lantern 1040 1820 1250 2090 6.45; d $S2 icon_bond 1285 1830 1490 2035 6.45
i=0; for n in wood green blue epic; do x=$((60 + i * 370)); d $S3 card_$n $x 755 $((x + 340)) 1260 6.45; i=$((i + 1)); done
d $S3 slot 60 1370 257 1580 6.45; d $S3 slot_on 275 1365 473 1585 6.45; d $S3 slot_off 490 1370 688 1580 6.45
d $S3 plank 705 1385 1150 1565 6.45; d $S3 price 1175 1370 1255 1550 6.45; d $S3 price_on 1260 1370 1345 1550 6.45; d $S3 tile 1360 1380 1510 1535 6.45
d $S4 bubble 70 585 595 925 9.44; d $S4 bubble_left 625 585 1055 885 9.44; d $S4 focus 1105 580 1505 885 9.44
i=0; for n in close back check ff2 book; do x=$((70 + i * 293)); d $S4 $n $x 1050 $((x + 255)) 1305 9.44; i=$((i + 1)); done
d $S4 hand 95 1490 315 1750 9.44
i=1; for n in box box_on sound mute; do x=$((70 + i * 293)); d $S4 $n $x 1490 $((x + 255)) 1750 9.44; i=$((i + 1)); done
/tmp/cut_assets warm $T/icon_lantern.png $T/icon_lantern.png drop; /tmp/cut_assets warm $T/icon_bond.png $T/icon_bond.png; /tmp/cut_assets warm $T/focus.png $T/focus.png
# colour-only variants of the same art
/tmp/cut_assets tint $T/btn.png $T/btn_gold.png FFB347;       /tmp/cut_assets tint $T/btn_down.png $T/btn_gold_down.png F0A23C
/tmp/cut_assets tint $T/btn.png $T/btn_red.png B5452F wood;   /tmp/cut_assets tint $T/btn_down.png $T/btn_red_down.png A03C2A wood
/tmp/cut_assets tint $T/card_wood.png $T/card_pink.png E58FB0;   /tmp/cut_assets tint $T/card_wood.png $T/card_violet.png A07ADF
/tmp/cut_assets tint $T/card_wood.png $T/card_curse.png 9A3C5E;  /tmp/cut_assets tint $T/card_wood.png $T/card_relic.png 7FB08A
/tmp/cut_assets tint $T/card_epic.png $T/card_on.png FFD36A
x2(){ /tmp/cut_assets up "$T/$1.png" "$S/$2.png" 2; }
x2 panel ui_panel; x2 panel_sq ui_tag; x2 tile ui_tile; x2 sw_on ui_switch_on; x2 sw_off ui_switch_off
x2 btn ui_skin_wood; x2 btn_down ui_skin_wood_down; x2 btn_off ui_skin_off; x2 btn_off ui_skin_off_down
x2 btn_gold ui_skin_gold; x2 btn_gold_down ui_skin_gold_down; x2 btn_red ui_skin_red; x2 btn_red_down ui_skin_red_down
for n in wood green blue epic pink violet curse relic on; do x2 card_$n ui_card_$n; done
/tmp/cut_assets up $T/close.png assets/ui/common/ui_close.png 1
for f in "$T"/*.png; do cp "$f" "$K/kit_$(basename "$f")"; done
rm -rf "$T"
echo "done: $(ls $K | wc -l | tr -d ' ') kit pieces"

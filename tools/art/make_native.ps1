# Turns the generated art in assets/production into small native pixel art in assets/production/native.
# Usage (Windows PowerShell): powershell -File tools/art/make_native.ps1
param([string]$Preview = "")
$here = $PSScriptRoot
Add-Type -Path "$here\pix.cs" -ReferencedAssemblies System.Drawing
$root = (Resolve-Path "$here\..\..\assets\production").Path
$out = "$root\native"
New-Item -ItemType Directory -Force $out | Out-Null

function Convert-Art($src, $dst, $factor, $colors) {
    $w = 0; $h = 0
    $px = [Pix]::Load($src, [ref]$w, [ref]$h)
    $ow = 0; $oh = 0
    $d = [Pix]::Down($px, $w, $h, $factor, [ref]$ow, [ref]$oh)
    [Pix]::Quantize($d, $colors)
    [Pix]::Save($d, $ow, $oh, $dst)
    return ,@($d, $ow, $oh)
}

# Backgrounds and book: 1 native pixel = 4 source pixels.
Convert-Art "$root\title\title_bg_night_02.png" "$out\title_bg.png" 4 64 | Out-Null
Convert-Art "$root\codex\codex_book_01.png" "$out\codex_book.png" 4 48 | Out-Null

# Logo: sign plus pixel lettering "Inn the Night".
$glyph = New-Object 'System.Collections.Generic.Dictionary[string,string[]]'
$glyphList = @(
  ,@('I', @('###', '.#.', '.#.', '.#.', '.#.', '.#.', '###', '...', '...'))
  ,@('n', @('....', '....', '###.', '#..#', '#..#', '#..#', '#..#', '....', '....'))
  ,@('t', @('.#.', '.#.', '###', '.#.', '.#.', '.#.', '..#', '...', '...'))
  ,@('h', @('#...', '#...', '###.', '#..#', '#..#', '#..#', '#..#', '....', '....'))
  ,@('e', @('....', '....', '.##.', '#..#', '####', '#...', '.###', '....', '....'))
  ,@('N', @('#...#', '##..#', '#.#.#', '#..##', '#...#', '#...#', '#...#', '.....', '.....'))
  ,@('i', @('#', '.', '#', '#', '#', '#', '#', '.', '.'))
  ,@('g', @('....', '....', '.###', '#..#', '#..#', '#..#', '.###', '...#', '###.'))
  ,@(' ', @('..', '..', '..', '..', '..', '..', '..', '..', '..'))
)
foreach ($e in $glyphList) { $glyph[$e[0]] = [string[]]$e[1] }
$rows = @('', '', '', '', '', '', '', '', '')
$first = $true
foreach ($ch in "Inn the Night".ToCharArray()) {
    $g = $glyph[[string]$ch]
    for ($r = 0; $r -lt 9; $r++) { $rows[$r] += $(if ($first) { '' } else { '.' }) + $g[$r] }
    $first = $false
}
$sign = Convert-Art "$root\title\logo_sign_02.png" "$out\logo_sign.png" 4 40
$px = $sign[0]; $sw = $sign[1]; $sh = $sign[2]
$scale = 3
$tw = $rows[0].Length * $scale
$ox = [int](123 - $tw / 2); $oy = 62
[Pix]::Stamp($px, $sw, $sh, $rows, $ox, $oy, $scale, [int]0xFFF2DCA6, [int]0xFFFFF6D8, [int]0xFFC8964F, [int]0xFF2A160E, [int]0xFF140A06)
[Pix]::Save($px, $sw, $sh, "$out\logo.png")
Remove-Item "$out\logo_sign.png"

# UI sheet pieces, in the order the islands come out of the sheet.
$names = @('ui_btn_large', 'ui_btn_large_off', 'ui_btn_large_down', 'ui_btn_small', 'ui_btn_small_down', 'ui_btn_small_off',
           'ui_slot', 'ui_slot_empty', 'ui_slot_on', 'ui_close', 'ui_prev', 'ui_next',
           'ui_tape', 'ui_corner', 'ui_stamp', 'ui_leaf', 'ui_stump', 'ui_rule')
$w = 0; $h = 0
$sheet = [Pix]::Load("$root\ui\ui_sheet_01.png", [ref]$w, [ref]$h)
$boxes = [Pix]::Islands($sheet, $w, $h, 12)
for ($i = 0; $i -lt $boxes.Count; $i++) {
    $b = $boxes[$i]
    $cw = $b[2] - $b[0] + 1; $ch = $b[3] - $b[1] + 1
    $cw4 = [Math]::Ceiling($cw / 4) * 4; $ch4 = [Math]::Ceiling($ch / 4) * 4
    $crop = [Pix]::Crop($sheet, $w, $b[0], $b[1], [Math]::Min($cw4, $w - $b[0]), [Math]::Min($ch4, $h - $b[1]))
    $ow = 0; $oh = 0
    $d = [Pix]::Down($crop, [Math]::Min($cw4, $w - $b[0]), [Math]::Min($ch4, $h - $b[1]), 4, [ref]$ow, [ref]$oh)
    [Pix]::Quantize($d, 24)
    [Pix]::Save($d, $ow, $oh, "$out\$($names[$i]).png")
    "$($names[$i]) ${ow}x${oh}"
}

if ($Preview) {
    $w = 0; $h = 0
    $l = [Pix]::Load("$out\logo.png", [ref]$w, [ref]$h)
    [Pix]::Save([Pix]::Up($l, $w, $h, 4), $w * 4, $h * 4, "$env:TEMP\prev_logo.png")
}

# Small HUD icons drawn pixel by pixel.
function Paint-Icon($rows, $keys, $colors, $name) {
    $w = 0; $h = 0
    $px = [PixPaint]::Paint([string[]]$rows, $keys, [int[]]$colors, [ref]$w, [ref]$h)
    [Pix]::Save($px, $w, $h, "$out\$name.png")
}
$lantern = @('...ddd...', '..d...d..', '.ddddddd.', '.dyyyyyd.', '.dyYYYyd.', '.dyYWYyd.', '.dyYYYyd.', '.dyyyyyd.', '.ddddddd.', '..ddddd..')
Paint-Icon $lantern 'dyYW' @([int]0xFF4A2E16, [int]0xFFE08A2A, [int]0xFFFFCC55, [int]0xFFFFF3C0) 'icon_lantern'
Paint-Icon $lantern 'dyYW' @([int]0xFF2E2A3A, [int]0xFF4A4660, [int]0xFF5A5672, [int]0xFF6A6684) 'icon_lantern_off'
$coin = @('..dddd..', '.dYYYYd.', 'dYYWYYYd', 'dYWYYYyd', 'dYYYYYyd', 'dYYYYyyd', '.dyyyyd.', '..dddd..')
Paint-Icon $coin 'dyYW' @([int]0xFF4A3A3E, [int]0xFF9AA0B0, [int]0xFFD8DCE6, [int]0xFFFFFFFF) 'icon_silver'
$heart = @('.dd.dd.', 'drrdrrd', 'drWrrrd', 'drrrrrd', '.drrrd.', '..drd..', '...d...')
Paint-Icon $heart 'drW' @([int]0xFF3A1414, [int]0xFFD8443C, [int]0xFFFFB0A0) 'icon_heart'

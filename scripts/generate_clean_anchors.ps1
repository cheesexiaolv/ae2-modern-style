# Pure-procedural clean-room MIT visual anchor generator for ae2-modern-style.
# Zero external dependencies, ZERO jar or third-party texture reads.
# Pure ASCII PowerShell 5.1.
param(
    [string]$OutDir = ''
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

if (-not $OutDir) {
    $OutDir = Join-Path (Split-Path -Parent $PSScriptRoot) 'references\visual-anchors'
}
if (-not (Test-Path $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }

function C([string]$hex, [int]$a = 255) {
    $h = $hex.TrimStart('#')
    return [System.Drawing.Color]::FromArgb($a, [Convert]::ToInt32($h.Substring(0,2),16), [Convert]::ToInt32($h.Substring(2,2),16), [Convert]::ToInt32($h.Substring(4,2),16))
}
function Shade([System.Drawing.Color]$c, [double]$f) {
    return [System.Drawing.Color]::FromArgb(255,
        [Math]::Max(0,[Math]::Min(255,[int][Math]::Round($c.R*$f))),
        [Math]::Max(0,[Math]::Min(255,[int][Math]::Round($c.G*$f))),
        [Math]::Max(0,[Math]::Min(255,[int][Math]::Round($c.B*$f))))
}
function Fill-R($bmp, [int]$x, [int]$y, [int]$w, [int]$h, $col) {
    for ($yy = $y; $yy -lt ($y + $h); $yy++) {
        for ($xx = $x; $xx -lt ($x + $w); $xx++) {
            if ($xx -ge 0 -and $yy -ge 0 -and $xx -lt $bmp.Width -and $yy -lt $bmp.Height) {
                $bmp.SetPixel($xx, $yy, $col)
            }
        }
    }
}
function Draw-Frame1($bmp, [int]$x, [int]$y, [int]$w, [int]$h, $col) {
    Fill-R $bmp $x $y $w 1 $col
    Fill-R $bmp $x ($y + $h - 1) $w 1 $col
    Fill-R $bmp $x $y 1 $h $col
    Fill-R $bmp ($x + $w - 1) $y 1 $h $col
}
function Blit-Scaled($dst, $src, [int]$dx, [int]$dy, [int]$sc) {
    for ($y = 0; $y -lt $src.Height; $y++) {
        for ($x = 0; $x -lt $src.Width; $x++) {
            $px = $src.GetPixel($x, $y)
            if ($px.A -eq 0) { continue }
            for ($yy = 0; $yy -lt $sc; $yy++) {
                for ($xx = 0; $xx -lt $sc; $xx++) {
                    $tx = $dx + $x * $sc + $xx; $ty = $dy + $y * $sc + $yy
                    if ($tx -ge 0 -and $ty -ge 0 -and $tx -lt $dst.Width -and $ty -lt $dst.Height) {
                        $dst.SetPixel($tx, $ty, $px)
                    }
                }
            }
        }
    }
}

# Shared AE2 palette constants
$P_HI   = C '#F2F2F2'
$P_BG   = C '#CBCCD4'
$P_SF   = C '#ADB0C4'
$P_SS   = C '#9A9FB4'
$P_LIP  = C '#878FA5'
$P_SK   = C '#696D88'
$P_SH   = C '#4D4D67'
$P_OUT  = C '#413F54'
$P_CYHI = C '#DAFFFF'
$P_CY   = C '#9CD3FF'
$P_CYDK = C '#708CBA'
$P_CYTX = C '#517497'
$P_FL1  = C '#FF80D7'
$P_FL2  = C '#B06FDD'
$P_FL3  = C '#915DCD'
$P_FL4  = C '#5A479E'

$bgDark   = C '#1E202C'
$cardBg   = C '#2A2C3E'
$borderC  = C '#413F54'
$txtWhite = C '#F2F2F2'
$txtMuted = C '#9A9FB4'
$txtCyan  = C '#9CD3FF'
$txtPink  = C '#E2A3E3'
$txtGold  = C '#E8C64B'

$fTitle = New-Object System.Drawing.Font('Consolas', 13, [System.Drawing.FontStyle]::Bold)
$fSub   = New-Object System.Drawing.Font('Consolas', 8.5,[System.Drawing.FontStyle]::Regular)
$fLbl   = New-Object System.Drawing.Font('Consolas', 8.5,[System.Drawing.FontStyle]::Bold)
$fTiny  = New-Object System.Drawing.Font('Consolas', 7.5,[System.Drawing.FontStyle]::Regular)

$bWhite = New-Object System.Drawing.SolidBrush($txtWhite)
$bMuted = New-Object System.Drawing.SolidBrush($txtMuted)
$bCyan  = New-Object System.Drawing.SolidBrush($txtCyan)
$bPink  = New-Object System.Drawing.SolidBrush($txtPink)
$bGold  = New-Object System.Drawing.SolidBrush($txtGold)
$bCard  = New-Object System.Drawing.SolidBrush($cardBg)
$pFrame = New-Object System.Drawing.Pen($borderC, 1)
$pCyan  = New-Object System.Drawing.Pen($txtCyan, 2)
$pGold  = New-Object System.Drawing.Pen($txtGold, 2)
$pPink  = New-Object System.Drawing.Pen($txtPink, 2)

function Draw-Header($g, [int]$w, [string]$title, [string]$sub) {
    $g.FillRectangle((New-Object System.Drawing.SolidBrush((C '#151620'))), 0, 0, $w, 50)
    $g.DrawLine($pFrame, 0, 50, $w, 50)
    $g.DrawString($title, $fTitle, $bWhite, 20, 9)
    $g.DrawString($sub, $fSub, $bMuted, 21, 30)
}
function Draw-Checker($g, [int]$x, [int]$y, [int]$w, [int]$h, [int]$sz) {
    $c1 = New-Object System.Drawing.SolidBrush((C '#34364A'))
    $c2 = New-Object System.Drawing.SolidBrush((C '#2B2D3E'))
    for ($yy = 0; $yy -lt $h; $yy += $sz) {
        for ($xx = 0; $xx -lt $w; $xx += $sz) {
            $b = if ((([int]($xx/$sz) + [int]($yy/$sz)) % 2) -eq 0) { $c1 } else { $c2 }
            $g.FillRectangle($b, $x + $xx, $y + $yy, [Math]::Min($sz,$w-$xx), [Math]::Min($sz,$h-$yy))
        }
    }
    $c1.Dispose(); $c2.Dispose()
}
function Draw-Swatch($g, [int]$x, [int]$y, [string]$hex, [string]$desc) {
    $br = New-Object System.Drawing.SolidBrush((C $hex))
    $g.FillRectangle($br, $x, $y, 16, 12)
    $g.DrawRectangle($pFrame, $x, $y, 16, 12)
    $g.DrawString("$hex  $desc", $fTiny, $bWhite, $x + 22, $y)
    $br.Dispose()
}

# Procedural GUI primitives
function Draw-Panel($bmp, [int]$x, [int]$y, [int]$w, [int]$h) {
    Fill-R $bmp ($x+2) ($y+2) ($w-4) ($h-5) $P_BG
    Fill-R $bmp ($x+1) ($y+1) ($w-2) 1 $P_HI
    Fill-R $bmp ($x+1) ($y+$h-4) ($w-2) 1 $P_HI
    Fill-R $bmp ($x+1) ($y+1) 1 ($h-4) $P_HI
    Fill-R $bmp ($x+$w-2) ($y+1) 1 ($h-4) $P_HI
    Fill-R $bmp ($x+1) ($y+$h-3) ($w-2) 2 $P_LIP
    Draw-Frame1 $bmp $x $y $w $h $P_OUT
}
function Draw-Recessed($bmp, [int]$x, [int]$y, [int]$w, [int]$h, $fillCol) {
    Draw-Frame1 $bmp $x $y $w $h $P_HI
    Fill-R $bmp ($x+1) ($y+1) ($w-2) 2 $P_SK
    Fill-R $bmp ($x+1) ($y+3) ($w-2) ($h-4) $fillCol
}
function Draw-SlotGrid($bmp, [int]$gx, [int]$gy, [int]$cols, [int]$rows) {
    $iw = $cols * 16 + ($cols - 1) * 2
    $ih = $rows * 16 + ($rows - 1) * 2
    Draw-Frame1 $bmp ($gx-1) ($gy-1) ($iw+2) ($ih+2) $P_HI
    Fill-R $bmp $gx $gy $iw $ih $P_BG
    for ($r=0; $r -lt $rows; $r++) {
        for ($c=0; $c -lt $cols; $c++) {
            $sx = $gx + $c * 18; $sy = $gy + $r * 18
            Fill-R $bmp $sx $sy 16 1 $P_SS
            Fill-R $bmp $sx ($sy+1) 16 15 $P_SF
        }
    }
}
function Draw-AEButton($bmp, [int]$x, [int]$y, [int]$w, [int]$h, [string]$st) {
    if ($st -eq 'hover') {
        Draw-Frame1 $bmp $x ($y+1) $w ($h-1) $P_OUT
        Fill-R $bmp ($x+1) ($y+2) ($w-2) ($h-3) $P_CYHI
        Fill-R $bmp ($x+2) ($y+3) ($w-4) ($h-6) $P_CY
        Fill-R $bmp ($x+1) ($y+$h-3) ($w-2) 2 $P_CYDK
    } elseif ($st -eq 'focus') {
        Draw-Frame1 $bmp $x $y $w $h $P_OUT
        Fill-R $bmp ($x+1) ($y+1) ($w-2) ($h-4) $P_CYHI
        Fill-R $bmp ($x+2) ($y+2) ($w-4) ($h-6) $P_CY
        Fill-R $bmp ($x+1) ($y+$h-3) ($w-2) 2 $P_CYDK
    } elseif ($st -eq 'disabled') {
        Draw-Frame1 $bmp $x ($y+2) $w ($h-2) $P_OUT
        Fill-R $bmp ($x+1) ($y+3) ($w-2) ($h-4) $P_LIP
        Fill-R $bmp ($x+2) ($y+4) ($w-4) ($h-6) $P_SK
    } else {
        Draw-Frame1 $bmp $x $y $w $h $P_OUT
        Fill-R $bmp ($x+1) ($y+1) ($w-2) ($h-5) $P_SF
        Fill-R $bmp ($x+2) ($y+2) ($w-4) ($h-7) $P_SS
        Fill-R $bmp ($x+1) ($y+$h-4) ($w-2) 3 $P_SK
    }
}
function Draw-Scroller($bmp, [int]$x, [int]$y, [int]$w, [int]$h, [bool]$disabled = $false) {
    Draw-Frame1 $bmp $x $y $w $h $P_OUT
    if ($disabled) {
        Fill-R $bmp ($x+1) ($y+1) ($w-2) ($h-3) $P_LIP
        Fill-R $bmp ($x+2) ($y+2) ($w-4) ($h-5) $P_SK
        Fill-R $bmp ($x+1) ($y+$h-2) ($w-2) 1 $P_SK
    } else {
        Fill-R $bmp ($x+1) ($y+1) ($w-2) ($h-4) $P_SF
        Fill-R $bmp ($x+2) ($y+2) ($w-4) ($h-6) $P_SS
        Fill-R $bmp ($x+1) ($y+$h-3) ($w-2) 2 $P_SK
    }
}
function Draw-Toggle($bmp, [int]$x, [int]$y, [bool]$on) {
    Draw-Frame1 $bmp $x $y 22 12 $P_OUT
    if ($on) {
        Fill-R $bmp ($x+1) ($y+1) 10 10 $P_CY
        Fill-R $bmp ($x+5) ($y+3) 2 6 $P_HI
        # raised knob right
        Draw-Frame1 $bmp ($x+11) $y 11 12 $P_OUT
        Fill-R $bmp ($x+12) ($y+1) 9 8 $P_SF
        Fill-R $bmp ($x+13) ($y+2) 7 6 $P_SS
        Fill-R $bmp ($x+12) ($y+9) 9 2 $P_SK
    } else {
        Fill-R $bmp ($x+11) ($y+1) 10 10 $P_SK
        Draw-Frame1 $bmp ($x+14) ($y+3) 5 6 $P_LIP
        # raised knob left
        Draw-Frame1 $bmp $x $y 11 12 $P_OUT
        Fill-R $bmp ($x+1) ($y+1) 9 8 $P_SF
        Fill-R $bmp ($x+2) ($y+2) 7 6 $P_SS
        Fill-R $bmp ($x+1) ($y+9) 9 2 $P_SK
    }
}
function Draw-Radio($bmp, [int]$x, [int]$y, [bool]$on) {
    Draw-Frame1 $bmp $x $y 14 14 $P_OUT
    if ($on) {
        Fill-R $bmp ($x+1) ($y+1) 12 11 $P_CYHI
        Fill-R $bmp ($x+2) ($y+2) 10 9 $P_CY
        Fill-R $bmp ($x+1) ($y+11) 12 2 $P_CYDK
        Fill-R $bmp ($x+5) ($y+5) 4 4 $P_HI
    } else {
        Fill-R $bmp ($x+1) ($y+1) 12 10 $P_SF
        Fill-R $bmp ($x+2) ($y+2) 10 8 $P_SS
        Fill-R $bmp ($x+1) ($y+11) 12 2 $P_SK
    }
}
function Draw-TextField($bmp, [int]$x, [int]$y, [int]$w, [bool]$disabled) {
    Draw-Frame1 $bmp $x $y $w 12 $P_HI
    if ($disabled) {
        Fill-R $bmp ($x+1) ($y+1) ($w-2) 2 $P_OUT
        Fill-R $bmp ($x+1) ($y+3) ($w-2) 8 $P_SH
    } else {
        Fill-R $bmp ($x+1) ($y+1) ($w-2) 2 $P_SK
        Fill-R $bmp ($x+1) ($y+3) ($w-2) 8 $P_SS
    }
}
function Draw-ToolbarBtn($bmp, [int]$x, [int]$y, [string]$st) {
    Draw-AEButton $bmp $x $y 18 20 $st
}
function Draw-IconGrid($bmp, [string[]]$rows, [int]$ox, [int]$oy, $fg, $sh, $acc, [double]$opacity = 1.0) {
    for ($y=0; $y -lt 16; $y++) {
        $r = $rows[$y]
        for ($x=0; $x -lt 16; $x++) {
            $ch = $r[$x]
            $col = $null
            if ($ch -eq 'F') { $col = $fg }
            elseif ($ch -eq 'S') { $col = $sh }
            elseif ($ch -eq 'A') { $col = $acc }
            if ($null -eq $col) { continue }
            $tx = $ox + $x; $ty = $oy + $y
            if ($opacity -ge 0.999) {
                $bmp.SetPixel($tx, $ty, $col)
            } else {
                $dst = $bmp.GetPixel($tx, $ty)
                $rr = [int][Math]::Round($dst.R * (1.0 - $opacity) + $col.R * $opacity)
                $gg = [int][Math]::Round($dst.G * (1.0 - $opacity) + $col.G * $opacity)
                $bb = [int][Math]::Round($dst.B * (1.0 - $opacity) + $col.B * $opacity)
                $aa = [Math]::Max($dst.A, [int][Math]::Round(255.0 * $opacity))
                $bmp.SetPixel($tx, $ty, [System.Drawing.Color]::FromArgb($aa, $rr, $gg, $bb))
            }
        }
    }
}

$IC_POWER = @('................','................','.......AA.......','....FF.AA.FF....','...FF..AA..FF...','..FF...AA...FF..','..F....AA....F..','..F....SS....F..','..F..........F..','..FF........FF..','...FF......FF...','....FFFFFFFF....','.....SSSSSS.....','................','................','................')
$IC_GLOW  = @('................','................','.......FF.......','.......FF.......','......FAAFF.....','.....FAFFAFF....','..FFF.FFFF.FFF..','...SS.SSSS.SS...','.....FAFFAFF....','......FAAFF.....','.......FF.......','.......SS...A...','...A.......AAA..','............A...','................','................')
$IC_NV    = @('................','................','................','......FFFF......','....FFF..FFF....','...FF..AA..FF...','..FF..AAAA..FF..','..F..AAFFAA..F..','..FF..AAAA..FF..','...FF..AA..FF...','....FFFFFFFF....','.....SSSSSS.....','................','................','................','................')
$IC_PANO  = @('................','................','................','..FFFFFFFFFFFF..','..F..........F..','..F.SS.FF.SS.F..','..F.S.FFFF.S.F..','..F.SS.FF.SS.F..','..F..........F..','..F..........F..','..FFFFFFFFFFFF..','...SSSSSSSSSS...','................','................','................','................')

# =============================================================================
# 1. clean_gui_primitives.png (1040 x 560) - 100% clean-room MIT
# =============================================================================
$c1 = New-Object System.Drawing.Bitmap(1040, 560, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g1 = [System.Drawing.Graphics]::FromImage($c1)
$g1.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::ClearTypeGridFit
$g1.Clear($bgDark)
Draw-Header $g1 1040 'CLEAN-ROOM ANCHOR 1  //  GUI 9-SLICE, RECESSED VIEWPORT & SLOT ANATOMY' '100% procedural MIT diagram (zero third-party textures)  |  AE2 1.21.1 cool indigo-slate design spec'

# Card A: 12x TL/BL 4px 9-slice panel corners
$g1.FillRectangle($bCard, 20, 68, 490, 290); $g1.DrawRectangle($pFrame, 20, 68, 490, 290)
$g1.DrawString('4px 9-SLICE PANEL CORNERS (12x)', $fLbl, $bCyan, 34, 80)

$miniP = New-Object System.Drawing.Bitmap(24, 24, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
Draw-Panel $miniP 0 0 24 24
$tl = $miniP.Clone([System.Drawing.Rectangle]::new(0,0,12,12), $miniP.PixelFormat)
$bl = $miniP.Clone([System.Drawing.Rectangle]::new(0,12,12,12), $miniP.PixelFormat)
Blit-Scaled $c1 $tl 40 112 12
$g1.DrawRectangle($pFrame, 40, 112, 144, 144); $g1.DrawRectangle($pGold, 40, 112, 48, 48)
$g1.DrawString('TOP-LEFT (4x4 slice)', $fTiny, $bWhite, 40, 264)
$g1.DrawString('Yellow box = corner tile', $fTiny, $bGold, 40, 278)

Blit-Scaled $c1 $bl 220 112 12
$g1.DrawRectangle($pFrame, 220, 112, 144, 144); $g1.DrawRectangle($pGold, 220, 208, 48, 48)
$g1.DrawString('BOTTOM-LEFT (4x4 slice)', $fTiny, $bWhite, 220, 264)
$g1.DrawString('Bottom lip = 2px #878FA5', $fTiny, $bGold, 220, 278)

$g1.DrawString('EDGE ORDER (OUT->IN)', $fTiny, $bCyan, 378, 112)
$g1.DrawString('Top / Left:', $fTiny, $bMuted, 378, 130)
$g1.DrawString('  1px #413F54', $fTiny, $bWhite, 378, 144)
$g1.DrawString('  1px #F2F2F2', $fTiny, $bWhite, 378, 158)
$g1.DrawString('  fill #CBCCD4', $fTiny, $bWhite, 378, 172)
$g1.DrawString('Bottom:', $fTiny, $bMuted, 378, 198)
$g1.DrawString('  1px #413F54', $fTiny, $bWhite, 378, 212)
$g1.DrawString('  2px #878FA5', $fTiny, $bWhite, 378, 226)
$g1.DrawString('  1px #F2F2F2', $fTiny, $bWhite, 378, 240)
$g1.DrawString('  fill #CBCCD4', $fTiny, $bWhite, 378, 254)
$g1.DrawString('RULE: Sharp 90-deg edges, NO rounded corners, NO #C6C6C6 vanilla gray.', $fTiny, $bCyan, 40, 314)
$tl.Dispose(); $bl.Dispose(); $miniP.Dispose()

# Card B: Recessed viewport 8x
$g1.FillRectangle($bCard, 530, 68, 490, 290); $g1.DrawRectangle($pFrame, 530, 68, 490, 290)
$g1.DrawString('RECESSED VIEWPORT / LIST BOX (8x)', $fLbl, $bCyan, 544, 80)
$vpB = New-Object System.Drawing.Bitmap(40, 28, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
Fill-R $vpB 0 0 40 28 $P_BG
Draw-Recessed $vpB 3 3 34 22 $P_SS
$vtl = $vpB.Clone([System.Drawing.Rectangle]::new(0,0,20,14), $vpB.PixelFormat)
$vbl = $vpB.Clone([System.Drawing.Rectangle]::new(0,14,20,14), $vpB.PixelFormat)
Blit-Scaled $c1 $vtl 550 112 8; $g1.DrawRectangle($pFrame, 550, 112, 160, 112)
$g1.DrawString('Top-left corner', $fTiny, $bWhite, 550, 232)
Blit-Scaled $c1 $vbl 740 112 8; $g1.DrawRectangle($pFrame, 740, 112, 160, 112)
$g1.DrawString('Bottom-left corner', $fTiny, $bWhite, 740, 232)
$g1.DrawString('VIEWPORT GRAMMAR (OUT->IN):', $fTiny, $bCyan, 550, 260)
$g1.DrawString('1px #F2F2F2 bright outer frame on all 4 sides', $fTiny, $bWhite, 550, 276)
$g1.DrawString('Top edge: 2px #696D88 inner drop shadow', $fTiny, $bWhite, 550, 292)
$g1.DrawString('Interior fill: #9A9FB4 (or dark #181B33 for camera feed)', $fTiny, $bWhite, 550, 308)
$g1.DrawString('Reused for: lists, viewports, slider tracks, inputs', $fTiny, $bMuted, 550, 326)
$vtl.Dispose(); $vbl.Dispose(); $vpB.Dispose()

# Card C: Slot grid 4x + hover highlight demo
$g1.FillRectangle($bCard, 20, 374, 490, 166); $g1.DrawRectangle($pFrame, 20, 374, 490, 166)
$g1.DrawString('SLOT GRID ANATOMY + HOVER HIGHLIGHT (4x)', $fLbl, $bCyan, 34, 386)
$sgB = New-Object System.Drawing.Bitmap(44, 24, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
Fill-R $sgB 0 0 44 24 $P_BG
Draw-SlotGrid $sgB 4 4 2 1
# Hover highlight on right slot (22, 4, 16, 16)
Draw-Frame1 $sgB 21 3 18 18 $P_CYHI
Fill-R $sgB 22 4 16 16 (C '#A5D8F0')
Blit-Scaled $c1 $sgB 34 416 4; $g1.DrawRectangle($pFrame, 34, 416, 176, 96)
$g1.DrawString('Pitch = 18px (16px slot + 2px #CBCCD4)', $fTiny, $bWhite, 224, 418)
$g1.DrawString('Outer group frame = 1px #F2F2F2', $fTiny, $bWhite, 224, 436)
$g1.DrawString('Slot top shadow   = 1px #9A9FB4', $fTiny, $bWhite, 224, 454)
$g1.DrawString('Slot fill         = 15px #ADB0C4', $fTiny, $bWhite, 224, 472)
$g1.DrawString('Hover border      = #DAFFFF (0xFFDAFFFF)', $fTiny, $bCyan, 224, 490)
$g1.DrawString('Hover fill        = 0x669CEFFF', $fTiny, $bCyan, 224, 506)
$sgB.Dispose()

# Card D: 3-ramp palette swatches
$g1.FillRectangle($bCard, 530, 374, 490, 166); $g1.DrawRectangle($pFrame, 530, 374, 490, 166)
$g1.DrawString('THREE CORE COLOR RAMPS (SLATE / CYAN / FLUIX)', $fLbl, $bCyan, 544, 386)
Draw-Swatch $g1 546 414 '#F2F2F2' 'Highlight / icon'
Draw-Swatch $g1 546 435 '#CBCCD4' 'Panel fill'
Draw-Swatch $g1 546 456 '#ADB0C4' 'Slot fill / rim'
Draw-Swatch $g1 546 477 '#9A9FB4' 'Btn / viewport'
Draw-Swatch $g1 546 498 '#878FA5' 'Lip / muted txt'
Draw-Swatch $g1 780 414 '#696D88' 'Skirt / shadow'
Draw-Swatch $g1 780 435 '#4D4D67' 'Icon shadow'
Draw-Swatch $g1 780 456 '#413F54' 'Outline / text'
Draw-Swatch $g1 780 477 '#9CD3FF' 'Certus Cyan'
Draw-Swatch $g1 780 498 '#915DCD' 'Fluix Violet'

$g1.Dispose()
$c1.Save((Join-Path $OutDir 'clean_gui_primitives.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$c1.Dispose()

# =============================================================================
# 2. clean_widgets_and_icons.png (1040 x 580)
# =============================================================================
$c2 = New-Object System.Drawing.Bitmap(1040, 580, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g2 = [System.Drawing.Graphics]::FromImage($c2)
$g2.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::ClearTypeGridFit
$g2.Clear($bgDark)
Draw-Header $g2 1040 'CLEAN-ROOM ANCHOR 2  //  KEYCAP WIDGETS, TOOLBAR & 16x16 ICON RULES' 'Normal raised -> Hover cyan (y+1) -> Disabled flat (y+2)  |  Monochrome silhouettes keep contrast on BOTH gray and cyan.'

# Card 1: Buttons 3 states
$g2.FillRectangle($bCard, 20, 68, 1000, 146); $g2.DrawRectangle($pFrame, 20, 68, 1000, 146)
$g2.DrawString('AE2Button KEYCAP 3-STATE (3px 9-slice, shown at 2x)', $fLbl, $bCyan, 36, 80)
$btnB = New-Object System.Drawing.Bitmap(120, 20, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
foreach ($spec in @(@('normal',36,'NORMAL (yOffset=1, #F2F2F2)','#F2F2F2',0), @('hover',360,'HOVER (yOffset=0, #517497)','#517497',2), @('disabled',684,'DISABLED (yOffset=-1, #413F54)','#413F54',4))) {
    $btnB.Dispose()
    $btnB = New-Object System.Drawing.Bitmap(120, 20, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    Draw-AEButton $btnB 0 0 120 20 $spec[0]
    Draw-Checker $g2 $spec[1] 112 240 40 8
    Blit-Scaled $c2 $btnB $spec[1] 112 2
    $g2.DrawString('Reset', $fLbl, (New-Object System.Drawing.SolidBrush((C $spec[3]))), $spec[1] + 98, 122 + $spec[4])
    $g2.DrawString($spec[2], $fTiny, $bWhite, $spec[1], 162)
}
$btnB.Dispose()
$g2.DrawString('Keycap height 20px. Keep button text short and shadowless; prefer left toolbar icon buttons for toggles.', $fTiny, $bMuted, 36, 186)

# Card 2: Toolbar tray + 18x20 buttons + 4 original icons
$g2.FillRectangle($bCard, 20, 230, 520, 174); $g2.DrawRectangle($pFrame, 20, 230, 520, 174)
$g2.DrawString('LEFT TOOLBAR (18x20 buttons + 22px pitch + tray, 3x)', $fLbl, $bCyan, 36, 242)
$tbB = New-Object System.Drawing.Bitmap(148, 30, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
# Draw small tray background slice
Draw-Panel $tbB 2 2 24 26
Draw-ToolbarBtn $tbB 5 5 'normal'
Draw-IconGrid $tbB $IC_POWER 6 6 $P_HI $P_SH (C '#7ED27D')
Draw-ToolbarBtn $tbB 34 5 'focus'
Draw-IconGrid $tbB $IC_GLOW 35 6 $P_HI $P_SH (C '#E8C64B')
Draw-ToolbarBtn $tbB 63 5 'hover'
Draw-IconGrid $tbB $IC_PANO 64 7 $P_HI $P_SH $P_CY
Draw-ToolbarBtn $tbB 92 5 'normal'
Draw-IconGrid $tbB $IC_NV 93 6 $P_HI $P_SH $P_CY 0.5
Draw-ToolbarBtn $tbB 121 5 'normal'
Draw-IconGrid $tbB $IC_NV 122 6 $P_HI $P_SH $P_CY
Blit-Scaled $c2 $tbB 36 270 3
$tbB.Dispose()
$g2.DrawString('Tray +', $fTiny, $bMuted, 36, 364)
$g2.DrawString('Power', $fTiny, $bWhite, 36, 376)
$g2.DrawString('Focus', $fTiny, $bCyan, 134, 364)
$g2.DrawString('(Glow)', $fTiny, $bWhite, 134, 376)
$g2.DrawString('Hover y+1', $fTiny, $bCyan, 222, 364)
$g2.DrawString('(Pano)', $fTiny, $bWhite, 222, 376)
$g2.DrawString('Disabled', $fTiny, $bMuted, 310, 364)
$g2.DrawString('White 50%', $fTiny, $bWhite, 310, 376)
$g2.DrawString('Active', $fTiny, $bWhite, 400, 364)
$g2.DrawString('(NV)', $fTiny, $bWhite, 400, 376)

# Card 3: AECheckbox & Scrollers
$g2.FillRectangle($bCard, 560, 230, 460, 174); $g2.DrawRectangle($pFrame, 560, 230, 460, 174)
$g2.DrawString('AECheckbox (I/O TOGGLE) & SCROLLERS (3x)', $fLbl, $bCyan, 576, 242)
$wB = New-Object System.Drawing.Bitmap(130, 32, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
Draw-Toggle $wB 2 2 $false
Draw-Toggle $wB 2 18 $true
Draw-Radio $wB 34 1 $false
Draw-Radio $wB 34 17 $true
Draw-Scroller $wB 64 4 12 15 $false
Draw-Scroller $wB 84 4 12 15 $true
Draw-Scroller $wB 106 4 7 15 $false
Blit-Scaled $c2 $wB 576 276 3
$wB.Dispose()
$g2.DrawString('22x12 Toggle', $fTiny, $bWhite, 576, 376)
$g2.DrawString('14x14 Radio', $fTiny, $bWhite, 672, 376)
$g2.DrawString('big_scroller', $fTiny, $bWhite, 760, 376)
$g2.DrawString('small 7x15', $fTiny, $bWhite, 882, 376)

# Card 4: TextField + Fluix progress bar
$g2.FillRectangle($bCard, 20, 420, 1000, 140); $g2.DrawRectangle($pFrame, 20, 420, 1000, 140)
$g2.DrawString('AETextField (MAX 128px WIDTH, h=12px)  &  FLUIX PROGRESS BAR', $fLbl, $bCyan, 36, 432)
$tfB = New-Object System.Drawing.Bitmap(128, 36, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
Draw-TextField $tfB 0 0 128 $false
Draw-TextField $tfB 0 14 128 $true
Blit-Scaled $c2 $tfB 36 462 2
$tfB.Dispose()
$g2.DrawString('Editable / Focused (h=12, #696D88 shadow + #9A9FB4 fill)', $fTiny, $bWhite, 306, 468)
$g2.DrawString('Disabled (h=12, #413F54 shadow + #4D4D67 fill)', $fTiny, $bMuted, 306, 496)
$g2.DrawString('Hard width cap: AETextField background clamps at 128px!', $fTiny, $bGold, 306, 524)

# Fluix progress bar ramp
$pbB = New-Object System.Drawing.Bitmap(6, 18, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
Draw-Frame1 $pbB 0 0 6 18 $P_HI
$fCols = @('#373B72','#6054A6','#915DCD','#B06FDD','#FF80D7')
for ($i=0; $i -lt 5; $i++) {
    $y0 = 14 - $i * 3
    Fill-R $pbB 1 $y0 4 2 (C $fCols[$i])
    Fill-R $pbB 1 ($y0 + 2) 4 1 (C '#262B54')
}
Blit-Scaled $c2 $pbB 724 462 4
$pbB.Dispose()
$g2.DrawString('Fluix Energy / Progress Ramp:', $fTiny, $bPink, 764, 462)
$fx = 764
foreach ($hx in $fCols) {
    $br = New-Object System.Drawing.SolidBrush((C $hx))
    $g2.FillRectangle($br, $fx, 482, 40, 18); $g2.DrawRectangle($pFrame, $fx, 482, 40, 18)
    $g2.DrawString($hx, $fTiny, $bMuted, $fx - 2, 504)
    $fx += 47; $br.Dispose()
}

$g2.Dispose()
$c2.Save((Join-Path $OutDir 'clean_widgets_and_icons.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$c2.Dispose()

# =============================================================================
# 3. clean_screen_layouts.png (1080 x 680) - Alignment & Equal Spacing Masterclass
# =============================================================================
$c3 = New-Object System.Drawing.Bitmap(1080, 680, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g3 = [System.Drawing.Graphics]::FromImage($c3)
$g3.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::ClearTypeGridFit
$g3.Clear($bgDark)
Draw-Header $g3 1080 'CLEAN-ROOM ANCHOR 3  //  GUI ALIGNMENT & EQUAL-SPACING MASTERCLASS' 'Symmetric outer margins  |  18px slot pitch  |  22px toolbar pitch  |  Shared row centerlines  |  11px label offset'

# 4 cards (510 x 292)
$cardCoords = @(@(20,68), @(550,68), @(20,374), @(550,374))
foreach ($cc in $cardCoords) { $g3.FillRectangle($bCard, $cc[0], $cc[1], 510, 292); $g3.DrawRectangle($pFrame, $cc[0], $cc[1], 510, 292) }

# Layout 1: 176x168 standard machine w/ inventory (1x preview centered nicely at 1.25x -> integer 1x + rulers or 1x clean? Use 1x? Let's draw crisp 1x? Better: 1.5x Nearest? Actually 176x168 fits at 1.35 or crisp 1x with wide labels! Let's shrink vertical scale? No, exact 1x is tiny; use height 1.5x? Wait: 176*1.3=228. Use 1x integer? No, 168 * 1.4 = 235 -> use NearestNeighbor drawimage 1.3x? Even better: 2x fits if canvas is taller OR use 1x integer for 176? 176px wide fits at 1x? Too small. Make clean_screen_layouts.png 1080x820 and use crisp 2x? 176x168@1.5 = 264x252? Card is 510x292 so 176x168@1.4 fits easily; let's use exact NearestNeighbor DrawImage at 1.4x or 1.5x? 168*1.5 = 252 -> fits 292 card with 40px header room!)
function Draw-LayoutThumb($g, $src, [int]$dx, [int]$dy, [double]$scale) {
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
    $g.PixelOffsetMode   = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
    $g.DrawImage($src, [System.Drawing.Rectangle]::new($dx, $dy, [int]($src.Width*$scale), [int]($src.Height*$scale)))
}

# 1. Machine + Inventory (176x168)
$g3.DrawString('1. STANDARD MACHINE + INVENTORY (176x168)', $fLbl, $bCyan, 36, 80)
$l1 = New-Object System.Drawing.Bitmap(176, 168, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
Draw-Panel $l1 0 0 176 168
Draw-SlotGrid $l1 8 84 9 3
Draw-SlotGrid $l1 8 142 9 1
Draw-LayoutThumb $g3 $l1 38 110 1.4
$l1.Dispose()
$g3.DrawString('KEY RULERS:', $fTiny, $bGold, 304, 114)
$g3.DrawString('title: left 8, top 6', $fTiny, $bWhite, 304, 134)
$g3.DrawString('inv frame L/R: 7px / 7px', $fTiny, $bCyan, 304, 152)
$g3.DrawString('inv <-> hotbar gap: 4px', $fTiny, $bCyan, 304, 170)
$g3.DrawString('hotbar <-> bottom hi: 5px', $fTiny, $bWhite, 304, 188)
$g3.DrawString('inv title: bottom 95', $fTiny, $bWhite, 304, 206)
$g3.DrawString('inv slots: bottom 84', $fTiny, $bWhite, 304, 224)
$g3.DrawString('hotbar slots: bottom 26', $fTiny, $bWhite, 304, 242)

# 2. Viewport + Scrollbar (195x157)
$g3.DrawString('2. VIEWPORT + SCROLLBAR (195x157)', $fLbl, $bCyan, 566, 80)
$l2 = New-Object System.Drawing.Bitmap(195, 157, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
Draw-Panel $l2 0 0 195 157
Draw-Recessed $l2 8 22 162 120 $P_SS
Draw-Recessed $l2 175 22 12 120 $P_BG
Draw-Scroller $l2 175 28 12 15 $false
Draw-LayoutThumb $g3 $l2 566 114 1.3
$l2.Dispose()
$g3.DrawString('KEY RULERS:', $fTiny, $bGold, 836, 114)
$g3.DrawString('list: x=8, w=162', $fTiny, $bWhite, 836, 134)
$g3.DrawString('gap to scroll: 5px', $fTiny, $bCyan, 836, 152)
$g3.DrawString('scroll track: w=12', $fTiny, $bWhite, 836, 170)
$g3.DrawString('right margin: 8px', $fTiny, $bCyan, 836, 188)
$g3.DrawString('thumb: big_scroller 12x15', $fTiny, $bWhite, 836, 206)

# 3. Camera / Monitor Panel (210x158 + Left Toolbar)
$g3.DrawString('3. TOOLBAR + 16:9 VIEWPORT + BAR (210x158)', $fLbl, $bCyan, 36, 386)
$l3 = New-Object System.Drawing.Bitmap(236, 158, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
Draw-Panel $l3 4 0 23 94
for ($i=0; $i -lt 4; $i++) { Draw-ToolbarBtn $l3 6 (3 + $i*22) ($(if($i -eq 0){'focus'}else{'normal'})) }
Draw-Panel $l3 26 0 210 158
Draw-Recessed $l3 34 19 194 110 (C '#1B1F2E')
Draw-Recessed $l3 34 134 146 17 $P_SS
Fill-R $l3 35 137 64 13 (C '#7DA9D2')
Draw-Scroller $l3 96 135 12 15 $false
Draw-AEButton $l3 184 133 44 20 'normal'
Draw-LayoutThumb $g3 $l3 32 426 1.15
$l3.Dispose()
$g3.DrawString('KEY RULERS:', $fTiny, $bGold, 318, 426)
$g3.DrawString('toolbar pitch: 22px', $fTiny, $bCyan, 318, 446)
$g3.DrawString('16:9 feed: 192x108', $fTiny, $bWhite, 318, 464)
$g3.DrawString('viewport L/R: 8px / 8px', $fTiny, $bCyan, 318, 482)
$g3.DrawString('bar gap below vp: 4px', $fTiny, $bWhite, 318, 500)
$g3.DrawString('slider h=17 <-> btn h=20', $fTiny, $bGold, 318, 518)
$g3.DrawString('shared yCenter = 142.5', $fTiny, $bCyan, 318, 536)
$g3.DrawString('slider <-> btn gap: 4px', $fTiny, $bWhite, 318, 554)

# 4. Settings Dialog (200x140 + corner back tab)
$g3.DrawString('4. SETTINGS DIALOG + CORNER TAB (200x140)', $fLbl, $bCyan, 566, 386)
$l4 = New-Object System.Drawing.Bitmap(200, 146, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
Draw-Panel $l4 0 6 200 140
Draw-AEButton $l4 176 1 20 20 'normal'
Draw-Toggle $l4 10 32 $true
Draw-Toggle $l4 10 52 $false
Draw-Toggle $l4 10 72 $true
Draw-Radio $l4 10 100 $true
Draw-Radio $l4 95 100 $false
Draw-Toggle $l4 10 120 $false
Draw-LayoutThumb $g3 $l4 566 420 1.25
$l4.Dispose()
$g3.DrawString('KEY RULERS:', $fTiny, $bGold, 836, 426)
$g3.DrawString('back tab: left W-24', $fTiny, $bCyan, 836, 446)
$g3.DrawString('back tab: top -5, 20x20', $fTiny, $bWhite, 836, 464)
$g3.DrawString('toggle row step: 20px', $fTiny, $bCyan, 836, 482)
$g3.DrawString('radio col: x=10 / x=95', $fTiny, $bWhite, 836, 500)
$g3.DrawString('section gap: 11px above', $fTiny, $bWhite, 836, 518)
$g3.DrawString('generatedBackground', $fTiny, $bMuted, 836, 536)

$g3.Dispose()
$c3.Save((Join-Path $OutDir 'clean_screen_layouts.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$c3.Dispose()

# =============================================================================
# 4. clean_blocks_cables_items.png (1080 x 600) - External Art Motifs (100% MIT)
# =============================================================================
$c4 = New-Object System.Drawing.Bitmap(1080, 600, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g4 = [System.Drawing.Graphics]::FromImage($c4)
$g4.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::ClearTypeGridFit
$g4.Clear($bgDark)
Draw-Header $g4 1080 'CLEAN-ROOM ANCHOR 4  //  EXTERNAL ART MOTIFS (BLOCKS, CABLES, PARTS, ITEMS)' '100% original procedural motifs illustrating fixed pairings: split chassis, 8x8 Fluix socket, 5-tier cables, addon themes.'

function Make-Tile([scriptblock]$fn) {
    $b = New-Object System.Drawing.Bitmap(16, 16, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    & $fn $b
    return $b
}
function Draw-CleanTile($g, $dst, $bmp, [int]$x, [int]$y, [int]$sc, [string]$lbl, $col) {
    Draw-Checker $g $x $y ($bmp.Width*$sc) ($bmp.Height*$sc) 8
    Blit-Scaled $dst $bmp $x $y $sc
    $g.DrawRectangle($pFrame, $x, $y, $bmp.Width*$sc, $bmp.Height*$sc)
    $g.DrawString($lbl, $fTiny, $col, $x, $y + $bmp.Height*$sc + 4)
}

# Row 1: Split chassis + ME Fluix backplane socket
$g4.FillRectangle($bCard, 20, 68, 1040, 164); $g4.DrawRectangle($pFrame, 20, 68, 1040, 164)
$g4.DrawString('FIXED PAIRING A: HORIZONTAL MACHINE CHASSIS (y=9 beltline) + 8x8 ME FLUIX BACKPLANE CONNECTOR', $fLbl, $bCyan, 36, 80)

$tTop = Make-Tile { param($b)
    Fill-R $b 0 0 16 16 $P_HI; Draw-Frame1 $b 1 1 14 14 $P_OUT; Draw-Frame1 $b 2 2 12 12 $P_HI
    Fill-R $b 3 3 10 10 (C '#DEDFE3'); Fill-R $b 5 4 6 2 $P_OUT; Fill-R $b 6 4 4 1 $P_CY; Fill-R $b 6 5 4 1 (C '#6BA8DE')
}
$tFront = Make-Tile { param($b)
    Fill-R $b 0 0 16 1 $P_HI; Fill-R $b 0 1 16 8 (C '#DEDFE3'); Fill-R $b 0 8 16 1 $P_BG
    Fill-R $b 0 9 16 1 $P_LIP; Fill-R $b 0 10 16 5 (C '#B3B6C6'); Fill-R $b 0 15 16 1 (C '#787E97')
    Fill-R $b 3 2 10 5 (C '#262B54'); Fill-R $b 4 3 8 3 (C '#181B33')
    $b.SetPixel(5,4,$P_CY); $b.SetPixel(6,3,$P_CYHI); $b.SetPixel(7,4,$P_CY); $b.SetPixel(9,3,(C '#6BA8DE')); $b.SetPixel(10,4,$P_CY)
    Fill-R $b 3 11 3 3 $P_OUT; $b.SetPixel(4,11,$P_FL1); $b.SetPixel(4,12,$P_FL3); $b.SetPixel(4,13,$P_FL4)
    Fill-R $b 8 11 6 1 $P_OUT; Fill-R $b 8 12 6 1 $P_SS; Fill-R $b 8 13 6 1 $P_OUT
}
$tWest = Make-Tile { param($b)
    Fill-R $b 0 0 16 1 $P_HI; Fill-R $b 0 1 16 8 (C '#DEDFE3'); Fill-R $b 0 8 16 1 $P_BG
    Fill-R $b 0 9 16 1 $P_LIP; Fill-R $b 0 10 16 5 (C '#B3B6C6'); Fill-R $b 0 15 16 1 (C '#787E97')
    Fill-R $b 2 4 3 2 $P_SH; $b.SetPixel(3,4,$P_CYHI); $b.SetPixel(4,4,$P_CY)
    Fill-R $b 11 11 5 1 $P_OUT; Fill-R $b 11 12 5 1 $P_SS; Fill-R $b 11 13 5 1 $P_OUT
}
$tBack = Make-Tile { param($b)
    Fill-R $b 0 0 16 1 $P_HI; Fill-R $b 0 1 16 8 (C '#DEDFE3'); Fill-R $b 0 8 16 1 $P_BG
    Fill-R $b 0 9 16 1 (C '#787E97'); Fill-R $b 0 10 16 5 (C '#B3B6C6'); Fill-R $b 0 15 16 1 (C '#787E97')
    Fill-R $b 0 11 3 1 $P_OUT; Fill-R $b 0 13 3 1 $P_OUT; Fill-R $b 13 11 3 1 $P_OUT; Fill-R $b 13 13 3 1 $P_OUT
    Fill-R $b 4 3 8 8 $P_OUT; Draw-Frame1 $b 5 4 6 6 $P_FL3; $b.SetPixel(5,4,$P_FL1); $b.SetPixel(6,4,$P_FL2); $b.SetPixel(10,9,$P_FL4)
    Fill-R $b 6 5 4 4 $P_OUT; $b.SetPixel(7,6,$P_FL1); $b.SetPixel(8,6,$P_FL2); $b.SetPixel(7,7,$P_FL3); $b.SetPixel(8,7,$P_FL4)
}
$tBot = Make-Tile { param($b)
    Fill-R $b 0 0 16 16 (C '#787E97'); Draw-Frame1 $b 1 1 14 14 $P_OUT; Draw-Frame1 $b 2 2 12 12 (C '#BFC1CD')
    Fill-R $b 3 3 10 10 (C '#B3B6C6'); $b.SetPixel(4,4,$P_SK); $b.SetPixel(11,4,$P_SK); $b.SetPixel(4,11,$P_SK); $b.SetPixel(11,11,$P_SK)
    Fill-R $b 6 6 4 4 $P_SS
}
Draw-CleanTile $g4 $c4 $tTop   36  108 5 'top (up)' $bWhite
Draw-CleanTile $g4 $c4 $tFront 140 108 5 'front (north)' $bCyan
Draw-CleanTile $g4 $c4 $tWest  244 108 5 'west (E=mirror)' $bWhite
Draw-CleanTile $g4 $c4 $tBack  348 108 5 'back (ME sock)' $bPink
Draw-CleanTile $g4 $c4 $tBot   452 108 5 'bottom (down)' $bWhite
$g4.DrawRectangle($pPink, 368, 123, 40, 40)
$g4.DrawString('RULES: 4 horizontal facings only (x-rot=0, OrientationStrategies.horizontalFacing()).', $fTiny, $bWhite, 558, 114)
$g4.DrawString('east(x,y) == west(15-x,y). Rear vents y=11,13 wrap seamlessly across corners.', $fTiny, $bMuted, 558, 134)
$g4.DrawString('Reuse the 8x8 Fluix socket (x=4..11, y=3..10) on machine backs connecting to ME.', $fTiny, $bPink, 558, 154)
$g4.DrawString('Separate emissive lights into *_light.png when supporting dynamic states.', $fTiny, $bMuted, 558, 174)
foreach ($t in @($tTop,$tFront,$tWest,$tBack,$tBot)) { $t.Dispose() }

# Row 2 left: Semantic Core-Swap + Addon Theme Variants
$g4.FillRectangle($bCard, 20, 248, 510, 162); $g4.DrawRectangle($pFrame, 20, 248, 510, 162)
$g4.DrawString('FIXED PAIRING B: CORE-SWAP & ADDON THEMES (5x)', $fLbl, $bCyan, 36, 260)
function Make-CoreTile($outer, $inner, $c1, $c2, $c3) {
    return Make-Tile { param($b)
        Fill-R $b 0 0 16 16 $outer; Draw-Frame1 $b 1 1 14 14 $inner
        Fill-R $b 3 3 10 10 $c1; Draw-Frame1 $b 4 4 8 8 $c2; Fill-R $b 6 6 4 4 $c3
    }
}
$m1 = Make-CoreTile $P_HI $P_OUT $P_CY (C '#6BA8DE') (C '#3C5F80')
$m2 = Make-CoreTile $P_HI $P_OUT (C '#E8C64B') (C '#DEA83C') (C '#B78323')
$m3 = Make-CoreTile (C '#58607C') (C '#171A26') (C '#5EEAD4') (C '#14B8A6') (C '#0F766E')
$m4 = Make-CoreTile $P_HI $P_OUT (C '#7DA9D2') (C '#E8C64B') (C '#413F54')
Draw-CleanTile $g4 $c4 $m1 36  288 5 'Data / Cyan' $bCyan
Draw-CleanTile $g4 $c4 $m2 152 288 5 'Pattern / Gold' $bGold
$bTeal = New-Object System.Drawing.SolidBrush((C '#5EEAD4'))
$bGrn  = New-Object System.Drawing.SolidBrush((C '#7ED27D'))
Draw-CleanTile $g4 $c4 $m3 268 288 5 'Quantum-Dark' $bTeal
Draw-CleanTile $g4 $c4 $m4 384 288 5 'Bridge Dual' $bWhite
$g4.DrawString('Same nested frame; swap core hue to express domain or addon identity.', $fTiny, $bMuted, 36, 390)
foreach ($t in @($m1,$m2,$m3,$m4)) { $t.Dispose() }

# Row 2 right: 5-tier Cable Cross-Sections (conceptual clean-room)
$g4.FillRectangle($bCard, 550, 248, 510, 162); $g4.DrawRectangle($pFrame, 550, 248, 510, 162)
$g4.DrawString('5-TIER CABLE CROSS-SECTIONS (PROGRESSION, 5x)', $fLbl, $bCyan, 566, 260)
$cb1 = Make-Tile { param($b) Fill-R $b 6 0 4 16 $P_FL3; Fill-R $b 0 6 16 4 $P_FL3; Fill-R $b 7 0 2 16 $P_FL2; Fill-R $b 0 7 16 2 $P_FL2; Fill-R $b 6 6 4 4 $P_FL1 }
$cb2 = Make-Tile { param($b) Fill-R $b 5 0 6 16 (C '#1F2221'); Fill-R $b 0 5 16 6 (C '#1F2221'); Fill-R $b 6 0 4 16 $P_FL4; Fill-R $b 0 6 16 4 $P_FL4; Fill-R $b 7 0 2 16 $P_FL3; Fill-R $b 0 7 16 2 $P_FL3; Fill-R $b 6 6 4 4 (C '#2D2F2D') }
$cb3 = Make-Tile { param($b) Fill-R $b 5 0 6 16 (C '#1F2221'); Fill-R $b 0 5 16 6 (C '#1F2221'); Fill-R $b 6 0 4 16 $P_FL4; Fill-R $b 0 6 16 4 $P_FL4; Fill-R $b 7 1 2 14 $P_CY; Fill-R $b 1 7 14 2 $P_CY; Fill-R $b 6 6 4 4 (C '#2D2F2D'); Fill-R $b 7 7 2 2 $P_HI }
$cb4 = Make-Tile { param($b) Fill-R $b 3 0 10 16 (C '#1F2221'); Fill-R $b 0 3 16 10 (C '#1F2221'); Fill-R $b 4 0 8 16 (C '#2D2F2D'); Fill-R $b 0 4 16 8 (C '#2D2F2D'); Fill-R $b 5 0 6 16 $P_FL4; Fill-R $b 0 5 16 6 $P_FL4; Fill-R $b 5 5 6 6 (C '#1F2221') }
$cb5 = Make-Tile { param($b) Fill-R $b 3 0 10 16 (C '#1F2221'); Fill-R $b 0 3 16 10 (C '#1F2221'); Fill-R $b 4 0 8 16 $P_FL4; Fill-R $b 0 4 16 8 $P_FL4; Fill-R $b 6 1 1 14 $P_CY; Fill-R $b 9 1 1 14 $P_FL1; Fill-R $b 1 6 14 1 $P_CY; Fill-R $b 1 9 14 1 $P_FL1; Fill-R $b 5 5 6 6 (C '#2D2F2D'); Fill-R $b 7 7 2 2 $P_HI }
Draw-CleanTile $g4 $c4 $cb1 566 288 5 'glass' $bWhite
Draw-CleanTile $g4 $c4 $cb2 664 288 5 'covered' $bWhite
Draw-CleanTile $g4 $c4 $cb3 762 288 5 'smart' $bCyan
Draw-CleanTile $g4 $c4 $cb4 860 288 5 'dense_cov' $bWhite
Draw-CleanTile $g4 $c4 $cb5 958 288 5 'dense_smt' $bPink
$g4.DrawString('Charcoal rubber (#1F2221/#2D2F2D) boosts contrast for glowing channel strips.', $fTiny, $bMuted, 566, 390)
foreach ($t in @($cb1,$cb2,$cb3,$cb4,$cb5)) { $t.Dispose() }

# Row 3: Upgrade Card template + 3-layer terminal + Cell + LED
$g4.FillRectangle($bCard, 20, 426, 1040, 154); $g4.DrawRectangle($pFrame, 20, 426, 1040, 154)
$g4.DrawString('FIXED PAIRING C: UPGRADE CARD SHELLS (BASIC GOLD vs ADV CYAN), 3-LAYER TERMINAL & CELL+LED', $fLbl, $bCyan, 36, 438)

function Make-Card($pinCol, $pinDk) {
    return Make-Tile { param($b)
        Fill-R $b 2 2 11 12 $P_OUT; Fill-R $b 3 3 9 10 (C '#CBCCD4'); Fill-R $b 4 4 7 8 (C '#DEDFE3')
        # Pins right
        Fill-R $b 13 4 2 2 $pinCol; Fill-R $b 13 7 2 2 $pinCol; Fill-R $b 13 10 2 2 $pinDk
        # Bottom-left red caps
        $b.SetPixel(4,11,(C '#D73E42')); $b.SetPixel(6,11,(C '#D73E42'))
        # Center glyph placeholder
        Fill-R $b 6 6 3 3 $P_SH
    }
}
$uc1 = Make-Card (C '#E8C64B') (C '#B78323')
$uc2 = Make-Card $P_CY (C '#3C6C9C')
Draw-CleanTile $g4 $c4 $uc1 36  458 5 'Basic (gold)' $bGold
Draw-CleanTile $g4 $c4 $uc2 146 458 5 'Adv (cyan)' $bCyan

# 3-layer terminal diagram
$tmD = Make-Tile { param($b) Fill-R $b 2 2 12 12 $P_OUT; Fill-R $b 3 3 10 10 (C '#262B54') }
$tmM = Make-Tile { param($b) Fill-R $b 3 3 10 10 (C '#3C6C9C') }
$tmB = Make-Tile { param($b) Fill-R $b 4 5 8 2 $P_HI; Fill-R $b 4 9 8 2 $P_CY }
$tmC = Make-Tile { param($b)
    Fill-R $b 2 2 12 12 $P_OUT; Fill-R $b 3 3 10 10 (C '#262B54'); Fill-R $b 4 4 8 8 (C '#3C6C9C')
    Fill-R $b 4 5 8 2 $P_HI; Fill-R $b 4 9 8 2 $P_CY
}
Draw-CleanTile $g4 $c4 $tmD 286 458 5 '_dark' $bMuted
$g4.DrawString('+', $fTitle, $bMuted, 370, 488)
Draw-CleanTile $g4 $c4 $tmM 390 458 5 '_medium' $bWhite
$g4.DrawString('+', $fTitle, $bMuted, 474, 488)
Draw-CleanTile $g4 $c4 $tmB 494 458 5 '_bright' $bCyan
$g4.DrawString('=', $fTitle, $bCyan, 578, 488)
Draw-CleanTile $g4 $c4 $tmC 598 458 5 'composite' $bCyan

# Storage cell housing + separate LED layer
$scH = Make-Tile { param($b)
    Fill-R $b 3 4 10 9 $P_OUT; Fill-R $b 4 5 8 7 (C '#CBCCD4'); Fill-R $b 5 6 6 5 (C '#9A9FB4')
}
$scL = Make-Tile { param($b)
    Fill-R $b 5 6 2 2 (C '#7ED27D'); Fill-R $b 8 6 2 2 $P_CY
}
Draw-CleanTile $g4 $c4 $scH 764 458 5 'cell_housing' $bWhite
$g4.DrawString('+', $fTitle, $bMuted, 848, 488)
Draw-CleanTile $g4 $c4 $scL 868 458 5 '*_led.png' $bGrn

$g4.DrawString('1px dark indigo/black outline on all items. Swap card glyph or LED layer instead of redrawing shells.', $fTiny, $bMuted, 36, 563)
foreach ($t in @($uc1,$uc2,$tmD,$tmM,$tmB,$tmC,$scH,$scL)) { $t.Dispose() }

$g4.Dispose()
$c4.Save((Join-Path $OutDir 'clean_blocks_cables_items.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$c4.Dispose()

Write-Output "GENERATED 4 CLEAN-ROOM MIT ANCHORS IN $OutDir"
Get-ChildItem $OutDir -Filter 'clean_*.png' | Select-Object Name, Length

# Build and validate 16x16 AE2-style icon atlases (auto-shadow, centerY check, dual-backdrop preview).
# BUILD MODE:   -SpecJson <spec.json> -OutAtlas <atlas.png> [-OutPreview <preview.png>] [-Scale 4]
# INSPECT MODE: -InputPng <atlas.png> -OutPreview <preview.png> [-Coords "0,0;16,0"] [-Scale 4]
# Pure ASCII PowerShell 5.1, zero external dependencies.
param(
    [string]$SpecJson = '',
    [string]$OutAtlas = '',
    [string]$InputPng = '',
    [string]$OutPreview = '',
    [string]$Coords = '',
    [int]$Scale = 4
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

function C([string]$hex, [int]$a = 255) {
    $h = $hex.TrimStart('#')
    return [System.Drawing.Color]::FromArgb($a, [Convert]::ToInt32($h.Substring(0,2),16), [Convert]::ToInt32($h.Substring(2,2),16), [Convert]::ToInt32($h.Substring(4,2),16))
}

function Fill-Rect($bmp, [int]$x, [int]$y, [int]$w, [int]$h, $col) {
    $x1 = [Math]::Max(0, $x); $y1 = [Math]::Max(0, $y)
    $x2 = [Math]::Min($bmp.Width, ($x + $w)); $y2 = [Math]::Min($bmp.Height, ($y + $h))
    for ($yy = $y1; $yy -lt $y2; $yy++) {
        for ($xx = $x1; $xx -lt $x2; $xx++) {
            $bmp.SetPixel($xx, $yy, $col)
        }
    }
}

function Draw-Frame1($bmp, [int]$x, [int]$y, [int]$w, [int]$h, $col) {
    Fill-Rect $bmp $x $y $w 1 $col
    Fill-Rect $bmp $x ($y + $h - 1) $w 1 $col
    Fill-Rect $bmp $x $y 1 $h $col
    Fill-Rect $bmp ($x + $w - 1) $y 1 $h $col
}

function Draw-Keycap18x20($bmp, [int]$x, [int]$y, [string]$kind) {
    Draw-Frame1 $bmp $x $y 18 20 (C '#413F54')
    if ($kind -eq 'cyan') {
        Fill-Rect $bmp ($x + 1) ($y + 1) 16 16 (C '#DAFFFF')
        Fill-Rect $bmp ($x + 2) ($y + 2) 14 14 (C '#9CD3FF')
        Fill-Rect $bmp ($x + 1) ($y + 17) 16 2 (C '#708CBA')
    } else {
        Fill-Rect $bmp ($x + 1) ($y + 1) 16 15 (C '#ADB0C4')
        Fill-Rect $bmp ($x + 2) ($y + 2) 14 13 (C '#9A9FB4')
        Fill-Rect $bmp ($x + 1) ($y + 16) 16 3 (C '#696D88')
    }
}

function Blit-Scaled($dst, $src, [int]$sx, [int]$sy, [int]$sw, [int]$sh, [int]$dx, [int]$dy, [int]$scale) {
    for ($ry = 0; $ry -lt $sh; $ry++) {
        for ($rx = 0; $rx -lt $sw; $rx++) {
            $px = $src.GetPixel(($sx + $rx), ($sy + $ry))
            if ($px.A -eq 0) { continue }
            $a = $px.A / 255.0
            for ($yy = 0; $yy -lt $scale; $yy++) {
                for ($xx = 0; $xx -lt $scale; $xx++) {
                    $tx = $dx + ($rx * $scale) + $xx
                    $ty = $dy + ($ry * $scale) + $yy
                    if ($tx -lt 0 -or $ty -lt 0 -or $tx -ge $dst.Width -or $ty -ge $dst.Height) { continue }
                    if ($a -ge 0.999) {
                        $dst.SetPixel($tx, $ty, [System.Drawing.Color]::FromArgb(255, $px.R, $px.G, $px.B))
                    } else {
                        $bg = $dst.GetPixel($tx, $ty)
                        $nr = [int][Math]::Round($px.R * $a + $bg.R * (1.0 - $a))
                        $ng = [int][Math]::Round($px.G * $a + $bg.G * (1.0 - $a))
                        $nb = [int][Math]::Round($px.B * $a + $bg.B * (1.0 - $a))
                        $dst.SetPixel($tx, $ty, [System.Drawing.Color]::FromArgb(255, $nr, $ng, $nb))
                    }
                }
            }
        }
    }
}

function Draw-KeycapScaled($dst, [int]$x, [int]$y, [int]$scale, [string]$kind) {
    $mini = New-Object System.Drawing.Bitmap(18, 20, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    try {
        Draw-Keycap18x20 $mini 0 0 $kind
        Blit-Scaled $dst $mini 0 0 18 20 $x $y $scale
    } finally {
        $mini.Dispose()
    }
}

function Inspect-IconCell($bmp, [int]$ox, [int]$oy, [string]$name) {
    $minX = 16; $minY = 16; $maxX = -1; $maxY = -1; $count = 0
    for ($y = 0; $y -lt 16; $y++) {
        for ($x = 0; $x -lt 16; $x++) {
            $px = $bmp.GetPixel(($ox + $x), ($oy + $y))
            if ($px.A -gt 0) {
                $count++
                if ($x -lt $minX) { $minX = $x }
                if ($x -gt $maxX) { $maxX = $x }
                if ($y -lt $minY) { $minY = $y }
                if ($y -gt $maxY) { $maxY = $y }
            }
        }
    }
    if ($count -eq 0) {
        return [pscustomobject]@{
            name = $name; x = $ox; y = $oy; empty = $true
            minX = 0; maxX = 0; minY = 0; maxY = 0; centerY = 0.0
            warnings = @("EMPTY: '$name' at ($ox,$oy) has no opaque pixels")
        }
    }
    $centerY = [Math]::Round((($minY + $maxY) / 2.0), 2)
    $warns = @()
    if ($minX -lt 2 -or $maxX -gt 13 -or $minY -lt 2 -or $maxY -gt 13) {
        $warns += "MARGIN: '$name' bbox=[$minX..$maxX, $minY..$maxY] violates 2px safe margin [2..13]"
    }
    if ($centerY -lt 7.0 -or $centerY -gt 9.0) {
        $warns += "CENTER_Y: '$name' centerY=$centerY outside recommended [7.0..9.0] (ideal 8.0)"
    }
    return [pscustomobject]@{
        name = $name; x = $ox; y = $oy; empty = $false
        minX = $minX; maxX = $maxX; minY = $minY; maxY = $maxY; centerY = $centerY
        warnings = $warns
    }
}

$buildMode = ($SpecJson -ne '')
$inspectMode = ($InputPng -ne '')
if (-not $buildMode -and -not $inspectMode) {
    throw 'Specify either -SpecJson <spec.json> -OutAtlas <out.png> OR -InputPng <atlas.png> -OutPreview <out.png>.'
}

$atlas = $null
$items = @()
$allWarnings = @()

try {
    if ($buildMode) {
        if (-not $OutAtlas) { throw '-OutAtlas is required in build mode.' }
        $spec = Get-Content -Path $SpecJson -Raw -Encoding UTF8 | ConvertFrom-Json
        $aw = if ($spec.width) { [int]$spec.width } else { 256 }
        $ah = if ($spec.height) { [int]$spec.height } else { 256 }
        $atlas = New-Object System.Drawing.Bitmap($aw, $ah, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)

        foreach ($ic in $spec.icons) {
            $ox = [int]$ic.x; $oy = [int]$ic.y
            $name = if ($ic.name) { [string]$ic.name } else { "icon_${ox}_${oy}" }
            $autoShadow = if ($null -ne $ic.autoShadow) { [bool]$ic.autoShadow } else { $true }

            # Case-sensitive palette dictionary
            # Note: button icons should always use F (#F2F2F2) + auto S (#4D4D67) across all states
            # (never author gray variants; dim disabled icons at render time via opacity(0.5f)).
            # D/K remain available only for legacy/custom non-button specs.
            $pal = New-Object 'System.Collections.Generic.Dictionary[char, string]'
            $pal.Add([char]'F', '#F2F2F2')
            $pal.Add([char]'S', '#4D4D67')
            $pal.Add([char]'D', '#878FA5')
            $pal.Add([char]'K', '#413F54')
            if ($ic.palette) {
                foreach ($p in $ic.palette.PSObject.Properties) {
                    $k = [char]$p.Name[0]
                    if ($pal.ContainsKey($k)) { $pal[$k] = [string]$p.Value }
                    else { $pal.Add($k, [string]$p.Value) }
                }
            }

            $rows = $ic.rows
            if ($rows.Count -ne 16) { throw "Icon '$name' must have exactly 16 rows (got $($rows.Count))." }
            for ($ry = 0; $ry -lt 16; $ry++) {
                $rowStr = [string]$rows[$ry]
                if ($rowStr.Length -ne 16) { throw "Icon '$name' row $ry must be length 16 (got $($rowStr.Length))." }
            }

            $occupied = New-Object 'bool[,]' 16, 16
            $shadowSource = New-Object 'char[,]' 16, 16

            # Pass 1: draw explicit pixels
            for ($ry = 0; $ry -lt 16; $ry++) {
                $rowStr = [string]$rows[$ry]
                for ($rx = 0; $rx -lt 16; $rx++) {
                    $ch = [char]$rowStr[$rx]
                    if ($ch -eq '.' -or $ch -eq ' ') { continue }
                    if (-not $pal.ContainsKey($ch)) { throw "Icon '$name' unknown palette key '$ch' at ($rx,$ry)." }
                    $atlas.SetPixel(($ox + $rx), ($oy + $ry), (C $pal[$ch]))
                    $occupied[$rx, $ry] = $true
                    $shadowSource[$rx, $ry] = $ch
                }
            }

            # Pass 2: auto 1px bottom shadow on exposed lower edges
            if ($autoShadow) {
                for ($ry = 0; $ry -lt 15; $ry++) {
                    for ($rx = 0; $rx -lt 16; $rx++) {
                        if (-not $occupied[$rx, $ry]) { continue }
                        $srcCh = $shadowSource[$rx, $ry]
                        if ($srcCh -eq 'S' -or $srcCh -eq 'K') { continue }
                        if (-not $occupied[$rx, ($ry + 1)]) {
                            $shHex = if ($srcCh -eq 'D') { '#413F54' } else { '#4D4D67' }
                            $atlas.SetPixel(($ox + $rx), ($oy + $ry + 1), (C $shHex))
                        }
                    }
                }
            }

            $info = Inspect-IconCell $atlas $ox $oy $name
            $items += $info
            $allWarnings += $info.warnings
        }

        $outDir = Split-Path -Parent $OutAtlas
        if ($outDir -and -not (Test-Path -LiteralPath $outDir)) { New-Item -ItemType Directory -Path $outDir -Force | Out-Null }
        $atlas.Save($OutAtlas, [System.Drawing.Imaging.ImageFormat]::Png)
        Write-Output "ATLAS SAVED: $OutAtlas ($($atlas.Width)x$($atlas.Height), $($items.Count) icon(s))"
    } else {
        if (-not (Test-Path -LiteralPath $InputPng -PathType Leaf)) { throw "Input PNG not found: $InputPng" }
        $atlas = [System.Drawing.Bitmap]::new($InputPng)
        if ($Coords -ne '') {
            foreach ($tok in $Coords.Split(';')) {
                $t = $tok.Trim()
                if (-not $t) { continue }
                $parts = $t.Split(',')
                $ox = [int]$parts[0]; $oy = [int]$parts[1]
                $info = Inspect-IconCell $atlas $ox $oy "icon_${ox}_${oy}"
                $items += $info
                $allWarnings += $info.warnings
            }
        } else {
            for ($oy = 0; ($oy + 16) -le $atlas.Height; $oy += 16) {
                for ($ox = 0; ($ox + 16) -le $atlas.Width; $ox += 16) {
                    $hasPx = $false
                    for ($ry = 0; $ry -lt 16 -and -not $hasPx; $ry++) {
                        for ($rx = 0; $rx -lt 16; $rx++) {
                            if ($atlas.GetPixel(($ox + $rx), ($oy + $ry)).A -gt 0) { $hasPx = $true; break }
                        }
                    }
                    if ($hasPx) {
                        $info = Inspect-IconCell $atlas $ox $oy "cell_${ox}_${oy}"
                        $items += $info
                        $allWarnings += $info.warnings
                    }
                }
            }
        }
        Write-Output "INSPECTED: $InputPng ($($atlas.Width)x$($atlas.Height), $($items.Count) icon(s))"
    }

    if ($OutPreview -ne '' -and $items.Count -gt 0) {
        $cols = [Math]::Min(4, $items.Count)
        $rowsN = [int][Math]::Ceiling($items.Count / [double]$cols)
        $btnW = 18 * $Scale
        $btnH = 20 * $Scale
        $gapBtn = 8
        $cellW = ($btnW * 2) + $gapBtn + 24
        $cellH = $btnH + 46
        $pad = 16
        $pw = [Math]::Max(460, ($pad * 2 + $cols * $cellW))
        $ph = $pad * 2 + $rowsN * $cellH + 22

        $prev = New-Object System.Drawing.Bitmap($pw, $ph, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $g = [System.Drawing.Graphics]::FromImage($prev)
        $fontTitle = New-Object System.Drawing.Font('Consolas', 10.0, [System.Drawing.FontStyle]::Bold)
        $fontLbl = New-Object System.Drawing.Font('Consolas', 8.0, [System.Drawing.FontStyle]::Regular)
        $brText = New-Object System.Drawing.SolidBrush((C '#E6E9F2'))
        $brWarn = New-Object System.Drawing.SolidBrush((C '#FF7B7B'))
        $brMuted = New-Object System.Drawing.SolidBrush((C '#9AA0B4'))
        $penGuide = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(110, 255, 80, 80), 1)
        try {
            $g.Clear((C '#232433'))
            $g.DrawString("Icon Preview (${Scale}x)  |  gray / cyan  |  line=y8", $fontTitle, $brText, [float]$pad, [float]8)

            for ($i = 0; $i -lt $items.Count; $i++) {
                $it = $items[$i]
                $colIdx = $i % $cols
                $rowIdx = [int][Math]::Floor($i / $cols)
                $cx = $pad + $colIdx * $cellW
                $cy = $pad + 22 + $rowIdx * $cellH

                $g1x = $cx + 12; $g1y = $cy + 6
                $g2x = $g1x + $btnW + $gapBtn; $g2y = $g1y

                Draw-KeycapScaled $prev $g1x $g1y $Scale 'gray'
                Draw-KeycapScaled $prev $g2x $g2y $Scale 'cyan'
                if (-not $it.empty) {
                    Blit-Scaled $prev $atlas $it.x $it.y 16 16 ($g1x + $Scale) ($g1y + $Scale) $Scale
                    Blit-Scaled $prev $atlas $it.x $it.y 16 16 ($g2x + $Scale) ($g2y + $Scale) $Scale
                }

                # Horizontal y=8 centerline guide across both keycaps
                $guideY = $g1y + (9 * $Scale)
                $g.DrawLine($penGuide, ($g1x + $Scale), $guideY, ($g1x + (17 * $Scale)), $guideY)
                $g.DrawLine($penGuide, ($g2x + $Scale), $guideY, ($g2x + (17 * $Scale)), $guideY)

                $lblBrush = if ($it.warnings.Count -gt 0) { $brWarn } else { $brText }
                $g.DrawString("$($it.name) ($($it.x),$($it.y))", $fontLbl, $lblBrush, [float]($cx + 12), [float]($g1y + $btnH + 4))
                $stat = if ($it.empty) { 'EMPTY' } else { "y=[$($it.minY)..$($it.maxY)] cY=$($it.centerY)" }
                $g.DrawString($stat, $fontLbl, $brMuted, [float]($cx + 12), [float]($g1y + $btnH + 18))
            }

            $pDir = Split-Path -Parent $OutPreview
            if ($pDir -and -not (Test-Path -LiteralPath $pDir)) { New-Item -ItemType Directory -Path $pDir -Force | Out-Null }
            $prev.Save($OutPreview, [System.Drawing.Imaging.ImageFormat]::Png)
            Write-Output "PREVIEW SAVED: $OutPreview (${pw}x${ph})"
        } finally {
            $penGuide.Dispose(); $brMuted.Dispose(); $brWarn.Dispose(); $brText.Dispose()
            $fontLbl.Dispose(); $fontTitle.Dispose(); $g.Dispose(); $prev.Dispose()
        }
    }

    foreach ($it in $items) {
        if (-not $it.empty) {
            Write-Output "  - $($it.name): bbox=[$($it.minX)..$($it.maxX), $($it.minY)..$($it.maxY)] centerY=$($it.centerY)"
        }
    }

    if ($allWarnings.Count -eq 0) {
        Write-Output 'ICON CHECK: PASS (0 warnings)'
    } else {
        Write-Output "ICON CHECK: $($allWarnings.Count) warning(s)"
        foreach ($w in $allWarnings) { Write-Output "  - $w" }
    }
} finally {
    if ($null -ne $atlas) { $atlas.Dispose() }
}

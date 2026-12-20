# Themeable AE2 1.21.1-style GUI mockup renderer + alignment validator.
# PRIORITY: explicit -ExtractedRoot / -Ae2Jar -> auto-discovered local AE2 jar (ae2-core only) -> pure-procedural clean-room fallback.
# Pass -NoAutoJar to force standalone pure-procedural rendering without scanning for local jars.
# Pure ASCII PowerShell 5.1, zero external dependencies.
param(
    [Parameter(Mandatory = $true)][string]$LayoutJson,
    [Parameter(Mandatory = $true)][string]$OutPng,
    [int]$Scale = 3,
    [string]$Ae2Jar = '',
    [string]$ExtractedRoot = '',
    [switch]$NoAutoJar
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.IO.Compression.FileSystem

function C([string]$hex, [int]$a = 255) {
    $h = $hex.TrimStart('#')
    return [System.Drawing.Color]::FromArgb($a, [Convert]::ToInt32($h.Substring(0,2),16), [Convert]::ToInt32($h.Substring(2,2),16), [Convert]::ToInt32($h.Substring(4,2),16))
}

# Built-in clean-room theme presets (see references/addon-styles.md)
function Resolve-Theme($themeSpec) {
    $preset = 'ae2-core'
    if ($themeSpec -and $themeSpec.preset) { $preset = [string]$themeSpec.preset }

    switch ($preset) {
        'ae2-quantum-dark' {
            $t = [ordered]@{
                preset       = 'ae2-quantum-dark'
                panelBg      = '#2F3447'
                outline      = '#171A26'
                highlight    = '#58607C'
                panelLip     = '#1E2231'
                slotShadow   = '#1D2130'
                slotFill     = '#25293A'
                btnFace      = '#3E455C'
                btnRim       = '#545D78'
                btnSkirt     = '#222636'
                accent       = '#5EEAD4'
                accentLight  = '#CCFBF1'
                accentDark   = '#0F766E'
                accentText   = '#134E4A'
                secondary    = '#E8C64B'
                textDefault  = '#E6E9F2'
                textMuted    = '#8E97B3'
                textOnBtn    = '#F2F2F2'
                textDisabled = '#6E7691'
                viewportBg   = '#141824'
                sliderFill   = '#14B8A6'
                sliderShade  = '#0F766E'
                backdrop     = '#11131C'
                tfDisabledBg = '#1E2231'
            }
        }
        'ae2-bridge-dual' {
            $t = [ordered]@{
                preset       = 'ae2-bridge-dual'
                panelBg      = '#CBCCD4'
                outline      = '#413F54'
                highlight    = '#F2F2F2'
                panelLip     = '#878FA5'
                slotShadow   = '#9A9FB4'
                slotFill     = '#ADB0C4'
                btnFace      = '#9A9FB4'
                btnRim       = '#ADB0C4'
                btnSkirt     = '#696D88'
                accent       = '#E8C64B'
                accentLight  = '#FFF3C4'
                accentDark   = '#B78323'
                accentText   = '#5A3E0A'
                secondary    = '#7DA9D2'
                textDefault  = '#413F54'
                textMuted    = '#878FA5'
                textOnBtn    = '#F2F2F2'
                textDisabled = '#413F54'
                viewportBg   = '#1B1F2E'
                sliderFill   = '#7DA9D2'
                sliderShade  = '#517497'
                backdrop     = '#232433'
                tfDisabledBg = '#4D4D67'
            }
        }
        default {
            $t = [ordered]@{
                preset       = 'ae2-core'
                panelBg      = '#CBCCD4'
                outline      = '#413F54'
                highlight    = '#F2F2F2'
                panelLip     = '#878FA5'
                slotShadow   = '#9A9FB4'
                slotFill     = '#ADB0C4'
                btnFace      = '#9A9FB4'
                btnRim       = '#ADB0C4'
                btnSkirt     = '#696D88'
                accent       = '#9CD3FF'
                accentLight  = '#DAFFFF'
                accentDark   = '#708CBA'
                accentText   = '#517497'
                secondary    = '#915DCD'
                textDefault  = '#413F54'
                textMuted    = '#878FA5'
                textOnBtn    = '#F2F2F2'
                textDisabled = '#413F54'
                viewportBg   = '#1B1F2E'
                sliderFill   = '#7DA9D2'
                sliderShade  = '#517497'
                backdrop     = '#232433'
                tfDisabledBg = '#4D4D67'
            }
        }
    }

    if ($themeSpec) {
        foreach ($prop in $themeSpec.PSObject.Properties) {
            if ($prop.Name -ne 'preset' -and $t.Contains($prop.Name)) {
                $t[$prop.Name] = [string]$prop.Value
            }
        }
    }
    return $t
}

function Test-Ae2JarValid([string]$jarPath) {
    if (-not $jarPath -or -not (Test-Path -LiteralPath $jarPath -PathType Leaf)) { return $false }
    $zip = $null
    try {
        $zip = [System.IO.Compression.ZipFile]::OpenRead($jarPath)
        $hit = $zip.Entries | Where-Object { $_.FullName -eq 'assets/ae2/textures/guis/background.png' } | Select-Object -First 1
        return ($null -ne $hit)
    } catch {
        return $false
    } finally {
        if ($null -ne $zip) { $zip.Dispose() }
    }
}

function Find-LocalAe2Jar {
    $roots = New-Object System.Collections.Generic.List[string]
    try {
        $cur = (Get-Location).Path
        for ($lvl = 0; $lvl -lt 3; $lvl++) {
            if (-not $cur) { break }
            if (-not $roots.Contains($cur)) { $roots.Add($cur) }
            $parent = Split-Path -Parent $cur
            if ($parent -eq $cur) { break }
            $cur = $parent
        }
    } catch { }

    $candidates = New-Object System.Collections.Generic.List[System.IO.FileInfo]
    $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($root in $roots) {
        $patterns = @(
            (Join-Path $root 'libs\appliedenergistics2-*.jar'),
            (Join-Path $root 'run\mods\appliedenergistics2-*.jar'),
            (Join-Path $root 'mods\appliedenergistics2-*.jar'),
            (Join-Path $root '*\libs\appliedenergistics2-*.jar')
        )
        foreach ($pat in $patterns) {
            try {
                $items = Get-ChildItem -Path $pat -File -ErrorAction SilentlyContinue
                foreach ($it in $items) {
                    if ($seen.Add($it.FullName)) { $candidates.Add($it) }
                }
            } catch { }
        }
    }

    $ordered = $candidates | Sort-Object `
        @{ Expression = { if ($_.Name -match '19\.2\.') { 0 } else { 1 } }; Ascending = $true }, `
        @{ Expression = { $_.Name }; Ascending = $false }

    foreach ($fi in $ordered) {
        if (Test-Ae2JarValid $fi.FullName) { return $fi.FullName }
    }
    return ''
}

function Load-Ae2Texture([string]$relEntry) {
    if ($ExtractedRoot) {
        $fp = Join-Path $ExtractedRoot ("assets/ae2/$relEntry")
        if (-not (Test-Path $fp)) { throw "Extracted texture not found: $fp" }
        return [System.Drawing.Bitmap]::new($fp)
    }
    if (-not (Test-Path $Ae2Jar)) { throw "AE2 jar not found: $Ae2Jar" }
    $zip = [System.IO.Compression.ZipFile]::OpenRead($Ae2Jar)
    try {
        $entryName = "assets/ae2/$relEntry"
        $entry = $zip.Entries | Where-Object { $_.FullName -eq $entryName } | Select-Object -First 1
        if ($null -eq $entry) { throw "Entry not found in jar: $entryName" }
        $ms = New-Object System.IO.MemoryStream
        $s = $entry.Open()
        try { $s.CopyTo($ms) } finally { $s.Dispose() }
        $ms.Position = 0
        $tmp = [System.Drawing.Bitmap]::new($ms)
        $clone = New-Object System.Drawing.Bitmap($tmp.Width, $tmp.Height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        for ($y = 0; $y -lt $tmp.Height; $y++) {
            for ($x = 0; $x -lt $tmp.Width; $x++) { $clone.SetPixel($x, $y, $tmp.GetPixel($x, $y)) }
        }
        $tmp.Dispose(); $ms.Dispose()
        return $clone
    } finally { $zip.Dispose() }
}

function Blit-Pixel($dst, $src, [int]$sx, [int]$sy, [int]$sw, [int]$sh, [int]$dx, [int]$dy, [double]$opacity = 1.0) {
    for ($y = 0; $y -lt $sh; $y++) {
        for ($x = 0; $x -lt $sw; $x++) {
            $px = $src.GetPixel($sx + $x, $sy + $y)
            $alpha = ($px.A / 255.0) * $opacity
            if ($alpha -le 0.001) { continue }
            $tx = $dx + $x; $ty = $dy + $y
            if ($tx -lt 0 -or $ty -lt 0 -or $tx -ge $dst.Width -or $ty -ge $dst.Height) { continue }
            if ($alpha -ge 0.999) {
                $dst.SetPixel($tx, $ty, [System.Drawing.Color]::FromArgb(255, $px.R, $px.G, $px.B))
            } else {
                $bg = $dst.GetPixel($tx, $ty)
                $na = $alpha + ($bg.A / 255.0) * (1.0 - $alpha)
                if ($na -le 0.001) { continue }
                $r = [int][Math]::Round(($px.R * $alpha + $bg.R * ($bg.A / 255.0) * (1.0 - $alpha)) / $na)
                $g = [int][Math]::Round(($px.G * $alpha + $bg.G * ($bg.A / 255.0) * (1.0 - $alpha)) / $na)
                $b = [int][Math]::Round(($px.B * $alpha + $bg.B * ($bg.A / 255.0) * (1.0 - $alpha)) / $na)
                $dst.SetPixel($tx, $ty, [System.Drawing.Color]::FromArgb([int][Math]::Round($na * 255), $r, $g, $b))
            }
        }
    }
}

function Blit-9Slice($dst, $src, [int]$sw, [int]$sh, [int]$bL, [int]$bT, [int]$bR, [int]$bB, [int]$dx, [int]$dy, [int]$dw, [int]$dh) {
    $srcMidW = $sw - $bL - $bR; $srcMidH = $sh - $bT - $bB
    $dstMidW = $dw - $bL - $bR; $dstMidH = $dh - $bT - $bB
    if ($bL -gt 0 -and $bT -gt 0) { Blit-Pixel $dst $src 0 0 $bL $bT $dx $dy }
    if ($bR -gt 0 -and $bT -gt 0) { Blit-Pixel $dst $src ($sw - $bR) 0 $bR $bT ($dx + $dw - $bR) $dy }
    if ($bL -gt 0 -and $bB -gt 0) { Blit-Pixel $dst $src 0 ($sh - $bB) $bL $bB $dx ($dy + $dh - $bB) }
    if ($bR -gt 0 -and $bB -gt 0) { Blit-Pixel $dst $src ($sw - $bR) ($sh - $bB) $bR $bB ($dx + $dw - $bR) ($dy + $dh - $bB) }
    for ($cx = 0; $cx -lt $dstMidW; $cx += $srcMidW) {
        $tw = [Math]::Min($srcMidW, $dstMidW - $cx)
        if ($bT -gt 0) { Blit-Pixel $dst $src $bL 0 $tw $bT ($dx + $bL + $cx) $dy }
        if ($bB -gt 0) { Blit-Pixel $dst $src $bL ($sh - $bB) $tw $bB ($dx + $bL + $cx) ($dy + $dh - $bB) }
        for ($cy = 0; $cy -lt $dstMidH; $cy += $srcMidH) {
            $th = [Math]::Min($srcMidH, $dstMidH - $cy)
            Blit-Pixel $dst $src $bL $bT $tw $th ($dx + $bL + $cx) ($dy + $bT + $cy)
        }
    }
    for ($cy = 0; $cy -lt $dstMidH; $cy += $srcMidH) {
        $th = [Math]::Min($srcMidH, $dstMidH - $cy)
        if ($bL -gt 0) { Blit-Pixel $dst $src 0 $bT $bL $th $dx ($dy + $bT + $cy) }
        if ($bR -gt 0) { Blit-Pixel $dst $src ($sw - $bR) $bT $bR $th ($dx + $dw - $bR) ($dy + $bT + $cy) }
    }
}

function Fill-R($bmp, [int]$x1, [int]$y1, [int]$w, [int]$h, $col) {
    for ($y = $y1; $y -lt ($y1 + $h); $y++) {
        for ($x = $x1; $x -lt ($x1 + $w); $x++) {
            if ($x -ge 0 -and $y -ge 0 -and $x -lt $bmp.Width -and $y -lt $bmp.Height) {
                $bmp.SetPixel($x, $y, $col)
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

# Procedural fallback primitives (zero external assets, fully themeable!)
function Draw-ProcPanel($bmp, [int]$x, [int]$y, [int]$w, [int]$h, $th) {
    Fill-R $bmp ($x+2) ($y+2) ($w-4) ($h-5) (C $th.panelBg)
    Fill-R $bmp ($x+1) ($y+1) ($w-2) 1 (C $th.highlight)
    Fill-R $bmp ($x+1) ($y+$h-4) ($w-2) 1 (C $th.highlight)
    Fill-R $bmp ($x+1) ($y+1) 1 ($h-4) (C $th.highlight)
    Fill-R $bmp ($x+$w-2) ($y+1) 1 ($h-4) (C $th.highlight)
    Fill-R $bmp ($x+1) ($y+$h-3) ($w-2) 2 (C $th.panelLip)
    Draw-Frame1 $bmp $x $y $w $h (C $th.outline)
}
function Draw-ProcKeycap($bmp, [int]$x, [int]$y, [int]$w, [int]$h, [string]$st, $th) {
    if ($st -eq 'hover') {
        Draw-Frame1 $bmp $x ($y+1) $w ($h-1) (C $th.outline)
        Fill-R $bmp ($x+1) ($y+2) ($w-2) ($h-3) (C $th.accentLight)
        Fill-R $bmp ($x+2) ($y+3) ($w-4) ($h-6) (C $th.accent)
        Fill-R $bmp ($x+1) ($y+$h-3) ($w-2) 2 (C $th.accentDark)
    } elseif ($st -eq 'focus') {
        Draw-Frame1 $bmp $x $y $w $h (C $th.outline)
        Fill-R $bmp ($x+1) ($y+1) ($w-2) ($h-4) (C $th.accentLight)
        Fill-R $bmp ($x+2) ($y+2) ($w-4) ($h-6) (C $th.accent)
        Fill-R $bmp ($x+1) ($y+$h-3) ($w-2) 2 (C $th.accentDark)
    } elseif ($st -eq 'disabled') {
        Draw-Frame1 $bmp $x ($y+2) $w ($h-2) (C $th.outline)
        Fill-R $bmp ($x+1) ($y+3) ($w-2) ($h-4) (C $th.panelLip)
        Fill-R $bmp ($x+2) ($y+4) ($w-4) ($h-6) (C $th.btnSkirt)
    } else {
        Draw-Frame1 $bmp $x $y $w $h (C $th.outline)
        Fill-R $bmp ($x+1) ($y+1) ($w-2) ($h-5) (C $th.btnRim)
        Fill-R $bmp ($x+2) ($y+2) ($w-4) ($h-7) (C $th.btnFace)
        Fill-R $bmp ($x+1) ($y+$h-4) ($w-2) 3 (C $th.btnSkirt)
    }
}
function Draw-ProcScroller($bmp, [int]$x, [int]$y, [int]$w, [int]$h, $th) {
    Draw-Frame1 $bmp $x $y $w $h (C $th.outline)
    Fill-R $bmp ($x+1) ($y+1) ($w-2) ($h-4) (C $th.btnRim)
    Fill-R $bmp ($x+2) ($y+2) ($w-4) ($h-6) (C $th.btnFace)
    Fill-R $bmp ($x+1) ($y+$h-3) ($w-2) 2 (C $th.btnSkirt)
}
function Draw-ProcToggle($bmp, [int]$x, [int]$y, [bool]$on, $th) {
    Draw-Frame1 $bmp $x $y 22 12 (C $th.outline)
    if ($on) {
        Fill-R $bmp ($x+1) ($y+1) 10 10 (C $th.accent)
        Fill-R $bmp ($x+5) ($y+3) 2 6 (C $th.highlight)
        Draw-Frame1 $bmp ($x+11) $y 11 12 (C $th.outline)
        Fill-R $bmp ($x+12) ($y+1) 9 8 (C $th.btnRim)
        Fill-R $bmp ($x+13) ($y+2) 7 6 (C $th.btnFace)
        Fill-R $bmp ($x+12) ($y+9) 9 2 (C $th.btnSkirt)
    } else {
        Fill-R $bmp ($x+11) ($y+1) 10 10 (C $th.btnSkirt)
        Draw-Frame1 $bmp ($x+14) ($y+3) 5 6 (C $th.panelLip)
        Draw-Frame1 $bmp $x $y 11 12 (C $th.outline)
        Fill-R $bmp ($x+1) ($y+1) 9 8 (C $th.btnRim)
        Fill-R $bmp ($x+2) ($y+2) 7 6 (C $th.btnFace)
        Fill-R $bmp ($x+1) ($y+9) 9 2 (C $th.btnSkirt)
    }
}
function Draw-ProcRadio($bmp, [int]$x, [int]$y, [bool]$on, $th) {
    Draw-Frame1 $bmp $x $y 14 14 (C $th.outline)
    if ($on) {
        Fill-R $bmp ($x+1) ($y+1) 12 11 (C $th.accentLight)
        Fill-R $bmp ($x+2) ($y+2) 10 9 (C $th.accent)
        Fill-R $bmp ($x+1) ($y+11) 12 2 (C $th.accentDark)
        Fill-R $bmp ($x+5) ($y+5) 4 4 (C $th.highlight)
    } else {
        Fill-R $bmp ($x+1) ($y+1) 12 10 (C $th.btnRim)
        Fill-R $bmp ($x+2) ($y+2) 10 8 (C $th.btnFace)
        Fill-R $bmp ($x+1) ($y+11) 12 2 (C $th.btnSkirt)
    }
}

# Clean-room built-in 16x16 icons (MIT original)
# All button icons stay white (#F2F2F2 + #4D4D67) across all states; disabled dims via alpha 0.50 (no gray variants).
function Blend-IconPixel($bmp, [int]$x, [int]$y, $col, [double]$alpha) {
    if ($x -lt 0 -or $y -lt 0 -or $x -ge $bmp.Width -or $y -ge $bmp.Height) { return }
    if ($alpha -ge 0.999) {
        $bmp.SetPixel($x, $y, $col)
        return
    }
    $dst = $bmp.GetPixel($x, $y)
    $r = [int][Math]::Round($dst.R * (1.0 - $alpha) + $col.R * $alpha)
    $g = [int][Math]::Round($dst.G * (1.0 - $alpha) + $col.G * $alpha)
    $b = [int][Math]::Round($dst.B * (1.0 - $alpha) + $col.B * $alpha)
    $a = [Math]::Max($dst.A, [int][Math]::Round(255.0 * $alpha))
    $bmp.SetPixel($x, $y, [System.Drawing.Color]::FromArgb($a, $r, $g, $b))
}

function Draw-CustomIcon($bmp, [string]$kind, [int]$ox, [int]$oy, [bool]$active, [bool]$disabled, $th) {
    $fg = C '#F2F2F2'
    $sh = C '#4D4D67'
    $opacity = if ($disabled) { 0.5 } else { 1.0 }
    $acc = switch ($kind) {
        'power'       { if ($active) { C '#7ED27D' } else { C '#C1424B' } }
        'glow'        { if ($active) { C '#E8C64B' } else { C '#4D4D67' } }
        'nightvision' { if ($active) { C $th.accent } else { C '#4D4D67' } }
        default       { $fg }
    }
    $grid = switch ($kind) {
        'power' { @('................','................','.......AA.......','....FF.AA.FF....','...FF..AA..FF...','..FF...AA...FF..','..F....AA....F..','..F....SS....F..','..F..........F..','..FF........FF..','...FF......FF...','....FFFFFFFF....','.....SSSSSS.....','................','................','................') }
        'glow'  { @('................','................','.......FF.......','.......FF.......','......FAAFF.....','.....FAFFAFF....','..FFF.FFFF.FFF..','...SS.SSSS.SS...','.....FAFFAFF....','......FAAFF.....','.......FF.......','.......SS...A...','...A.......AAA..','............A...','................','................') }
        'nightvision' { @('................','................','................','......FFFF......','....FFF..FFF....','...FF..AA..FF...','..FF..AAAA..FF..','..F..AAFFAA..F..','..FF..AAAA..FF..','...FF..AA..FF...','....FFFFFFFF....','.....SSSSSS.....','................','................','................','................') }
        'panorama'    { @('................','................','................','..FFFFFFFFFFFF..','..F..........F..','..F.SS.FF.SS.F..','..F.S.FFFF.S.F..','..F.SS.FF.SS.F..','..F..........F..','..F..........F..','..FFFFFFFFFFFF..','...SSSSSSSSSS...','................','................','................','................') }
        'back'        { @('................','................','................','......FF........','.....FFF........','....FFFFFFFFFF..','...FFFFFFFFFFFF.','....FFFFFFFFFFF.','.....FF..SSS..F.','......S.......F.','..............F.','..........FFFFF.','...........SSSS.','................','................','................') }
        'priority'    { @('................','................','...FFFF.........','...F..F.........','...FFFF.........','...F..FFFFFFF...','...F..F..FF.F...','...F..F.....F...','...F..S.....S...','...FFFFFFFFFF...','...F..F..F..F...','..FFF...FFF.FFF.','...SS....SS..SS.','................','................','................') }
        'cog'         { @('................','................','......FFFF......','...FF.FFFF.FF...','...FFFFFFFFFF...','...FF.SSSS.FF...','..FFFF.SS.FFFF..','..FFFF.SS.FFFF..','...FF.FFFF.FF...','...FFFFFFFFFF...','...FF.FFFF.FF...','......FFFF......','......SSSS......','................','................','................') }
        'clear'       { @('................','................','................','...FF......FF...','...FFF....FFF...','....FFF..FFF....','.....FFFFFF.....','......FFFF......','.....FFFFFF.....','....FFF..FFF....','...FFF....FFF...','...SS......SS...','................','................','................','................') }
        'lock'        { @('................','................','.....FFFFFF.....','....FF....FF....','....FF....FF....','...FFFFFFFFFF...','...FFFFFFFFFF...','...FFFFSSFFFF...','...FFFFSSFFFF...','...FFFFFFFFFF...','...FFFFFFFFFF...','....SSSSSSSS....','................','................','................','................') }
        'unlock'      { @('................','................','.....FFFFFF.....','....FF....FF....','....FF..........','...FFFFFFFFFF...','...FFFFFFFFFF...','...FFFFSSFFFF...','...FFFFSSFFFF...','...FFFFFFFFFF...','...FFFFFFFFFF...','....SSSSSSSS....','................','................','................','................') }
        default       { @('................') * 16 }
    }
    for ($y = 0; $y -lt 16; $y++) {
        $row = $grid[$y]
        for ($x = 0; $x -lt 16; $x++) {
            $ch = $row[$x]
            if ($ch -eq 'F') { Blend-IconPixel $bmp ($ox + $x) ($oy + $y) $fg $opacity }
            elseif ($ch -eq 'S') { Blend-IconPixel $bmp ($ox + $x) ($oy + $y) $sh $opacity }
            elseif ($ch -eq 'A') { Blend-IconPixel $bmp ($ox + $x) ($oy + $y) $acc $opacity }
        }
    }
}

# Case-sensitive 5x7 pixel font
$FONT57 = New-Object 'System.Collections.Generic.Dictionary[char, string[]]'
function Add-Glyph([char]$c, [string[]]$rows) { $FONT57.Add($c, $rows) }
Add-Glyph ' ' @('000','000','000','000','000','000','000')
Add-Glyph 'A' @('01110','10001','10001','11111','10001','10001','10001')
Add-Glyph 'B' @('11110','10001','10001','11110','10001','10001','11110')
Add-Glyph 'C' @('01111','10000','10000','10000','10000','10000','01111')
Add-Glyph 'D' @('11110','10001','10001','10001','10001','10001','11110')
Add-Glyph 'E' @('11111','10000','10000','11110','10000','10000','11111')
Add-Glyph 'F' @('11111','10000','10000','11110','10000','10000','10000')
Add-Glyph 'G' @('01111','10000','10000','10111','10001','10001','01111')
Add-Glyph 'H' @('10001','10001','10001','11111','10001','10001','10001')
Add-Glyph 'I' @('111','010','010','010','010','010','111')
Add-Glyph 'J' @('00111','00010','00010','00010','10010','10010','01100')
Add-Glyph 'K' @('10001','10010','10100','11000','10100','10010','10001')
Add-Glyph 'L' @('10000','10000','10000','10000','10000','10000','11111')
Add-Glyph 'M' @('10001','11011','10101','10101','10001','10001','10001')
Add-Glyph 'N' @('10001','11001','10101','10011','10001','10001','10001')
Add-Glyph 'O' @('01110','10001','10001','10001','10001','10001','01110')
Add-Glyph 'P' @('11110','10001','10001','11110','10000','10000','10000')
Add-Glyph 'Q' @('01110','10001','10001','10001','10101','10010','01101')
Add-Glyph 'R' @('11110','10001','10001','11110','10100','10010','10001')
Add-Glyph 'S' @('01111','10000','10000','01110','00001','00001','11110')
Add-Glyph 'T' @('11111','00100','00100','00100','00100','00100','00100')
Add-Glyph 'U' @('10001','10001','10001','10001','10001','10001','01110')
Add-Glyph 'V' @('10001','10001','10001','10001','10001','01010','00100')
Add-Glyph 'W' @('10001','10001','10001','10101','10101','11011','10001')
Add-Glyph 'X' @('10001','10001','01010','00100','01010','10001','10001')
Add-Glyph 'Y' @('10001','10001','01010','00100','00100','00100','00100')
Add-Glyph 'Z' @('11111','00001','00010','00100','01000','10000','11111')
Add-Glyph 'a' @('0000','0000','0111','0001','0111','1001','0111')
Add-Glyph 'b' @('1000','1000','1110','1001','1001','1001','1110')
Add-Glyph 'c' @('0000','0000','0111','1000','1000','1000','0111')
Add-Glyph 'd' @('0001','0001','0111','1001','1001','1001','0111')
Add-Glyph 'e' @('0000','0000','0110','1001','1111','1000','0111')
Add-Glyph 'f' @('0011','0100','1110','0100','0100','0100','0100')
Add-Glyph 'g' @('0000','0000','0111','1001','0111','0001','0110')
Add-Glyph 'h' @('1000','1000','1110','1001','1001','1001','1001')
Add-Glyph 'i' @('1','0','1','1','1','1','1')
Add-Glyph 'j' @('01','00','01','01','01','01','10')
Add-Glyph 'k' @('1000','1000','1001','1010','1100','1010','1001')
Add-Glyph 'l' @('10','10','10','10','10','10','01')
Add-Glyph 'm' @('00000','00000','11010','10101','10101','10001','10001')
Add-Glyph 'n' @('0000','0000','1110','1001','1001','1001','1001')
Add-Glyph 'o' @('0000','0000','0110','1001','1001','1001','0110')
Add-Glyph 'p' @('0000','0000','1110','1001','1110','1000','1000')
Add-Glyph 'q' @('0000','0000','0111','1001','0111','0001','0001')
Add-Glyph 'r' @('0000','0000','1011','1100','1000','1000','1000')
Add-Glyph 's' @('0000','0000','0111','1000','0110','0001','1110')
Add-Glyph 't' @('010','010','111','010','010','010','001')
Add-Glyph 'u' @('0000','0000','1001','1001','1001','1001','0111')
Add-Glyph 'v' @('00000','00000','10001','10001','10001','01010','00100')
Add-Glyph 'w' @('00000','00000','10001','10001','10101','10101','01010')
Add-Glyph 'x' @('0000','0000','1001','0110','0110','1001','1001')
Add-Glyph 'y' @('0000','0000','1001','1001','0111','0001','0110')
Add-Glyph 'z' @('0000','0000','1111','0010','0100','1000','1111')
Add-Glyph '0' @('01110','10011','10101','10101','11001','10001','01110')
Add-Glyph '1' @('010','110','010','010','010','010','111')
Add-Glyph '2' @('01110','10001','00001','00110','01000','10000','11111')
Add-Glyph '3' @('11110','00001','00001','01110','00001','00001','11110')
Add-Glyph '4' @('00010','00110','01010','10010','11111','00010','00010')
Add-Glyph '5' @('11111','10000','11110','00001','00001','10001','01110')
Add-Glyph '6' @('01110','10000','11110','10001','10001','10001','01110')
Add-Glyph '7' @('11111','00001','00010','00100','01000','01000','01000')
Add-Glyph '8' @('01110','10001','10001','01110','10001','10001','01110')
Add-Glyph '9' @('01110','10001','10001','01111','00001','00001','01110')
Add-Glyph ':' @('0','1','0','0','0','1','0')
Add-Glyph '.' @('0','0','0','0','0','0','1')
Add-Glyph '-' @('000','000','000','111','000','000','000')
Add-Glyph '+' @('000','010','010','111','010','010','000')
Add-Glyph '/' @('0001','0001','0010','0010','0100','1000','1000')
Add-Glyph '%' @('11001','11010','00010','00100','01000','01011','10011')
Add-Glyph '(' @('01','10','10','10','10','10','01')
Add-Glyph ')' @('10','01','01','01','01','01','10')
Add-Glyph '_' @('0000','0000','0000','0000','0000','0000','1111')
Add-Glyph '[' @('11','10','10','10','10','10','11')
Add-Glyph ']' @('11','01','01','01','01','01','11')

function Blit-ExternalIcon($dst, [string]$spec, [int]$dx, [int]$dy, [double]$opacity, [string]$layoutDir) {
    $raw = $spec.Substring(5)
    $u = 0; $v = 0
    if ($raw -match '^(.*):(\d+),(\d+)$') {
        $pathPart = $Matches[1]
        $u = [int]$Matches[2]
        $v = [int]$Matches[3]
    } else {
        $pathPart = $raw
    }
    $resolved = $pathPart
    if (-not [System.IO.Path]::IsPathRooted($pathPart)) {
        $cand1 = if ($layoutDir) { Join-Path $layoutDir $pathPart } else { '' }
        $cand2 = Join-Path (Get-Location).Path $pathPart
        if ($cand1 -and (Test-Path -LiteralPath $cand1 -PathType Leaf)) { $resolved = $cand1 }
        elseif (Test-Path -LiteralPath $cand2 -PathType Leaf) { $resolved = $cand2 }
        else { throw "External icon not found: $pathPart (checked '$cand1' and '$cand2')" }
    } elseif (-not (Test-Path -LiteralPath $resolved -PathType Leaf)) {
        throw "External icon not found: $resolved"
    }
    $extBmp = [System.Drawing.Bitmap]::new($resolved)
    try {
        if (($u + 16) -gt $extBmp.Width -or ($v + 16) -gt $extBmp.Height) {
            throw "External icon crop out of bounds: '$resolved' ($($extBmp.Width)x$($extBmp.Height)) at ($u,$v)"
        }
        Blit-Pixel $dst $extBmp $u $v 16 16 $dx $dy $opacity
    } finally {
        $extBmp.Dispose()
    }
}

function Test-HasNonAscii([string]$s) {
    if (-not $s) { return $false }
    for ($i = 0; $i -lt $s.Length; $i++) {
        if ([int]$s[$i] -gt 127) { return $true }
    }
    return $false
}

$script:deferredTexts = @()
function Get-CjkFont([float]$pxSize) {
    $fam = 'Microsoft YaHei'
    try {
        $f = New-Object System.Drawing.Font($fam, $pxSize, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
        if ($f.Name -eq $fam) { return $f }
        $f.Dispose()
    } catch { }
    return (New-Object System.Drawing.Font([System.Drawing.FontFamily]::GenericSansSerif, $pxSize, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel))
}

function Measure-PixelText([string]$text) {
    if (-not $text) { return 0 }
    if (Test-HasNonAscii $text) {
        $tmp = New-Object System.Drawing.Bitmap(1, 1, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $g = [System.Drawing.Graphics]::FromImage($tmp)
        $f = Get-CjkFont 8.5
        $sf = [System.Drawing.StringFormat]::GenericTypographic
        try {
            $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
            $sz = $g.MeasureString($text, $f, 2000, $sf)
            return [int][Math]::Ceiling($sz.Width)
        } finally {
            $f.Dispose(); $g.Dispose(); $tmp.Dispose()
        }
    }
    $w = 0
    for ($i = 0; $i -lt $text.Length; $i++) {
        $ch = [char]$text[$i]; $g = $null
        if (-not $FONT57.TryGetValue($ch, [ref]$g)) { $g = $FONT57[[char]' '] }
        $w += $g[0].Length
        if ($i -lt $text.Length - 1) { $w += 1 }
    }
    return $w
}
function Draw-PixelText($bmp, [string]$text, [int]$x, [int]$y, $col, [string]$align = 'left') {
    if (-not $text) { return }
    $tw = Measure-PixelText $text; $cx = $x
    if ($align -eq 'center') { $cx = $x - [int][Math]::Floor($tw / 2) }
    elseif ($align -eq 'right') { $cx = $x - $tw }
    if (Test-HasNonAscii $text) {
        # Defer CJK/non-ASCII text until after integer scale-up so glyphs stay crisp and legible.
        $script:deferredTexts += [pscustomobject]@{ text = $text; x = $x; y = $y; col = $col; align = $align }
        return
    }
    for ($i = 0; $i -lt $text.Length; $i++) {
        $ch = [char]$text[$i]; $g = $null
        if (-not $FONT57.TryGetValue($ch, [ref]$g)) { $g = $FONT57[[char]' '] }
        $gw = $g[0].Length
        for ($ry = 0; $ry -lt 7; $ry++) {
            $row = $g[$ry]
            for ($rx = 0; $rx -lt $gw; $rx++) {
                if ($row[$rx] -eq '1') {
                    $tx = $cx + $rx; $ty = $y + $ry
                    if ($tx -ge 0 -and $ty -ge 0 -and $tx -lt $bmp.Width -and $ty -lt $bmp.Height) {
                        $bmp.SetPixel($tx, $ty, $col)
                    }
                }
            }
        }
        $cx += $gw + 1
    }
}
function Palette-Color([string]$name, $th) {
    switch ($name) {
        'muted'      { return C $th.textMuted }
        'error'      { return C '#CE2401' }
        'cyan'       { return C $th.accentText }
        'brightcyan' { return C $th.accent }
        'secondary'  { return C $th.secondary }
        'white'      { return C '#F2F2F2' }
        'green'      { return C '#7ED27D' }
        default      {
            if ($name -and $name.StartsWith('#')) { return C $name }
            return C $th.textDefault
        }
    }
}

# =============================================================================
# Load layout JSON & theme (+ optional external AE2 textures)
# =============================================================================
$layoutAbs = (Resolve-Path -LiteralPath $LayoutJson).Path
$layoutDir = Split-Path -Parent $layoutAbs
$layout = Get-Content -Path $layoutAbs -Raw -Encoding UTF8 | ConvertFrom-Json
$th = Resolve-Theme $layout.theme
$panelW = [int]$layout.panel.width
$panelH = [int]$layout.panel.height

$autoDiscoveredJar = $false
$isVanillaCore = ($th.preset -eq 'ae2-core' -and $th.panelBg -eq '#CBCCD4')
if ($ExtractedRoot -eq '' -and $Ae2Jar -eq '' -and (-not $NoAutoJar) -and $isVanillaCore) {
    $foundJar = Find-LocalAe2Jar
    if ($foundJar) {
        $Ae2Jar = $foundJar
        $autoDiscoveredJar = $true
    }
}
$useExternal = ($ExtractedRoot -ne '' -or $Ae2Jar -ne '')

$hasLeftToolbar = ($layout.leftToolbar -and $layout.leftToolbar.Count -gt 0)
$hasCornerBtn   = ($null -ne $layout.cornerButton)
$padLeft   = if ($hasLeftToolbar) { 28 } else { 10 }
$padRight  = 10
$padTop    = if ($hasCornerBtn) { 14 } else { 10 }
$padBottom = 10

$baseW = $padLeft + $panelW + $padRight
$baseH = $padTop  + $panelH + $padBottom
$ox = $padLeft; $oy = $padTop

$base = New-Object System.Drawing.Bitmap($baseW, $baseH, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
Fill-R $base 0 0 $baseW $baseH (C $th.backdrop)

$bgTex=$null; $stTex=$null; $vbgTex=$null; $btnNTex=$null; $btnHTex=$null; $btnDTex=$null; $bsTex=$null; $cbTex=$null; $tfTex=$null
if ($useExternal) {
    $bgTex   = Load-Ae2Texture 'textures/guis/background.png'
    $stTex   = Load-Ae2Texture 'textures/guis/states.png'
    $vbgTex  = Load-Ae2Texture 'textures/gui/sprites/vertical_buttons_bg.png'
    $btnNTex = Load-Ae2Texture 'textures/gui/sprites/button.png'
    $btnHTex = Load-Ae2Texture 'textures/gui/sprites/button_highlighted.png'
    $btnDTex = Load-Ae2Texture 'textures/gui/sprites/button_disabled.png'
    $bsTex   = Load-Ae2Texture 'textures/gui/sprites/big_scroller.png'
    $cbTex   = Load-Ae2Texture 'textures/guis/checkbox.png'
    $tfTex   = Load-Ae2Texture 'textures/guis/text_field.png'
}

# 1. Main 9-slice panel
if ($useExternal) {
    Blit-9Slice $base $bgTex 256 256 4 4 4 4 $ox $oy $panelW $panelH
} else {
    Draw-ProcPanel $base $ox $oy $panelW $panelH $th
}

$warnings = @()
$boxes = @()
function Track-Box([string]$id, [int]$x, [int]$y, [int]$w, [int]$h) {
    $script:boxes += [pscustomobject]@{ id = $id; x = $x; y = $y; w = $w; h = $h }
    if ($x -lt 2 -or $y -lt 2 -or ($x + $w) -gt ($panelW - 2) -or ($y + $h) -gt ($panelH - 4)) {
        $script:warnings += "BOUNDS: '$id' ($x,$y,${w}x${h}) approaches/exceeds inner panel [2..$($panelW-2), 2..$($panelH-4)]"
    }
}

# 2. Left VerticalButtonBar
if ($hasLeftToolbar) {
    $cnt = $layout.leftToolbar.Count
    $tbPosX = 3; $tbPosY = 1
    $barH = 2 + $cnt * 22
    $boundX = $tbPosX - 16 - 4
    $boundW = 16 + 4
    if ($useExternal) {
        Blit-9Slice $base $vbgTex 21 26 0 2 0 4 ($ox + $boundX - 2) ($oy + $tbPosY - 1) ($boundW + 1) ($barH + 4)
    } else {
        Draw-ProcPanel $base ($ox + $boundX - 2) ($oy + $tbPosY - 1) ($boundW + 3) ($barH + 4) $th
    }
    $curY = $tbPosY + 2
    for ($i = 0; $i -lt $cnt; $i++) {
        $item = $layout.leftToolbar[$i]
        $bx = $ox + $tbPosX - 2 - 16
        $by = $oy + $curY
        $st = if ($item.state) { [string]$item.state } else { 'normal' }
        $active = if ($null -ne $item.active) { [bool]$item.active } else { $true }
        $isDisabled = ($st -eq 'disabled') -or ($null -ne $item.disabled -and [bool]$item.disabled)
        $yOff = if ($st -eq 'hover') { 1 } else { 0 }

        if ($useExternal) {
            $srcBgX = switch ($st) { 'hover' { 212 } 'focus' { 194 } default { 176 } }
            Blit-Pixel $base $stTex $srcBgX 128 18 20 ($bx - 1) ($by + $yOff)
        } else {
            Draw-ProcKeycap $base ($bx - 1) $by 18 20 $st $th
        }

        $ic = [string]$item.icon
        if ($ic.StartsWith('file:')) {
            $op = if ($isDisabled) { 0.5 } else { 1.0 }
            Blit-ExternalIcon $base $ic $bx ($by + 1 + $yOff) $op $layoutDir
        } elseif ($ic.StartsWith('states:') -and $useExternal) {
            $coords = $ic.Substring(7).Split(',')
            $op = if ($isDisabled) { 0.5 } else { 1.0 }
            Blit-Pixel $base $stTex ([int]$coords[0]) ([int]$coords[1]) 16 16 $bx ($by + 1 + $yOff) $op
        } elseif ($ic.StartsWith('custom:')) {
            Draw-CustomIcon $base ($ic.Substring(7)) $bx ($by + 1 + $yOff) $active $isDisabled $th
        } elseif ($ic.StartsWith('states:')) {
            $warnings += "ICON: '$ic' requires -Ae2Jar or -ExtractedRoot; skipped in standalone mode"
        }
        $curY += 22
    }
}

# 3. Optional top-right corner TabButton
if ($hasCornerBtn) {
    $cbSpec = $layout.cornerButton
    $tx = $ox + $panelW - 24; $ty = $oy - 5
    if ($useExternal) {
        Blit-Pixel $base $stTex 160 192 20 20 $tx $ty
    } else {
        Draw-ProcKeycap $base $tx $ty 20 20 'normal' $th
    }
    $ic = [string]$cbSpec.icon
    if ($ic.StartsWith('file:')) {
        Blit-ExternalIcon $base $ic ($tx + 2) ($ty + 1) 1.0 $layoutDir
    } elseif ($useExternal -and $ic -eq 'priority') { Blit-Pixel $base $stTex 144 64 16 16 ($tx + 2) ($ty + 1) }
    elseif ($useExternal -and $ic -eq 'back') { Blit-Pixel $base $stTex 96 16 16 16 ($tx + 2) ($ty + 1) }
    elseif ($useExternal -and $ic.StartsWith('states:')) {
        $cc = $ic.Substring(7).Split(',')
        Blit-Pixel $base $stTex ([int]$cc[0]) ([int]$cc[1]) 16 16 ($tx + 2) ($ty + 1)
    } else {
        Draw-CustomIcon $base $ic ($tx + 2) ($ty + 1) $true $false $th
    }
}

# 4. Recessed Viewports
if ($layout.viewports) {
    foreach ($vp in $layout.viewports) {
        $vx = [int]$vp.x; $vy = [int]$vp.y; $vw = [int]$vp.w; $vh = [int]$vp.h
        Track-Box "viewport($vx,$vy)" $vx $vy $vw $vh
        $lm = $vx; $rm = $panelW - ($vx + $vw)
        if ($lm -ne $rm) { $warnings += "SYMMETRY: viewport left=$lm vs right=$rm" }
        $dx = $ox + $vx; $dy = $oy + $vy
        Draw-Frame1 $base $dx $dy $vw $vh (C $th.highlight)
        $ix = $dx + 1; $iy = $dy + 1; $iw = $vw - 2; $ih = $vh - 2
        $fillHex = if ($vp.fill) { [string]$vp.fill } else { $th.viewportBg }
        Fill-R $base $ix $iy $iw $ih (C $fillHex)
        if ($vp.kind -eq 'camera_preview') {
            $skyH = [int]($ih * 0.44)
            Fill-R $base $ix $iy $iw $skyH (C '#22283C')
            Fill-R $base $ix ($iy + [int]($skyH * 0.55)) $iw ($skyH - [int]($skyH * 0.55)) (C '#2C344D')
            Fill-R $base $ix ($iy + $skyH) $iw ($ih - $skyH) (C $th.viewportBg)
            $hy = $iy + $skyH; $midX = $ix + [int]($iw / 2)
            for ($g = -4; $g -le 4; $g++) {
                $px0 = $midX + $g * 12; $px1 = $midX + $g * 32; $steps = $ih - $skyH
                for ($s = 0; $s -lt $steps; $s++) {
                    $gx = [int][Math]::Round($px0 + ($px1 - $px0) * ($s / [double][Math]::Max(1, $steps)))
                    if ($gx -ge $ix -and $gx -lt ($ix + $iw)) { $base.SetPixel($gx, $hy + $s, (C '#283047')) }
                }
            }
            for ($ry = 8; $ry -lt ($ih - $skyH); $ry += [int]([Math]::Max(6, $ry * 0.6))) {
                Fill-R $base $ix ($hy + $ry) $iw 1 (C '#283047')
            }
            Fill-R $base ($ix + 24) ($hy - 22) 22 22 (C '#353C56')
            Fill-R $base ($ix + 26) ($hy - 20) 18 18 (C '#262C42')
            Fill-R $base ($ix + 28) ($hy - 18) 14 2 (C $th.accent)
            Fill-R $base ($ix + 28) ($hy - 10) 14 2 (C $th.secondary)
            Fill-R $base ($ix + 132) ($hy - 30) 28 30 (C '#303750')
            Fill-R $base ($ix + 134) ($hy - 28) 24 26 (C '#23293E')
            Fill-R $base ($ix + 140) ($hy - 20) 12 4 (C $th.accent)
            $rc = C '#9A9FB4'
            Fill-R $base ($ix + 5) ($iy + 6) 7 1 $rc; Fill-R $base ($ix + 5) ($iy + 6) 1 6 $rc
            Fill-R $base ($ix + $iw - 12) ($iy + 6) 7 1 $rc; Fill-R $base ($ix + $iw - 6) ($iy + 6) 1 6 $rc
            Fill-R $base ($ix + 5) ($iy + $ih - 6) 7 1 $rc; Fill-R $base ($ix + 5) ($iy + $ih - 11) 1 6 $rc
            Fill-R $base ($ix + $iw - 12) ($iy + $ih - 6) 7 1 $rc; Fill-R $base ($ix + $iw - 6) ($iy + $ih - 11) 1 6 $rc
            Fill-R $base ($midX - 3) ($iy + [int]($ih/2)) 7 1 (C $th.accent)
            Fill-R $base $midX ($iy + [int]($ih/2) - 3) 1 7 (C $th.accent)
            Fill-R $base ($ix + 9) ($iy + 10) 3 3 (C '#C1424B')
            Draw-PixelText $base 'LIVE' ($ix + 15) ($iy + 8) (C '#DEDFE3') 'left'
            if ($vp.overlayText) { Draw-PixelText $base ([string]$vp.overlayText) ($ix + $iw - 14) ($iy + 8) (C $th.accent) 'right' }
            Draw-PixelText $base 'ME-CAM 01' ($ix + 14) ($iy + $ih - 15) (C '#878FA5') 'left'
            Draw-PixelText $base "$($iw)x$($ih)" ($ix + $iw - 14) ($iy + $ih - 15) (C '#878FA5') 'right'
        }
        Fill-R $base $ix $iy $iw 2 (C $th.btnSkirt)
    }
}

# 5. Slot grids
function Draw-RealSlotGrid([int]$gx, [int]$gy, [int]$cols, [int]$rows) {
    $innerW = $cols * 16 + ($cols - 1) * 2; $innerH = $rows * 16 + ($rows - 1) * 2
    Draw-Frame1 $base ($ox + $gx - 1) ($oy + $gy - 1) ($innerW + 2) ($innerH + 2) (C $th.highlight)
    Fill-R $base ($ox + $gx) ($oy + $gy) $innerW $innerH (C $th.panelBg)
    for ($r = 0; $r -lt $rows; $r++) {
        for ($c = 0; $c -lt $cols; $c++) {
            $sx = $ox + $gx + $c * 18; $sy = $oy + $gy + $r * 18
            Fill-R $base $sx $sy 16 1 (C $th.slotShadow)
            Fill-R $base $sx ($sy + 1) 16 15 (C $th.slotFill)
        }
    }
}
if ($layout.slotGrids) {
    foreach ($sg in $layout.slotGrids) {
        $gw = ([int]$sg.cols) * 16 + (([int]$sg.cols) - 1) * 2 + 2
        $gh = ([int]$sg.rows) * 16 + (([int]$sg.rows) - 1) * 2 + 2
        Track-Box "slotGrid($($sg.x),$($sg.y))" ([int]$sg.x - 1) ([int]$sg.y - 1) $gw $gh
        Draw-RealSlotGrid ([int]$sg.x) ([int]$sg.y) ([int]$sg.cols) ([int]$sg.rows)
    }
}
if ($layout.playerInventory) {
    $invX = [int](($panelW - 160) / 2)
    Draw-RealSlotGrid $invX ($panelH - 84) 9 3
    Draw-RealSlotGrid $invX ($panelH - 26) 9 1
}

# 6. Recessed Sliders (keep 1px highlight frame intact when h >= 17)
if ($layout.sliders) {
    foreach ($sl in $layout.sliders) {
        $sx = [int]$sl.x; $sy = [int]$sl.y; $sw = [int]$sl.w; $sh = [int]$sl.h
        Track-Box "slider($sx,$sy)" $sx $sy $sw $sh
        $dx = $ox + $sx; $dy = $oy + $sy
        Draw-Frame1 $base $dx $dy $sw $sh (C $th.highlight)
        Fill-R $base ($dx + 1) ($dy + 1) ($sw - 2) 2 (C $th.btnSkirt)
        Fill-R $base ($dx + 1) ($dy + 3) ($sw - 2) ($sh - 4) (C $th.slotShadow)
        $ratio = [Math]::Max(0.0, [Math]::Min(1.0, [double]$sl.ratio))
        $thumbW = 12; $thumbH = 15
        $travel = $sw - 2 - $thumbW
        $tx = $dx + 1 + [int][Math]::Round($ratio * $travel)
        $ty = if ($sh -ge 17) { $dy + 1 + [int][Math]::Floor(($sh - 2 - $thumbH) / 2) } else { $dy + [int][Math]::Floor(($sh - $thumbH) / 2) }
        $fillW = ($tx - ($dx + 1))
        if ($fillW -gt 0) {
            Fill-R $base ($dx + 1) ($dy + 3) $fillW ($sh - 4) (C $th.sliderFill)
            Fill-R $base ($dx + 1) ($dy + 1) $fillW 2 (C $th.sliderShade)
        }
        if ($sl.label) {
            $lCol = if ($fillW -gt 40) { C '#F2F2F2' } else { C $th.textDefault }
            Draw-PixelText $base ([string]$sl.label) ($dx + 5) ($dy + [int][Math]::Floor(($sh - 7) / 2) + 1) $lCol 'left'
        }
        if ($sl.valueText) {
            Draw-PixelText $base ([string]$sl.valueText) ($dx + $sw - 5) ($dy + [int][Math]::Floor(($sh - 7) / 2) + 1) (C $th.textDefault) 'right'
        }
        if ($useExternal) { Blit-Pixel $base $bsTex 0 0 12 15 $tx $ty }
        else { Draw-ProcScroller $base $tx $ty 12 15 $th }
    }
}

# 7. Buttons
if ($layout.buttons) {
    foreach ($bt in $layout.buttons) {
        $bx = [int]$bt.x; $by = [int]$bt.y; $bw = [int]$bt.w; $bh = [int]$bt.h
        Track-Box "button($($bt.text))" $bx $by $bw $bh
        $st = if ($bt.state) { [string]$bt.state } else { 'normal' }
        if ($useExternal) {
            $tex = switch ($st) { 'hover' { $btnHTex } 'disabled' { $btnDTex } default { $btnNTex } }
            Blit-9Slice $base $tex 200 20 3 3 3 3 ($ox + $bx) ($oy + $by) $bw $bh
        } else {
            Draw-ProcKeycap $base ($ox + $bx) ($oy + $by) $bw $bh $st $th
        }
        $tc = switch ($st) { 'hover' { C $th.accentText } 'disabled' { C $th.textDisabled } default { C $th.textOnBtn } }
        $yOff = switch ($st) { 'hover' { 0 } 'disabled' { 1 } default { -1 } }
        Draw-PixelText $base ([string]$bt.text) ($ox + $bx + [int]($bw / 2)) ($oy + $by + [int](($bh - 7) / 2) + $yOff) $tc 'center'
    }
}

# 8. Checkboxes / Radio
if ($layout.checkboxes) {
    foreach ($cb in $layout.checkboxes) {
        $cx = [int]$cb.x; $cy = [int]$cb.y
        $isRadio = [bool]$cb.radio; $checked = [bool]$cb.checked
        Track-Box "checkbox($($cb.label))" $cx $cy 24 14
        if ($isRadio) {
            if ($useExternal) { Blit-Pixel $base $cbTex 28 ($(if($checked){14}else{0})) 14 14 ($ox + $cx) ($oy + $cy) }
            else { Draw-ProcRadio $base ($ox + $cx) ($oy + $cy) $checked $th }
            if ($cb.label) { Draw-PixelText $base ([string]$cb.label) ($ox + $cx + 18) ($oy + $cy + 4) (C $th.textDefault) 'left' }
        } else {
            if ($useExternal) { Blit-Pixel $base $cbTex 0 ($(if($checked){40}else{28})) 22 12 ($ox + $cx) ($oy + $cy) }
            else { Draw-ProcToggle $base ($ox + $cx) ($oy + $cy) $checked $th }
            if ($cb.label) { Draw-PixelText $base ([string]$cb.label) ($ox + $cx + 26) ($oy + $cy + 3) (C $th.textDefault) 'left' }
        }
    }
}

# 9. TextFields (128px cap!)
if ($layout.textFields) {
    foreach ($tf in $layout.textFields) {
        $fx = [int]$tf.x; $fy = [int]$tf.y; $fw = [int]$tf.w
        if ($fw -gt 128) { $warnings += "TEXTFIELD_CAP: width=$fw exceeds AE2 AETextField 128px cap!" }
        Track-Box "textField($fx,$fy)" $fx $fy $fw 12
        $st = if ($tf.state) { [string]$tf.state } else { 'normal' }
        if ($useExternal) {
            $sy = switch ($st) { 'disabled' { 12 } 'focused' { 24 } default { 0 } }
            Blit-Pixel $base $tfTex 0 $sy 1 12 ($ox + $fx) ($oy + $fy)
            $midW = [Math]::Min(126, $fw - 2)
            Blit-Pixel $base $tfTex 1 $sy $midW 12 ($ox + $fx + 1) ($oy + $fy)
            Blit-Pixel $base $tfTex 127 $sy 1 12 ($ox + $fx + $fw - 1) ($oy + $fy)
        } else {
            Draw-Frame1 $base ($ox + $fx) ($oy + $fy) $fw 12 (C $th.highlight)
            if ($st -eq 'disabled') {
                Fill-R $base ($ox + $fx + 1) ($oy + $fy + 1) ($fw - 2) 2 (C $th.outline)
                Fill-R $base ($ox + $fx + 1) ($oy + $fy + 3) ($fw - 2) 8 (C $th.tfDisabledBg)
            } else {
                Fill-R $base ($ox + $fx + 1) ($oy + $fy + 1) ($fw - 2) 2 (C $th.btnSkirt)
                Fill-R $base ($ox + $fx + 1) ($oy + $fy + 3) ($fw - 2) 8 (C $th.slotShadow)
            }
        }
        $txt = if ($tf.text) { [string]$tf.text } else { '' }
        if ($txt) { Draw-PixelText $base $txt ($ox + $fx + 3) ($oy + $fy + 3) (C '#F2F2F2') 'left' }
        elseif ($tf.placeholder) { Draw-PixelText $base ([string]$tf.placeholder) ($ox + $fx + 3) ($oy + $fy + 3) (C '#DEDFE3') 'left' }
    }
}

# 10. Status badge & texts
if ($layout.statusBadge) {
    $sb = $layout.statusBadge
    $stTxt = [string]$sb.text
    $stW = (Measure-PixelText $stTxt) + 10
    $rx = $ox + [int]$sb.rightX - $stW; $ry = $oy + [int]$sb.y
    Fill-R $base ($rx + 2) ($ry + 2) 3 3 (Palette-Color ([string]$sb.dotColor) $th)
    Draw-PixelText $base $stTxt ($rx + 8) $ry (Palette-Color ([string]$sb.color) $th) 'left'
}
if ($layout.texts) {
    foreach ($tx in $layout.texts) {
        $align = if ($tx.align) { [string]$tx.align } else { 'left' }
        Draw-PixelText $base ([string]$tx.text) ($ox + [int]$tx.x) ($oy + [int]$tx.y) (Palette-Color ([string]$tx.color) $th) $align
    }
}

# Pairwise overlap check
for ($i = 0; $i -lt $boxes.Count; $i++) {
    for ($j = $i + 1; $j -lt $boxes.Count; $j++) {
        $a = $boxes[$i]; $b = $boxes[$j]
        if ($a.x -lt ($b.x + $b.w) -and ($a.x + $a.w) -gt $b.x -and $a.y -lt ($b.y + $b.h) -and ($a.y + $a.h) -gt $b.y) {
            $warnings += "OVERLAP: '$($a.id)' overlaps '$($b.id)'"
        }
    }
}

# Crisp integer scale output
$outBmp = New-Object System.Drawing.Bitmap(($baseW * $Scale), ($baseH * $Scale), [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
for ($y = 0; $y -lt $baseH; $y++) {
    for ($x = 0; $x -lt $baseW; $x++) {
        $px = $base.GetPixel($x, $y); $dx0 = $x * $Scale; $dy0 = $y * $Scale
        for ($yy = 0; $yy -lt $Scale; $yy++) {
            for ($xx = 0; $xx -lt $Scale; $xx++) { $outBmp.SetPixel($dx0 + $xx, $dy0 + $yy, $px) }
        }
    }
}
if ($script:deferredTexts.Count -gt 0) {
    $gOut = [System.Drawing.Graphics]::FromImage($outBmp)
    $fOut = Get-CjkFont (8.5 * $Scale)
    $sfOut = [System.Drawing.StringFormat]::GenericTypographic
    try {
        $gOut.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
        foreach ($dt in $script:deferredTexts) {
            $szOut = $gOut.MeasureString($dt.text, $fOut, 4000, $sfOut)
            $dx = [float]($dt.x * $Scale)
            if ($dt.align -eq 'center') { $dx -= [float]($szOut.Width / 2.0) }
            elseif ($dt.align -eq 'right') { $dx -= [float]$szOut.Width }
            $dy = [float](($dt.y - 1.5) * $Scale)
            $brOut = New-Object System.Drawing.SolidBrush($dt.col)
            try { $gOut.DrawString($dt.text, $fOut, $brOut, $dx, $dy, $sfOut) } finally { $brOut.Dispose() }
        }
    } finally {
        $fOut.Dispose(); $gOut.Dispose()
    }
}
$outDir = Split-Path -Parent $OutPng
if ($outDir -and -not (Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir -Force | Out-Null }
$outBmp.Save($OutPng, [System.Drawing.Imaging.ImageFormat]::Png)
$outBmp.Dispose(); $base.Dispose()
foreach ($t in @($bgTex,$stTex,$vbgTex,$btnNTex,$btnHTex,$btnDTex,$bsTex,$cbTex,$tfTex)) { if ($null -ne $t) { $t.Dispose() } }

$modeLabel = if ($ExtractedRoot) { 'extracted' } elseif ($autoDiscoveredJar) { "jar-auto($(Split-Path -Leaf $Ae2Jar))" } elseif ($Ae2Jar) { 'jar' } else { 'standalone-procedural' }
Write-Output "RENDERED: $OutPng ($($baseW * $Scale)x$($baseH * $Scale), scale=${Scale}x, mode=$modeLabel, theme=$($th.preset))"
if ($modeLabel -eq 'standalone-procedural' -and $isVanillaCore -and (-not $NoAutoJar)) {
    Write-Output 'NOTE: No local AE2 jar auto-discovered; used standalone procedural mode (pass -Ae2Jar <path> for exact jar textures).'
}
if ($warnings.Count -eq 0) {
    Write-Output 'ALIGNMENT CHECK: PASS (0 warnings)'
} else {
    Write-Output "ALIGNMENT CHECK: $($warnings.Count) warning(s)"
    foreach ($w in $warnings) { Write-Output "  - $w" }
}

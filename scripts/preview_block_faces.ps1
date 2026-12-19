# Preview 6-face AE2-style machine blocks (360-degree wrap + cross unfold) with mirror & seam checks.
# Optionally alpha-blits an overlay PNG (e.g. multipart 8x8 socket) onto selected faces.
# Pure ASCII PowerShell 5.1, zero external dependencies.
param(
    [string]$FaceDir = '',
    [string]$Front = '',
    [string]$Back = '',
    [string]$East = '',
    [string]$West = '',
    [string]$Top = '',
    [string]$Bottom = '',
    [string]$OverlayPng = '',
    [string]$OverlayFaces = '',
    [Parameter(Mandatory = $true)][string]$OutPng,
    [int]$Scale = 8
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

function C([string]$hex) {
    $h = $hex.TrimStart('#')
    return [System.Drawing.Color]::FromArgb(255, [Convert]::ToInt32($h.Substring(0,2),16), [Convert]::ToInt32($h.Substring(2,2),16), [Convert]::ToInt32($h.Substring(4,2),16))
}

function Resolve-FacePath([string]$explicit, [string]$faceName) {
    if ($explicit) { return $explicit }
    if ($FaceDir) { return (Join-Path $FaceDir "$faceName.png") }
    throw "Missing path for face '$faceName' (provide -FaceDir or -$faceName)."
}

function Load-Face16([string]$path, [string]$name) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Face PNG not found ($name): $path" }
    $src = [System.Drawing.Bitmap]::new($path)
    try {
        if ($src.Width -ne 16 -or $src.Height -ne 16) {
            throw "Face '$name' must be 16x16 (got $($src.Width)x$($src.Height)): $path"
        }
        $copy = New-Object System.Drawing.Bitmap(16, 16, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        for ($y = 0; $y -lt 16; $y++) {
            for ($x = 0; $x -lt 16; $x++) {
                $copy.SetPixel($x, $y, $src.GetPixel($x, $y))
            }
        }
        return $copy
    } finally {
        $src.Dispose()
    }
}

function Apply-Overlay($faceBmp, $overlayBmp) {
    for ($y = 0; $y -lt 16; $y++) {
        for ($x = 0; $x -lt 16; $x++) {
            $opx = $overlayBmp.GetPixel($x, $y)
            if ($opx.A -eq 0) { continue }
            $a = $opx.A / 255.0
            $bpx = $faceBmp.GetPixel($x, $y)
            $nr = [int][Math]::Round($opx.R * $a + $bpx.R * (1.0 - $a))
            $ng = [int][Math]::Round($opx.G * $a + $bpx.G * (1.0 - $a))
            $nb = [int][Math]::Round($opx.B * $a + $bpx.B * (1.0 - $a))
            $faceBmp.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(255, $nr, $ng, $nb))
        }
    }
}

function Blit-Face($dst, $faceBmp, [int]$dx, [int]$dy, [int]$scale) {
    for ($y = 0; $y -lt 16; $y++) {
        for ($x = 0; $x -lt 16; $x++) {
            $px = $faceBmp.GetPixel($x, $y)
            for ($yy = 0; $yy -lt $scale; $yy++) {
                for ($xx = 0; $xx -lt $scale; $xx++) {
                    $dst.SetPixel(($dx + ($x * $scale) + $xx), ($dy + ($y * $scale) + $yy), $px)
                }
            }
        }
    }
}

function Same-Color($a, $b) {
    return ($a.A -eq $b.A -and $a.R -eq $b.R -and $a.G -eq $b.G -and $a.B -eq $b.B)
}

$faces = [ordered]@{
    front  = Load-Face16 (Resolve-FacePath $Front 'front') 'front'
    back   = Load-Face16 (Resolve-FacePath $Back 'back') 'back'
    east   = Load-Face16 (Resolve-FacePath $East 'east') 'east'
    west   = Load-Face16 (Resolve-FacePath $West 'west') 'west'
    top    = Load-Face16 (Resolve-FacePath $Top 'top') 'top'
    bottom = Load-Face16 (Resolve-FacePath $Bottom 'bottom') 'bottom'
}

$overlayBmp = $null
try {
    # Optional base-layer seam checks BEFORE applying per-face multipart overlays
    $mirrorMatches = 0
    for ($y = 0; $y -lt 16; $y++) {
        for ($x = 0; $x -lt 16; $x++) {
            if (Same-Color ($faces.east.GetPixel($x, $y)) ($faces.west.GetPixel((15 - $x), $y))) {
                $mirrorMatches++
            }
        }
    }
    $mirrorPct = [Math]::Round(($mirrorMatches / 256.0) * 100.0, 2)

    $seamBad = @()
    foreach ($sy in @(11, 13)) {
        if (-not (Same-Color ($faces.west.GetPixel(15, $sy)) ($faces.back.GetPixel(0, $sy)))) {
            $seamBad += "west(15,$sy) != back(0,$sy)"
        }
        if (-not (Same-Color ($faces.back.GetPixel(15, $sy)) ($faces.east.GetPixel(0, $sy)))) {
            $seamBad += "back(15,$sy) != east(0,$sy)"
        }
    }

    if ($OverlayPng -ne '') {
        $overlayBmp = Load-Face16 $OverlayPng 'overlay'
        $targets = @()
        if ($OverlayFaces -ne '') {
            $targets = $OverlayFaces.Split(',') | ForEach-Object { $_.Trim().ToLower() } | Where-Object { $_ }
        } else {
            $targets = @('back')
        }
        foreach ($tf in $targets) {
            if (-not $faces.Contains($tf)) { throw "Unknown overlay face name: '$tf'" }
            Apply-Overlay $faces[$tf] $overlayBmp
        }
        Write-Output "OVERLAY APPLIED: $OverlayPng -> [$($targets -join ', ')]"
    }

    $tile = 16 * $Scale
    $pad = 24
    $wrapW = $tile * 5
    $outW = ($pad * 2) + $wrapW
    $outH = $pad + 26 + $tile + 34 + ($tile * 3) + 28 + $pad

    $canvas = New-Object System.Drawing.Bitmap($outW, $outH, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($canvas)
    $fontTitle = New-Object System.Drawing.Font('Consolas', 11.0, [System.Drawing.FontStyle]::Bold)
    $fontLbl = New-Object System.Drawing.Font('Consolas', 9.0, [System.Drawing.FontStyle]::Regular)
    $brText = New-Object System.Drawing.SolidBrush((C '#E6E9F2'))
    $brMuted = New-Object System.Drawing.SolidBrush((C '#9AA0B4'))
    $penSeam = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(140, 218, 255, 255), 1)
    try {
        $g.Clear((C '#232433'))
        $g.DrawString("AE2 6-Face Block Preview (${Scale}x)  |  mirror=${mirrorPct}%  seams=$(if($seamBad.Count -eq 0){'PASS'}else{'WARN'})", $fontTitle, $brText, [float]$pad, [float]14)

        # Row 1: 360-degree wrap strip (west | front | east | back | west)
        $wy = $pad + 26
        $wrapNames = @('west', 'front', 'east', 'back', 'west')
        for ($i = 0; $i -lt 5; $i++) {
            $wx = $pad + ($i * $tile)
            Blit-Face $canvas $faces[$wrapNames[$i]] $wx $wy $Scale
            $g.DrawString($wrapNames[$i], $fontLbl, $brMuted, [float]($wx + 4), [float]($wy + $tile + 4))
            if ($i -gt 0) { $g.DrawLine($penSeam, $wx, $wy, $wx, ($wy + $tile)) }
        }

        # Row 2: Classic cross unfold centered horizontally
        $cy0 = $wy + $tile + 34
        $cxStart = $pad + [int](($wrapW - ($tile * 4)) / 2)
        Blit-Face $canvas $faces.top ($cxStart + $tile) $cy0 $Scale
        $g.DrawString('top', $fontLbl, $brMuted, [float]($cxStart + $tile + 4), [float]($cy0 - 15))

        $midY = $cy0 + $tile
        $crossNames = @('west', 'front', 'east', 'back')
        for ($i = 0; $i -lt 4; $i++) {
            $cx = $cxStart + ($i * $tile)
            Blit-Face $canvas $faces[$crossNames[$i]] $cx $midY $Scale
            $g.DrawString($crossNames[$i], $fontLbl, $brMuted, [float]($cx + 4), [float]($midY + $tile + 4))
        }

        Blit-Face $canvas $faces.bottom ($cxStart + $tile) ($midY + $tile) $Scale
        $g.DrawString('bottom', $fontLbl, $brMuted, [float]($cxStart + $tile + 4), [float]($midY + ($tile * 2) + 4))

        $outDir = Split-Path -Parent $OutPng
        if ($outDir -and -not (Test-Path -LiteralPath $outDir)) { New-Item -ItemType Directory -Path $outDir -Force | Out-Null }
        $canvas.Save($OutPng, [System.Drawing.Imaging.ImageFormat]::Png)
        Write-Output "PREVIEW SAVED: $OutPng (${outW}x${outH})"
    } finally {
        $penSeam.Dispose(); $brMuted.Dispose(); $brText.Dispose()
        $fontLbl.Dispose(); $fontTitle.Dispose(); $g.Dispose(); $canvas.Dispose()
    }

    if ($mirrorMatches -eq 256) {
        Write-Output "MIRROR CHECK: PASS (100%, east(x,y) == west(15-x,y))"
    } else {
        Write-Output "MIRROR CHECK: WARN ($mirrorPct%, $mirrorMatches/256 pixels match)"
    }
    if ($seamBad.Count -eq 0) {
        Write-Output 'SEAM CHECK: PASS (y=11,13 rear louver corners match)'
    } else {
        Write-Output "SEAM CHECK: WARN ($($seamBad -join '; '))"
    }
} finally {
    foreach ($k in @($faces.Keys)) { $faces[$k].Dispose() }
    if ($null -ne $overlayBmp) { $overlayBmp.Dispose() }
}

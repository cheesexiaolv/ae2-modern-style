# Pure-procedural AE2 1.21.1-style blank machine GUI generator (customizable width/height on 256x256 canvas).
# Pure ASCII PowerShell 5.1, zero external dependencies, zero jar/file reads.
param(
    [int]$Width = 176,
    [int]$Height = 168,
    [bool]$WithInventory = $true,
    [int]$CanvasSize = 256,
    [int]$Scale = 3,
    [string]$OutSheet = 'ae2_blank_gui_256x256.png',
    [string]$OutPreview = 'ae2_blank_gui_preview.png'
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

if ($Width -lt 16 -or $Height -lt 16) { throw 'Width and Height must be >= 16.' }
if ($WithInventory -and $Width -lt 176) { throw 'WithInventory requires Width >= 176.' }
if ($WithInventory -and $Height -lt 88) { throw 'WithInventory requires Height >= 88.' }
if ($CanvasSize -lt $Width -or $CanvasSize -lt $Height) { throw 'CanvasSize must be >= Width and Height.' }

# AE2 1.21.1 measured cool indigo-slate structural palette
$C_TRANSP      = [System.Drawing.Color]::FromArgb(0, 0, 0, 0)
$C_OUTLINE     = [System.Drawing.Color]::FromArgb(255, 65, 63, 84)     # #413F54
$C_HIGHLIGHT   = [System.Drawing.Color]::FromArgb(255, 242, 242, 242)  # #F2F2F2
$C_PANEL_BG    = [System.Drawing.Color]::FromArgb(255, 203, 204, 212)  # #CBCCD4
$C_PANEL_LIP   = [System.Drawing.Color]::FromArgb(255, 135, 143, 165)  # #878FA5
$C_SLOT_SHADOW = [System.Drawing.Color]::FromArgb(255, 154, 159, 180)  # #9A9FB4
$C_SLOT_FILL   = [System.Drawing.Color]::FromArgb(255, 173, 176, 196)  # #ADB0C4

function Fill-Rect($bmp, [int]$x1, [int]$y1, [int]$x2, [int]$y2, $color) {
    for ($y = $y1; $y -le $y2; $y++) {
        for ($x = $x1; $x -le $x2; $x++) { $bmp.SetPixel($x, $y, $color) }
    }
}
function Draw-HLine($bmp, [int]$x1, [int]$x2, [int]$y, $color) {
    for ($x = $x1; $x -le $x2; $x++) { $bmp.SetPixel($x, $y, $color) }
}
function Draw-VLine($bmp, [int]$x, [int]$y1, [int]$y2, $color) {
    for ($y = $y1; $y -le $y2; $y++) { $bmp.SetPixel($x, $y, $color) }
}
function Draw-SlotGrid($bmp, [int]$firstSlotX, [int]$firstSlotY, [int]$cols, [int]$rows) {
    $innerW = $cols * 16 + ($cols - 1) * 2
    $innerH = $rows * 16 + ($rows - 1) * 2
    $fx1 = $firstSlotX - 1; $fy1 = $firstSlotY - 1
    $fx2 = $firstSlotX + $innerW; $fy2 = $firstSlotY + $innerH
    Draw-HLine $bmp $fx1 $fx2 $fy1 $C_HIGHLIGHT
    Draw-HLine $bmp $fx1 $fx2 $fy2 $C_HIGHLIGHT
    Draw-VLine $bmp $fx1 $fy1 $fy2 $C_HIGHLIGHT
    Draw-VLine $bmp $fx2 $fy1 $fy2 $C_HIGHLIGHT
    Fill-Rect $bmp $firstSlotX $firstSlotY ($fx2 - 1) ($fy2 - 1) $C_PANEL_BG
    for ($r = 0; $r -lt $rows; $r++) {
        for ($c = 0; $c -lt $cols; $c++) {
            $sx = $firstSlotX + $c * 18
            $sy = $firstSlotY + $r * 18
            Draw-HLine $bmp $sx ($sx + 15) $sy $C_SLOT_SHADOW
            Fill-Rect $bmp $sx ($sy + 1) ($sx + 15) ($sy + 15) $C_SLOT_FILL
        }
    }
}

$sheet = New-Object System.Drawing.Bitmap($CanvasSize, $CanvasSize, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
Fill-Rect $sheet 0 0 ($CanvasSize - 1) ($CanvasSize - 1) $C_TRANSP

$px2 = $Width - 1; $py2 = $Height - 1
Fill-Rect $sheet 2 2 ($px2 - 2) ($py2 - 4) $C_PANEL_BG
Draw-HLine $sheet 1 ($px2 - 1) 1 $C_HIGHLIGHT
Draw-HLine $sheet 1 ($px2 - 1) ($py2 - 3) $C_HIGHLIGHT
Draw-VLine $sheet 1 1 ($py2 - 3) $C_HIGHLIGHT
Draw-VLine $sheet ($px2 - 1) 1 ($py2 - 3) $C_HIGHLIGHT
Fill-Rect $sheet 1 ($py2 - 2) ($px2 - 1) ($py2 - 1) $C_PANEL_LIP
Draw-HLine $sheet 0 $px2 0 $C_OUTLINE
Draw-HLine $sheet 0 $px2 $py2 $C_OUTLINE
Draw-VLine $sheet 0 0 $py2 $C_OUTLINE
Draw-VLine $sheet $px2 0 $py2 $C_OUTLINE

if ($WithInventory) {
    # Exact common/player_inventory.json coordinates (left=8 centered horizontally if wider than 176)
    $invX = [int](($Width - 160) / 2)
    $invY = $Height - 84
    $hotY = $Height - 26
    Draw-SlotGrid $sheet $invX $invY 9 3
    Draw-SlotGrid $sheet $invX $hotY 9 1
}

$sheetDir = Split-Path -Parent $OutSheet
if ($sheetDir -and -not (Test-Path $sheetDir)) { New-Item -ItemType Directory -Path $sheetDir -Force | Out-Null }
$sheet.Save($OutSheet, [System.Drawing.Imaging.ImageFormat]::Png)

if ($OutPreview -and $Scale -ge 1) {
    $preview = New-Object System.Drawing.Bitmap(($Width * $Scale), ($Height * $Scale), [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($y = 0; $y -lt $Height; $y++) {
        for ($x = 0; $x -lt $Width; $x++) {
            $px = $sheet.GetPixel($x, $y)
            $bx = $x * $Scale; $by = $y * $Scale
            for ($dy = 0; $dy -lt $Scale; $dy++) {
                for ($dx = 0; $dx -lt $Scale; $dx++) {
                    $preview.SetPixel($bx + $dx, $by + $dy, $px)
                }
            }
        }
    }
    $prevDir = Split-Path -Parent $OutPreview
    if ($prevDir -and -not (Test-Path $prevDir)) { New-Item -ItemType Directory -Path $prevDir -Force | Out-Null }
    $preview.Save($OutPreview, [System.Drawing.Imaging.ImageFormat]::Png)
    $preview.Dispose()
}

$sheet.Dispose()
Write-Output "OK: panel=${Width}x${Height}, canvas=${CanvasSize}x${CanvasSize}, inventory=$WithInventory"
Write-Output "Saved sheet:   $OutSheet"
if ($OutPreview) { Write-Output "Saved preview: $OutPreview ($($Width * $Scale)x$($Height * $Scale))" }

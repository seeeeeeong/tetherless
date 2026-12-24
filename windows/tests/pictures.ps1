param([string]$Folder = "$PSScriptRoot\artifacts")

. "$PSScriptRoot\..\tray.ps1"

function Test-Watching {
    $true
}

function Start-Watching {
    return
}

function Save-Glyph([string]$Look, [bool]$Light) {
    $name = if ($Light) { 'light' } else { 'dark' }
    $picture = New-Object Drawing.Bitmap 160, 160
    $graphics = [Drawing.Graphics]::FromImage($picture)
    $graphics.Clear($(if ($Light) { [Drawing.Color]::FromArgb(238, 238, 238) } else { [Drawing.Color]::FromArgb(32, 32, 32) }))
    $graphics.InterpolationMode = 'NearestNeighbor'
    $graphics.DrawImage((New-Glyph $Look $Light), 16, 16, 128, 128)
    $picture.Save("$Folder\glyph-$Look-$name.png")
}

function Save-Menu([string]$Language, [string]$State) {
    [IO.File]::WriteAllText($StateFile, $State)
    [IO.File]::WriteAllText($PauseFile, $(if ($State -eq 'paused') { 'paused' } else { '' }))
    $tray = New-Tray $Language
    Update-Tray $tray
    $menu = $tray.Parts.Menu
    $menu.Show(0, 0)
    [Windows.Forms.Application]::DoEvents()
    $picture = New-Object Drawing.Bitmap $menu.Width, $menu.Height
    $menu.DrawToBitmap($picture, (New-Object Drawing.Rectangle 0, 0, $menu.Width, $menu.Height))
    $picture.Save("$Folder\menu-$Language-$State.png")
    $menu.Close()
}

New-Item -ItemType Directory -Force $Folder | Out-Null
$StateFile = Join-Path ([IO.Path]::GetTempPath()) 'tetherless-picture-state'
$PauseFile = "$StateFile-paused"
foreach ($look in 'connected', 'idle', 'problem') {
    Save-Glyph $look $true
    Save-Glyph $look $false
}
foreach ($language in 'en', 'ko') {
    foreach ($state in 'on', 'blocked', 'paused', 'no-wifi', 'app-closed', 'other-phone', 'other-tunnel', 'missing') {
        Save-Menu $language $state
    }
}
Remove-Item $StateFile

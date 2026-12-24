Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing

$StateFile = Join-Path $PSScriptRoot 'run\state'
$PauseFile = Join-Path $PSScriptRoot 'paused'
$WatchTask = 'Tetherless'
$RunningTask = 4
$HelpUrl = 'https://github.com/seeeeeeong/tetherless#no-internet'
$ThemeKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
$RefreshMilliseconds = 2000
$BalloonMilliseconds = 10000
$TooltipLength = 63

$Texts = @{
    en = @{
        'on'            = "Using your phone's data", 'Everything on this PC goes out through the app on your phone.'
        'blocked'       = 'The phone app stopped', 'Internet is held back so nothing counts as tethering. Open Tetherless on the phone to continue.'
        'paused'        = 'Turned off', "On your phone's hotspot, this PC uses tethering data."
        'no-wifi'       = 'Waiting for your phone', 'Open Tetherless on the phone and join its hotspot. This turns on by itself.'
        'other-network' = 'Waiting for your phone', 'Open Tetherless on the phone and join its hotspot. This turns on by itself.'
        'app-closed'    = "The phone app isn't open", 'This PC is using tethering data. Open Tetherless on the phone to switch.'
        'other-phone'   = 'This is a different phone', 'To use it from now on, run: tetherless auto'
        'other-tunnel'  = 'Another sing-box is running', 'Quit it and Tetherless turns on by itself.'
        'missing'       = "Automatic mode isn't running", 'To start it, run: tetherless auto'
        'automatic'     = 'Turn on automatically'
        'help'          = 'Help'
        'hide'          = 'Hide icon'
    }
    ko = @{
        'on'            = '폰 데이터로 연결됨', '이 PC의 모든 인터넷이 폰의 앱을 거쳐 나갑니다.'
        'blocked'       = '폰 앱이 꺼졌습니다', '테더링으로 새지 않게 인터넷을 막아 두었습니다. 폰에서 Tetherless를 열면 이어집니다.'
        'paused'        = '꺼 두었습니다', '폰 핫스팟에서는 테더링 데이터를 사용합니다.'
        'no-wifi'       = '폰을 기다리는 중', '폰에서 Tetherless를 열고 핫스팟에 연결하면 저절로 켜집니다.'
        'other-network' = '폰을 기다리는 중', '폰에서 Tetherless를 열고 핫스팟에 연결하면 저절로 켜집니다.'
        'app-closed'    = '폰 앱이 열려 있지 않습니다', '지금은 테더링 데이터를 사용합니다. 폰에서 Tetherless를 열면 바뀝니다.'
        'other-phone'   = '다른 폰입니다', '앞으로 이 폰을 쓰려면 실행하세요: tetherless auto'
        'other-tunnel'  = '다른 sing-box가 실행 중입니다', '그것을 종료하면 Tetherless가 저절로 켜집니다.'
        'missing'       = '자동 모드가 꺼져 있습니다', '켜려면 실행하세요: tetherless auto'
        'automatic'     = '자동으로 켜기'
        'help'          = '도움말'
        'hide'          = '아이콘 숨기기'
    }
}

function Get-Text([string]$Language) {
    if ($Texts.ContainsKey($Language)) { $Texts[$Language] } else { $Texts['en'] }
}

function Get-WatchTask {
    try {
        $scheduler = New-Object -ComObject Schedule.Service
        $scheduler.Connect()
        $scheduler.GetFolder('\').GetTask($WatchTask)
    } catch {
        return
    }
}

function Test-Watching {
    $task = Get-WatchTask
    [bool]($task -and $task.State -eq $RunningTask)
}

function Start-Watching {
    try { (Get-WatchTask).Run($null) | Out-Null } catch { return }
}

function Get-State {
    $state = "$(Get-Content -LiteralPath $StateFile -Raw -ErrorAction SilentlyContinue)".Trim()
    if ($Texts['en'].ContainsKey($state) -and (Test-Watching)) { $state } else { 'missing' }
}

function Test-Paused {
    $file = New-Object IO.FileInfo $PauseFile
    $file.Exists -and $file.Length -gt 0
}

function Get-Look([string]$State) {
    switch ($State) {
        'on' { 'connected' }
        { $_ -in 'paused', 'no-wifi', 'other-network' } { 'idle' }
        default { 'problem' }
    }
}

function Test-LightTaskbar {
    $theme = Get-ItemProperty -LiteralPath $ThemeKey -ErrorAction SilentlyContinue
    [bool]($theme -and $theme.PSObject.Properties['SystemUsesLightTheme'] -and $theme.SystemUsesLightTheme)
}

function New-Box([single]$X, [single]$Y, [single]$Width, [single]$Height) {
    New-Object Drawing.RectangleF $X, $Y, $Width, $Height
}

function New-Glyph([string]$Look, [bool]$Light) {
    $bitmap = New-Object Drawing.Bitmap 32, 32
    $graphics = [Drawing.Graphics]::FromImage($bitmap)
    $graphics.SmoothingMode = 'AntiAlias'
    $graphics.ScaleTransform(32 / 24, 32 / 24)
    $base = if ($Light) { [Drawing.Color]::Black } else { [Drawing.Color]::White }
    $color = [Drawing.Color]::FromArgb($(if ($Look -eq 'idle') { 110 } else { 255 }), $base)
    $graphics.DrawArc((New-Object Drawing.Pen $color, 2.5), (New-Box 4.25 5.25 15.5 15.5), 180, 180)
    $graphics.DrawArc((New-Object Drawing.Pen $color, 2.2), (New-Box 9.1 10.1 5.8 5.8), 180, 180)
    $graphics.FillRectangle((New-Object Drawing.SolidBrush $color), (New-Box 10.6 14.5 2.8 6.5))
    if ($Look -eq 'problem') { Add-Warning $graphics }
    $graphics.Dispose()
    $bitmap
}

function Add-Warning($Graphics) {
    $Graphics.FillEllipse((New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(240, 180, 76))), (New-Box 13 12 11 11))
    $mark = New-Object Drawing.SolidBrush ([Drawing.Color]::Black)
    $Graphics.FillRectangle($mark, (New-Box 17.6 14 1.8 4.4))
    $Graphics.FillEllipse($mark, (New-Box 17.5 19.2 2 2))
}

function Get-Icon($Tray, [string]$Look, [bool]$Light) {
    $key = "$Look $Light"
    if (-not $Tray.Drawn.ContainsKey($key)) {
        $Tray.Drawn[$key] = [Drawing.Icon]::FromHandle((New-Glyph $Look $Light).GetHicon())
    }
    $Tray.Drawn[$key]
}

function Add-Line($Menu) {
    $line = $Menu.Items.Add('')
    $line.Enabled = $false
    $line
}

function New-Menu($Text) {
    $menu = New-Object Windows.Forms.ContextMenuStrip
    $title = Add-Line $menu
    $title.Font = New-Object Drawing.Font $title.Font, 'Bold'
    $details = @((Add-Line $menu), (Add-Line $menu))
    $menu.Items.Add('-') | Out-Null
    $automatic = $menu.Items.Add($Text['automatic'])
    $automatic.add_Click({ Switch-Automatic })
    $menu.Items.Add($Text['help']).add_Click({ Start-Process $HelpUrl })
    $menu.Items.Add('-') | Out-Null
    $menu.Items.Add($Text['hide']).add_Click({ [Windows.Forms.Application]::Exit() })
    @{ Menu = $menu; Title = $title; Details = $details; Automatic = $automatic }
}

function Switch-Automatic {
    [IO.File]::WriteAllText($PauseFile, $(if (Test-Paused) { '' } else { 'paused' }))
    Update-Tray $script:Tray
}

function Set-Line($Line, [string]$Text) {
    $Line.Text = $Text
    $Line.Available = [bool]$Text
}

function Show-Detail($Lines, [string]$Text) {
    $sentences = @($Text -split '(?<=\.) ')
    for ($i = 0; $i -lt $Lines.Count; $i++) {
        Set-Line $Lines[$i] $(if ($i -lt $sentences.Count) { $sentences[$i] } else { '' })
    }
}

function Update-Tray($Tray) {
    $state = Get-State
    if ($state -eq 'missing') { Start-Watching }
    $Tray.Parts.Automatic.Enabled = $state -ne 'missing'
    $Tray.Parts.Automatic.Checked = $state -ne 'missing' -and -not (Test-Paused)
    if ($state -eq $Tray.State) { return }
    $Tray.State = $state
    $title, $detail = $Tray.Text[$state]
    Set-Line $Tray.Parts.Title $title
    Show-Detail $Tray.Parts.Details $detail
    $tooltip = "Tetherless: $title"
    $Tray.Icon.Text = $tooltip.Substring(0, [Math]::Min($tooltip.Length, $TooltipLength))
    $Tray.Icon.Icon = Get-Icon $Tray (Get-Look $state) (Test-LightTaskbar)
    if ($state -eq 'blocked') { $Tray.Icon.ShowBalloonTip($BalloonMilliseconds, $title, $detail, 'Warning') }
}

function Show-Menu($Icon) {
    [Windows.Forms.NotifyIcon].GetMethod('ShowContextMenu', [Reflection.BindingFlags]'Instance, NonPublic').Invoke($Icon, $null)
}

function New-Tray([string]$Language) {
    $text = Get-Text $Language
    $parts = New-Menu $text
    $icon = New-Object Windows.Forms.NotifyIcon
    $icon.ContextMenuStrip = $parts.Menu
    $icon.add_MouseUp({ if ($_.Button -eq 'Left') { Show-Menu $this } })
    @{ Icon = $icon; Text = $text; Parts = $parts; State = ''; Drawn = @{} }
}

function Start-Tray {
    $created = $false
    $only = New-Object Threading.Mutex $true, 'Local\TetherlessIcon', ([ref]$created)
    if (-not $created) { return }
    [Windows.Forms.Application]::EnableVisualStyles()
    $script:Tray = New-Tray ([Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName)
    Update-Tray $script:Tray
    $script:Tray.Icon.Visible = $true
    $timer = New-Object Windows.Forms.Timer
    $timer.Interval = $RefreshMilliseconds
    $timer.add_Tick({ Update-Tray $script:Tray })
    $timer.Start()
    [Windows.Forms.Application]::Run()
    $script:Tray.Icon.Dispose()
    $only.Dispose()
}

if ($MyInvocation.InvocationName -ne '.') { Start-Tray }

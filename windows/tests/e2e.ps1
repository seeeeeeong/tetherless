Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

if ($env:CI -ne 'true') { throw 'this test changes the network of the whole PC, so it only runs in CI' }

$Root = Resolve-Path "$PSScriptRoot\..\.."
$Work = Join-Path ([IO.Path]::GetTempPath()) 'tetherless-e2e'
$Artifacts = Join-Path $PSScriptRoot 'artifacts'
$Program = Join-Path $env:LOCALAPPDATA 'Programs\Tetherless'
$ServiceDir = Join-Path $env:ProgramFiles 'Tetherless'
$Hotspot = Join-Path $env:PUBLIC 'tetherless-hotspot'
$PhoneLog = Join-Path $Work 'phone.log'
$PhoneAddress = '127.0.0.2'
$PhoneId = '00000000-0000-4000-8000-000000000001'
$Releases = 'http://127.0.0.1:8099'
$Interface = (Get-NetRoute -DestinationPrefix '0.0.0.0/0' | Sort-Object RouteMetric | Select-Object -First 1).InterfaceIndex
$script:Phone = $null
$script:Visitor = $null

function Assert-That([string]$Label, [scriptblock]$Test) {
    if (-not (& $Test)) { throw "FAIL: $Label" }
    Write-Host "ok: $Label"
}

function Wait-Until([string]$Label, [scriptblock]$Test, [int]$Seconds = 90) {
    $deadline = (Get-Date).AddSeconds($Seconds)
    while (-not (& $Test)) {
        if ((Get-Date) -gt $deadline) { throw "FAIL: $Label" }
        Start-Sleep -Milliseconds 500
    }
    Write-Host "ok: $Label"
}

function Invoke-Tetherless([string]$Command) {
    & tetherless.cmd $Command | Out-Host
    $LASTEXITCODE -eq 0
}

function Get-State {
    $file = Join-Path $ServiceDir 'run\state'
    if (Test-Path $file) { [IO.File]::ReadAllText($file).Trim() }
}

function Start-Phone {
    $arguments = "`"$Root\cli\tests\e2e\fake_phone.py`" --address $PhoneAddress --interface $Interface --id $PhoneId --log `"$PhoneLog`""
    $script:Phone = Start-Process python -ArgumentList $arguments -PassThru -WindowStyle Hidden
}

function Stop-Phone {
    if ($script:Phone) { Stop-Process -Id $script:Phone.Id -Force -ErrorAction SilentlyContinue }
}

function Get-RequestCount {
    if (-not (Test-Path $PhoneLog)) { return 0 }
    @(Select-String -LiteralPath $PhoneLog -Pattern '^example\.com:443$').Count
}

function Get-LineCount {
    if (-not (Test-Path $PhoneLog)) { return 0 }
    @(Get-Content -LiteralPath $PhoneLog).Count
}

function Open-Page([int]$Seconds = 10) {
    & curl.exe -fsS -m $Seconds -o NUL https://example.com
    $LASTEXITCODE -eq 0
}

function Test-UsesPhone {
    $before = Get-RequestCount
    (Open-Page) -and (Get-RequestCount) -gt $before
}

function Test-SkipsPhone {
    $before = Get-LineCount
    (Open-Page) -and (Get-LineCount) -eq $before
}

function Start-ReleaseServer {
    New-Item -ItemType Directory -Force "$Work\releases" | Out-Null
    $files = 'tetherless.ps1', 'tray.ps1', 'bin' | ForEach-Object { "$Root\windows\$_" }
    Compress-Archive -Path $files -DestinationPath "$Work\releases\tetherless-windows.zip" -Force
    Copy-Item "$Root\windows\install.ps1" "$Work\releases"
    $arguments = "-m http.server 8099 --bind 127.0.0.1 --directory `"$Work\releases`""
    Start-Process python -ArgumentList $arguments -PassThru -WindowStyle Hidden
}

function Invoke-LikeUser([string]$Command) {
    & powershell.exe -NoProfile -ExecutionPolicy Restricted -Command "$Command; exit [int](-not `$?)" | Out-Host
    $LASTEXITCODE -eq 0
}

function Invoke-PowerShell7([string]$Command) {
    & pwsh -NoProfile -Command $Command | Out-Host
    $LASTEXITCODE -eq 0
}

function Test-RefusedByAppControl {
    $command = "`$ExecutionContext.SessionState.LanguageMode = 'ConstrainedLanguage'; " +
        "try { irm $Releases/install.ps1 | iex } catch { `"`$_`" }"
    $answer = & powershell.exe -NoProfile -Command $command | Out-String
    Write-Host $answer
    $answer -like '*Smart App Control*' -and -not (Test-Path $Program)
}

function New-Visitor {
    $password = New-Object Security.SecureString
    "aA1!$([Guid]::NewGuid())".ToCharArray() | ForEach-Object { $password.AppendChar($_) }
    New-LocalUser -Name 'visitor' -Password $password | Out-Null
    Add-LocalGroupMember -SID 'S-1-5-32-545' -Member 'visitor'
    New-Object Management.Automation.PSCredential 'visitor', $password
}

function Invoke-AsVisitor([string]$Arguments) {
    $options = @{
        FilePath               = 'powershell.exe'
        ArgumentList           = "-NoProfile -ExecutionPolicy Bypass $Arguments"
        Credential             = $script:Visitor
        WorkingDirectory       = $env:SystemRoot
        RedirectStandardOutput = "$Work\visitor.log"
        Wait                   = $true
        PassThru               = $true
    }
    $process = Start-Process @options
    Get-Content "$Work\visitor.log" | Out-Host
    $process.ExitCode -eq 0
}

function Open-NewTerminal {
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
}

function Install-LikeUser {
    $server = Start-ReleaseServer
    try {
        Start-Sleep -Seconds 2
        $env:TETHERLESS_RELEASES = $Releases
        Assert-That 'explains that app control does not allow it' { Test-RefusedByAppControl }
        Assert-That 'installs with one line' { Invoke-LikeUser "irm $Releases/install.ps1 | iex" }
        Assert-That 'installs again from PowerShell 7' { Invoke-PowerShell7 "irm $Releases/install.ps1 | iex" }
    } finally {
        Stop-Process -Id $server.Id -Force
    }
    Open-NewTerminal
    Assert-That 'runs without changing the script policy' { Invoke-LikeUser 'tetherless version' }
}

function Use-EthernetAsHotspot {
    $script = "$Program\tetherless.ps1"
    $text = [IO.File]::ReadAllText($script)
    foreach ($change in @(
            @("-eq 'Wireless80211'", "-eq 'Ethernet'"),
            @('if ($gateway) {', "if (`$gateway -and (Test-Path '$Hotspot')) {"),
            @('Gateway = $gateway;', "Gateway = '$PhoneAddress';"),
            @("(New-Object Security.Principal.WindowsPrincipal `$identity).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)", '$false'))) {
        if (-not $text.Contains($change[0])) { throw "could not prepare the test network: $($change[0])" }
        $text = $text.Replace($change[0], $change[1])
    }
    [IO.File]::WriteAllText($script, $text)
    New-Item -ItemType File -Force $Hotspot | Out-Null
}

function Save-Picture([string]$Name) {
    New-Item -ItemType Directory -Force $Artifacts | Out-Null
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $screen = [Windows.Forms.Screen]::PrimaryScreen.Bounds
    $bitmap = New-Object Drawing.Bitmap $screen.Width, $screen.Height
    [Drawing.Graphics]::FromImage($bitmap).CopyFromScreen($screen.Location, [Drawing.Point]::Empty, $screen.Size)
    $bitmap.Save("$Artifacts\$Name.png")
}

function Show-Log {
    foreach ($log in "$ServiceDir\run\watch.log", "$ServiceDir\run\sing-box.log", $PhoneLog) {
        Write-Host "--- $log"
        Get-Content $log -Tail 30 -ErrorAction SilentlyContinue | Out-Host
    }
    Get-ScheduledTask -TaskName 'Tetherless*' -ErrorAction SilentlyContinue | Get-ScheduledTaskInfo | Out-Host
}

function Get-ServiceProcess([string]$Name) {
    Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" |
        Where-Object { $_.CommandLine -like "*$ServiceDir*$Name*" } |
        ForEach-Object { Get-Process -Id $_.ProcessId }
}

function Show-Cost {
    $seconds = 20
    $before = @{}
    $processes = @(Get-ServiceProcess 'tetherless.ps1') + @(Get-ServiceProcess 'tray.ps1') + @(Get-Process -Name 'sing-box')
    foreach ($process in $processes) { $before[$process.Id] = $process.CPU }
    Start-Sleep -Seconds $seconds
    foreach ($process in $processes) {
        $process.Refresh()
        $used = ($process.CPU - $before[$process.Id]) / $seconds * 100
        Write-Host ('{0} {1}: {2:n2} % of one core, {3:n0} MB' -f $process.ProcessName, $process.Id, $used, ($process.PrivateMemorySize64 / 1MB))
    }
}

function Test-TrayRunning {
    [bool](Get-ServiceProcess 'tray.ps1')
}

function Stop-Watcher {
    Get-ServiceProcess 'tetherless.ps1' | Stop-Process -Force
}

function Wait-ForQuietMinute {
    while (((Get-ScheduledTaskInfo -TaskName 'Tetherless').NextRunTime - (Get-Date)).TotalSeconds -lt 40) {
        Start-Sleep -Seconds 1
    }
}

function Test-KilledWatcher {
    Wait-ForQuietMinute
    Stop-Watcher
    Wait-Until 'notices that the watcher is gone' { -not (Get-ServiceProcess 'tetherless.ps1') } 5
    Wait-Until 'is started again by the icon' { (Get-ServiceProcess 'tetherless.ps1') -and (Get-State) -eq 'on' } 25
    Get-ServiceProcess 'tray.ps1' | Stop-Process -Force
    Stop-Watcher
    Wait-Until 'is started again without the icon' { (Get-ServiceProcess 'tetherless.ps1') -and (Get-State) -eq 'on' }
    Wait-Until 'sends traffic through the phone after that' { Test-UsesPhone }
}

function Test-Crash {
    Remove-Item $Hotspot
    Stop-Process -Name 'sing-box' -Force
    Wait-Until 'reports that the hotspot is gone after a crash' { (Get-State) -eq 'no-wifi' }
    Assert-That 'goes out directly after the crash' { Test-SkipsPhone }
    New-Item -ItemType File $Hotspot | Out-Null
    Wait-Until 'turns on after the crash' { (Get-State) -eq 'on' }
}

function Test-Update {
    Assert-That 'lets an ordinary user make the pause file read-only' {
        Invoke-AsVisitor "-Command `"[IO.File]::SetAttributes('$ServiceDir\paused', 'ReadOnly')`""
    }
    Assert-That 'auto updates it anyway' { Invoke-Tetherless 'auto' }
    Wait-Until 'sends traffic through the phone after the update' { Test-UsesPhone }
    Wait-Until 'shows the icon after the update' { Test-TrayRunning }
}

function Test-NothingLeft {
    -not (Test-Path $ServiceDir) -and
    -not (Get-ScheduledTask -TaskName 'Tetherless*' -ErrorAction SilentlyContinue) -and
    -not (Get-Process -Name 'sing-box' -ErrorAction SilentlyContinue) -and
    -not (Get-NetFirewallRule -DisplayName 'sing-tun*' -ErrorAction SilentlyContinue) -and
    -not (Test-TrayRunning)
}

function Test-OrdinaryUser {
    $script:Visitor = New-Visitor
    Assert-That 'lets an ordinary user pause' { Invoke-AsVisitor "-File `"$ServiceDir\tetherless.ps1`" pause" }
    Assert-That 'is paused by the ordinary user' { (Get-State) -eq 'paused' }
    Assert-That 'lets an ordinary user resume' { Invoke-AsVisitor "-File `"$ServiceDir\tetherless.ps1`" resume" }
    Wait-Until 'is on again after the ordinary user' { (Get-State) -eq 'on' }
    Assert-That 'doctor works for an ordinary user' {
        Invoke-AsVisitor "-File `"$ServiceDir\tetherless.ps1`" doctor -UserConfig `"$env:PUBLIC\tetherless.json`""
    }
    Assert-That 'lets an ordinary user start the watcher' {
        Invoke-AsVisitor "-Command `"Start-ScheduledTask -TaskName 'Tetherless'`""
    }
    foreach ($action in "Disable-ScheduledTask -TaskName 'Tetherless'", "Unregister-ScheduledTask -TaskName 'Tetherless' -Confirm:`$false") {
        Assert-That "does not let an ordinary user run $action" { -not (Invoke-AsVisitor "-Command `"$action`"") }
    }
    foreach ($name in 'tetherless.ps1', 'tray.ps1', 'sing-box.exe', 'config.json', 'run\state') {
        Assert-That "does not let an ordinary user change $name" {
            -not (Invoke-AsVisitor "-Command `"[IO.File]::OpenWrite('$ServiceDir\$name').Dispose()`"")
        }
    }
    foreach ($action in "WriteAllText('$ServiceDir\new', '')", "Delete('$ServiceDir\paused')") {
        Assert-That "does not let an ordinary user $action" { -not (Invoke-AsVisitor "-Command `"[IO.File]::$action`"") }
    }
}

function Test-Everything {
    Assert-That 'goes out directly at first' { Open-Page }
    Assert-That 'auto turns it on' { Invoke-Tetherless 'auto' }
    Assert-That 'reports that it is on' { (Get-State) -eq 'on' }
    Wait-Until 'sends traffic through the phone' { Test-UsesPhone }
    Assert-That 'doctor finds nothing wrong' { Invoke-Tetherless 'doctor' }
    Assert-That 'doctor works from PowerShell 7' { Invoke-PowerShell7 'tetherless doctor' }
    Assert-That 'status works' { Invoke-Tetherless 'status' }
    Wait-Until 'shows the icon' { Test-TrayRunning }
    Start-Sleep -Seconds 3
    Save-Picture 'on'
    Get-NetFirewallRule -DisplayName 'sing-tun*' | Format-Table DisplayName, Direction, Enabled | Out-Host
    Get-NetConnectionProfile | Format-Table Name, InterfaceAlias, IPv4Connectivity, IPv6Connectivity | Out-Host

    Assert-That 'pauses' { Invoke-Tetherless 'pause' }
    Assert-That 'goes out directly while paused' { Test-SkipsPhone }
    Assert-That 'resumes' { Invoke-Tetherless 'resume' }
    Wait-Until 'turns on again' { (Get-State) -eq 'on' }
    Wait-Until 'sends traffic through the phone again' { Test-UsesPhone }
    Test-OrdinaryUser

    Stop-Phone
    Wait-Until 'reports that the app stopped' { (Get-State) -eq 'blocked' }
    Assert-That 'blocks traffic instead of tethering' { -not (Open-Page 5) }
    Save-Picture 'blocked'
    Start-Phone
    Wait-Until 'continues when the app is back' { (Get-State) -eq 'on' }
    Wait-Until 'sends traffic through the phone after the break' { Test-UsesPhone }

    Remove-Item $Hotspot
    Wait-Until 'reports that the hotspot is gone' { (Get-State) -eq 'no-wifi' }
    Assert-That 'goes out directly away from the hotspot' { Test-SkipsPhone }
    New-Item -ItemType File $Hotspot | Out-Null
    Wait-Until 'turns on when the hotspot is back' { (Get-State) -eq 'on' }

    Show-Cost
    Test-KilledWatcher
    Test-Crash
    Test-Update

    Assert-That 'manual removes automatic mode' { Invoke-Tetherless 'manual' }
    Assert-That 'leaves nothing behind' { Test-NothingLeft }
    Assert-That 'goes out directly in the end' { Test-SkipsPhone }
}

New-Item -ItemType Directory -Force $Work | Out-Null
Install-LikeUser
Use-EthernetAsHotspot
Start-Phone
Start-Sleep -Seconds 2
try {
    Test-Everything
} catch {
    Show-Log
    throw
} finally {
    Stop-Phone
    if (Test-Path $ServiceDir) { Invoke-Tetherless 'manual' | Out-Null }
}

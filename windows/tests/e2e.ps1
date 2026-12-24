Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

if ($env:CI -ne 'true') { throw 'this test changes the network of the whole PC, so it only runs in CI' }

$Root = Resolve-Path "$PSScriptRoot\..\.."
$Work = Join-Path ([IO.Path]::GetTempPath()) 'tetherless-e2e'
$Artifacts = Join-Path $PSScriptRoot 'artifacts'
$Program = Join-Path $env:LOCALAPPDATA 'Programs\Tetherless'
$ServiceDir = Join-Path $env:ProgramFiles 'Tetherless'
$Hotspot = Join-Path $Work 'hotspot'
$PhoneLog = Join-Path $Work 'phone.log'
$PhoneAddress = '127.0.0.2'
$PhoneId = '00000000-0000-4000-8000-000000000001'
$Releases = 'http://127.0.0.1:8099'
$Interface = (Get-NetRoute -DestinationPrefix '0.0.0.0/0' | Sort-Object RouteMetric | Select-Object -First 1).InterfaceIndex
$script:Phone = $null

function Assert-That([string]$Label, [scriptblock]$Test) {
    if (-not (& $Test)) { throw "FAIL: $Label" }
    Write-Host "ok: $Label"
}

function Wait-Until([string]$Label, [scriptblock]$Test) {
    $deadline = (Get-Date).AddSeconds(40)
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

function Open-Page([int]$Seconds = 10) {
    & curl.exe -fsS -m $Seconds -o NUL https://example.com
    $LASTEXITCODE -eq 0
}

function Test-UsesPhone {
    $before = Get-RequestCount
    (Open-Page) -and (Get-RequestCount) -gt $before
}

function Test-SkipsPhone {
    $before = Get-RequestCount
    (Open-Page) -and (Get-RequestCount) -eq $before
}

function Install-LikeUser {
    New-Item -ItemType Directory -Force $Work, "$Work\releases" | Out-Null
    $files = 'tetherless.ps1', 'tetherless.cmd', 'tray.ps1' | ForEach-Object { "$Root\windows\$_" }
    Compress-Archive -Path $files -DestinationPath "$Work\releases\tetherless-windows.zip" -Force
    $server = Start-Process python -ArgumentList "-m http.server 8099 --bind 127.0.0.1 --directory `"$Work\releases`"" -PassThru -WindowStyle Hidden
    try {
        Start-Sleep -Seconds 2
        $env:TETHERLESS_RELEASES = $Releases
        Get-Content "$Root\windows\install.ps1" -Raw | Invoke-Expression
    } finally {
        Stop-Process -Id $server.Id -Force
    }
}

function Use-EthernetAsHotspot {
    $script = "$Program\tetherless.ps1"
    $text = [IO.File]::ReadAllText($script)
    $wired = $text.Replace("-eq 'Wireless80211'", "-eq 'Ethernet'").Replace(
        '    $Interface.GetIPProperties().GatewayAddresses |',
        "    if (-not (Test-Path '$Hotspot')) { return }`n    [pscustomobject]@{ Address = [Net.IPAddress]'$PhoneAddress' } |")
    if ($wired -eq $text) { throw 'could not prepare the test network' }
    [IO.File]::WriteAllText($script, $wired)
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

function Test-TrayRunning {
    [bool](Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" | Where-Object { $_.CommandLine -like '*tray.ps1*' })
}

function Test-NothingLeft {
    -not (Test-Path $ServiceDir) -and
    -not (Get-ScheduledTask -TaskName 'Tetherless*' -ErrorAction SilentlyContinue) -and
    -not (Get-Process -Name 'sing-box' -ErrorAction SilentlyContinue) -and
    -not (Test-TrayRunning)
}

function Test-Everything {
    Assert-That 'goes out directly at first' { Open-Page }
    Assert-That 'auto turns it on' { Invoke-Tetherless 'auto' }
    Assert-That 'reports that it is on' { (Get-State) -eq 'on' }
    Assert-That 'sends traffic through the phone' { Test-UsesPhone }
    Assert-That 'doctor finds nothing wrong' { Invoke-Tetherless 'doctor' }
    Assert-That 'status works' { Invoke-Tetherless 'status' }
    Wait-Until 'shows the icon' { Test-TrayRunning }
    Start-Sleep -Seconds 3
    Save-Picture 'on'

    Assert-That 'pauses' { Invoke-Tetherless 'pause' }
    Assert-That 'goes out directly while paused' { Test-SkipsPhone }
    Assert-That 'resumes' { Invoke-Tetherless 'resume' }
    Wait-Until 'turns on again' { (Get-State) -eq 'on' }
    Wait-Until 'sends traffic through the phone again' { Test-UsesPhone }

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

    Assert-That 'manual removes automatic mode' { Invoke-Tetherless 'manual' }
    Assert-That 'leaves nothing behind' { Test-NothingLeft }
    Assert-That 'goes out directly in the end' { Test-SkipsPhone }
}

Install-LikeUser
Assert-That 'installs' { Invoke-Tetherless 'version' }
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
}

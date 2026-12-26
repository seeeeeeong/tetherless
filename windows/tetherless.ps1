[CmdletBinding()]
param(
    [string]$Command,
    [string]$UserConfig = (Join-Path $env:APPDATA 'Tetherless\config.json'),
    [string]$Report
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$Version = '0.8.1'
$SystemDir = [Environment]::SystemDirectory
$PowerShell = Join-Path $SystemDir 'WindowsPowerShell\v1.0\powershell.exe'
$ProgramFiles = if ($env:ProgramW6432) { $env:ProgramW6432 } else { $env:ProgramFiles }
$ServiceDir = Join-Path $ProgramFiles 'Tetherless'
$ServiceConfig = Join-Path $ServiceDir 'config.json'
$ServiceFiles = 'tetherless.ps1', 'tray.ps1', 'sing-box.exe'
$SingBox = Join-Path $ServiceDir 'sing-box.exe'
$RunDir = Join-Path $ServiceDir 'run'
$StateFile = Join-Path $RunDir 'state'
$WatchLog = Join-Path $RunDir 'watch.log'
$SingBoxConfig = Join-Path $RunDir 'sing-box.json'
$SingBoxLog = Join-Path $RunDir 'sing-box.log'
$PauseFile = Join-Path $ServiceDir 'paused'
$WatchTask = 'Tetherless'
$TrayTask = 'Tetherless Icon'
$NormalPriority = 4
$AllAccessInformation = 0xF
$TunnelName = 'tetherless'
$TunnelAddress = '172.19.0.1'
$ProbeUrl = 'https://www.google.com/generate_204'
$WatchSeconds = 3
$WatchMisses = 3
$WaitSeconds = 30
$ErrorSeconds = 10
$PhoneMilliseconds = 2000
$ReplyLength = 64
$PhoneIdPattern = '^[0-9a-f-]{36}$'
$RealAddressDomains = 'msftconnecttest.com', 'msftncsi.com'

function Write-Line([string]$Text) {
    if ($Report) { Add-Content -LiteralPath $Report -Value $Text } else { Write-Host $Text }
}

function Write-Message([string]$Text) {
    Write-Line "tetherless: $Text"
}

function Write-WatchLog([string]$Text) {
    Add-Content -LiteralPath $WatchLog -Value "$(Get-Date -Format s) $Text"
}

function Show-Usage {
    Write-Line @"
usage: tetherless auto|pause|resume|manual|status|doctor|version

  auto     turn on and off by itself with the phone's hotspot; join it before the first run
  pause    stay off, even on the phone's hotspot, until tetherless resume
  resume   turn on by itself again
  manual   remove automatic mode
  status   show the tunnel and the app on the phone
  doctor   find out why there is no internet and how to fix it

Settings are read from $UserConfig.
"@
}

function Read-Configuration([string]$Path) {
    $settings = [ordered]@{
        PhoneId      = ''
        Hotspot      = ''
        Port         = 1080
        RemoteDns    = '8.8.8.8'
        BypassRoutes = @('100.64.0.0/10', 'fd7a:115c:a1e0::/48')
    }
    if (Test-Path -LiteralPath $Path) {
        $saved = [IO.File]::ReadAllText($Path) | ConvertFrom-Json
        foreach ($property in $saved.PSObject.Properties) { $settings[$property.Name] = $property.Value }
    }
    $port = $settings.Port -as [int]
    if (-not $port -or $port -lt 1 -or $port -gt 65534) {
        throw "Port in $Path must be a number from 1 to 65534: $($settings.Port)"
    }
    $settings.Port = $port
    $settings
}

function Save-Configuration($Settings, [string]$Path) {
    New-Item -ItemType Directory -Force -Path (Split-Path $Path) | Out-Null
    [IO.File]::WriteAllText($Path, ($Settings | ConvertTo-Json))
}

function Get-WifiInterface {
    [Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces() |
        Where-Object { $_.NetworkInterfaceType -eq 'Wireless80211' -and $_.OperationalStatus -eq 'Up' }
}

function Get-Gateway($Interface) {
    $Interface.GetIPProperties().GatewayAddresses |
        ForEach-Object { $_.Address } |
        Where-Object { $_.AddressFamily -eq 'InterNetwork' } |
        Select-Object -First 1 |
        ForEach-Object { $_.ToString() }
}

function Test-Identifying([string]$Name) {
    $Name -match '(\.\.\.|\u2026)$'
}

function Get-NetworkName($Interface) {
    $connection = Get-NetConnectionProfile | Where-Object { $_.InstanceID -eq $Interface.Id }
    if ($connection -and -not (Test-Identifying $connection.Name)) { $connection.Name } else { '' }
}

function Get-Wifi {
    foreach ($interface in Get-WifiInterface) {
        $gateway = Get-Gateway $interface
        if ($gateway) {
            return [pscustomobject]@{ Gateway = $gateway; Network = (Get-NetworkName $interface) }
        }
    }
}

function Test-SameNetwork([string]$Name, [string]$Other) {
    $withoutCounter = { param($text) $text -replace '( \d+)+$', '' }
    $Name -and (& $withoutCounter $Name) -eq (& $withoutCounter $Other)
}

function Read-Reply($Stream) {
    $reply = New-Object byte[] $ReplyLength
    $length = 0
    do {
        $count = $Stream.Read($reply, $length, $reply.Length - $length)
        $length += $count
    } while ($count -and $length -lt $reply.Length -and $reply[$length - 1] -ne [byte][char]"`n")
    ([Text.Encoding]::ASCII.GetString($reply, 0, $length) -split "`r?`n")[0]
}

function Invoke-Phone([string]$Address, [int]$Port, [string]$Request) {
    $client = New-Object Net.Sockets.TcpClient
    try {
        if (-not $client.ConnectAsync($Address, $Port + 1).Wait($PhoneMilliseconds)) { return '' }
        $stream = $client.GetStream()
        $stream.ReadTimeout = $PhoneMilliseconds
        $bytes = [Text.Encoding]::ASCII.GetBytes("$Request`n")
        $stream.Write($bytes, 0, $bytes.Length)
        Read-Reply $stream
    } catch {
        ''
    } finally {
        $client.Dispose()
    }
}

function Get-PhoneId([string]$Address, [int]$Port) {
    $reply = Invoke-Phone $Address $Port 'id'
    if ($reply -match $PhoneIdPattern) { $reply } else { '' }
}

function Test-AppRunning([string]$Address, [int]$Port) {
    (Invoke-Phone $Address $Port 'status') -like 'running *'
}

function New-SingBoxConfig($Settings, [string]$Server) {
    [ordered]@{
        log       = @{ level = 'warn' }
        dns       = [ordered]@{
            servers  = @(
                [ordered]@{ type = 'tcp'; tag = 'remote'; server = $Settings.RemoteDns; detour = 'phone' }
                [ordered]@{ type = 'fakeip'; tag = 'fake'; inet4_range = '198.18.0.0/15' }
            )
            rules    = @(
                [ordered]@{ domain_suffix = $RealAddressDomains; action = 'route'; server = 'remote' }
                [ordered]@{ query_type = @('A', 'AAAA'); action = 'route'; server = 'fake' }
            )
            final    = 'remote'
            strategy = 'ipv4_only'
        }
        inbounds  = @(
            [ordered]@{
                type                  = 'tun'
                interface_name        = $TunnelName
                address               = @("$TunnelAddress/30")
                auto_route            = $true
                strict_route          = $true
                mtu                   = 1500
                route_exclude_address = @($Settings.BypassRoutes)
            }
        )
        outbounds = @(
            [ordered]@{ type = 'socks'; tag = 'phone'; server = $Server; server_port = $Settings.Port }
            [ordered]@{ type = 'direct'; tag = 'direct' }
        )
        route     = [ordered]@{
            rules                   = @(
                @{ action = 'sniff' }
                [ordered]@{ protocol = 'dns'; action = 'hijack-dns' }
                [ordered]@{ ip_is_private = $true; outbound = 'direct' }
            )
            final                   = 'phone'
            auto_detect_interface   = $true
            default_domain_resolver = 'remote'
        }
    } | ConvertTo-Json -Depth 8
}

function Test-TunnelInterface {
    $addresses = [Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces() |
        Where-Object { $_.Name -eq $TunnelName -and $_.OperationalStatus -eq 'Up' } |
        ForEach-Object { $_.GetIPProperties().UnicastAddresses } |
        ForEach-Object { $_.Address.ToString() }
    $addresses -contains $TunnelAddress
}

function Get-OwnSingBox {
    Get-Process -Name 'sing-box' -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $SingBox }
}

function Test-OtherSingBox {
    [bool](Get-Process -Name 'sing-box' -ErrorAction SilentlyContinue | Where-Object { $_.Path -ne $SingBox })
}

function Start-Tunnel($Settings, [string]$Server) {
    [IO.File]::WriteAllText($SingBoxConfig, (New-SingBoxConfig $Settings $Server))
    $process = Start-Process -FilePath $SingBox -ArgumentList "run -c `"$SingBoxConfig`"" `
        -RedirectStandardError $SingBoxLog -NoNewWindow -PassThru
    try {
        Wait-ForTunnel $process
    } catch {
        Stop-Tunnel
        throw
    }
}

function Wait-ForTunnel($Process) {
    $deadline = (Get-Date).AddSeconds($WaitSeconds)
    while (-not (Test-TunnelInterface)) {
        if ($Process.HasExited -or (Get-Date) -gt $deadline) {
            throw "sing-box did not start: $(Get-Content -LiteralPath $SingBoxLog -Tail 5)"
        }
        Start-Sleep -Milliseconds 200
    }
}

function Stop-Tunnel {
    $running = Get-OwnSingBox
    if ($running) {
        $running | Stop-Process -Force
        $running | Wait-Process -Timeout $WaitSeconds -ErrorAction SilentlyContinue
    }
    Clear-DnsClientCache
}

function Test-TunnelRunning {
    [bool](Get-OwnSingBox)
}

function Test-Paused {
    $file = New-Object IO.FileInfo $PauseFile
    $file.Exists -and $file.Length -gt 0
}

function New-PauseFile([string]$Text) {
    if (Test-Path -LiteralPath $PauseFile) { Remove-Item -LiteralPath $PauseFile -Force }
    [IO.File]::WriteAllText($PauseFile, $Text)
    & (Join-Path $SystemDir 'icacls.exe') $PauseFile /grant '*S-1-5-32-545:(R,W)' | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "could not open $PauseFile for the users of this PC" }
}

function Set-Pause([bool]$Paused) {
    $text = if ($Paused) { 'paused' } else { '' }
    if (Test-Administrator) { New-PauseFile $text } else { [IO.File]::WriteAllText($PauseFile, $text) }
}

function Write-State($Watch, [string]$State) {
    if ($Watch.State -eq $State) { return }
    $Watch.State = $State
    [IO.File]::WriteAllText($StateFile, "$State`n")
}

function Find-Phone($Settings, $Wifi) {
    if (-not $Wifi) { return 'no-wifi' }
    if (-not (Test-SameNetwork $Settings.Hotspot $Wifi.Network)) { return 'other-network' }
    if (Test-OtherSingBox) { return 'other-tunnel' }
    $id = Get-PhoneId $Wifi.Gateway $Settings.Port
    if (-not $id) { return 'app-closed' }
    if ($id -ne $Settings.PhoneId) { return 'other-phone' }
    'ready'
}

function Wait-ForPhone($Settings, $Watch, $Wifi) {
    if ($Watch.Server) {
        Stop-Tunnel
        $Watch.Server = ''
    }
    $Watch.Misses = 0
    $Watch.Silent = 0
    $found = Find-Phone $Settings $Wifi
    if ($found -eq 'ready') {
        Start-Tunnel $Settings $Wifi.Gateway
        $Watch.Server = $Wifi.Gateway
        Write-WatchLog "on, all traffic goes through $($Watch.Server):$($Settings.Port)"
        $found = 'on'
    }
    Write-State $Watch $found
}

function Watch-App($Settings, $Watch) {
    if (Test-AppRunning $Watch.Server $Settings.Port) {
        if ($Watch.Silent -ge $WatchMisses) { Write-WatchLog 'the app is back' }
        $Watch.Silent = 0
        Write-State $Watch 'on'
        return
    }
    $Watch.Silent++
    if ($Watch.Silent -lt $WatchMisses) { return }
    if ($Watch.Silent -eq $WatchMisses) { Write-WatchLog 'the app stopped, so internet is blocked' }
    Write-State $Watch 'blocked'
}

function Watch-Tunnel($Settings, $Watch, $Wifi) {
    if ($Wifi -and $Wifi.Gateway -eq $Watch.Server) {
        $Watch.Misses = 0
        Watch-App $Settings $Watch
        return
    }
    $Watch.Misses++
    if ($Watch.Misses -ge $WatchMisses) {
        Stop-Tunnel
        Write-WatchLog 'off, the hotspot is gone'
    }
}

function Watch-Pause($Watch) {
    if (Test-TunnelRunning) {
        Stop-Tunnel
        Write-WatchLog 'off, it is paused'
    }
    Write-State $Watch 'paused'
}

function Step-Watch($Settings, $Watch) {
    if (Test-Paused) {
        Watch-Pause $Watch
        return
    }
    $wifi = Get-Wifi
    if (Test-TunnelRunning) {
        Watch-Tunnel $Settings $Watch $wifi
    } else {
        Wait-ForPhone $Settings $Watch $wifi
    }
}

function Write-Problem($Watch, [string]$Problem) {
    if ($Problem -ne $Watch.Problem) { Write-WatchLog "error: $Problem" }
    $Watch.Problem = $Problem
    $Watch.State = ''
    Remove-Item -LiteralPath $StateFile -ErrorAction SilentlyContinue
}

function New-Watch {
    @{ State = ''; Server = ''; Misses = 0; Silent = 0; Problem = '' }
}

function Invoke-Watch {
    $settings = Read-Configuration $ServiceConfig
    $watch = New-Watch
    Remove-Item -LiteralPath $StateFile -ErrorAction SilentlyContinue
    Stop-Tunnel
    try {
        while ($true) {
            try {
                Step-Watch $settings $watch
            } catch {
                Write-Problem $watch "$_"
                Start-Sleep -Seconds $ErrorSeconds
            }
            Start-Sleep -Seconds $WatchSeconds
        }
    } finally {
        Stop-Tunnel
        Remove-Item -LiteralPath $StateFile -ErrorAction SilentlyContinue
    }
}

function Test-Installed {
    Test-Path -LiteralPath $ServiceConfig
}

function Test-Watching {
    [bool](Get-ScheduledTask -TaskName $WatchTask -ErrorAction SilentlyContinue | Where-Object { $_.State -eq 'Running' })
}

function Get-State {
    $state = if (Test-Watching) { "$(Get-Content -LiteralPath $StateFile -Raw -ErrorAction SilentlyContinue)".Trim() }
    if ($state) { $state } else { 'missing' }
}

function Wait-ForState([string[]]$Expected) {
    $deadline = (Get-Date).AddSeconds($WaitSeconds)
    while ((Get-Date) -lt $deadline) {
        if ($Expected -contains (Get-State)) { return $true }
        Start-Sleep -Milliseconds 500
    }
    $false
}

function Test-Administrator {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    (New-Object Security.Principal.WindowsPrincipal $identity).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Invoke-Elevated([string]$Task) {
    if (Test-Administrator) {
        & $Task
        return
    }
    $output = [IO.Path]::GetTempFileName()
    $arguments = "-NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$PSCommandPath`" $Task " +
        "-UserConfig `"$UserConfig`" -Report `"$output`""
    Write-Message 'asking Windows for permission'
    try {
        $process = Start-Process $PowerShell -Verb RunAs -WindowStyle Hidden -ArgumentList $arguments -Wait -PassThru
        Get-Content -LiteralPath $output | ForEach-Object { Write-Line $_ }
        if ($process.ExitCode -ne 0) { throw 'the administrator part failed' }
    } finally {
        Remove-Item -LiteralPath $output
    }
}

function Remove-ServiceTask {
    foreach ($name in $WatchTask, $TrayTask) {
        Unregister-ScheduledTask -TaskName $name -Confirm:$false -ErrorAction SilentlyContinue
    }
    $left = Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" |
        Where-Object { $_.CommandLine -like "*$ServiceDir*" -and $_.ProcessId -ne $PID } |
        ForEach-Object { $_.ProcessId }
    if ($left) {
        Stop-Process -Id $left -Force -ErrorAction SilentlyContinue
        Wait-Process -Id $left -Timeout $WaitSeconds -ErrorAction SilentlyContinue
    }
    Stop-Tunnel
}

function Copy-ServiceFile {
    New-Item -ItemType Directory -Force -Path $RunDir | Out-Null
    foreach ($file in $ServiceFiles) {
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot $file) -Destination $ServiceDir -Force
    }
    Copy-Item -LiteralPath $UserConfig -Destination $ServiceConfig -Force
    [IO.File]::Delete($StateFile)
    New-PauseFile ''
}

function Grant-TaskStart([string]$Name) {
    $scheduler = New-Object -ComObject Schedule.Service
    $scheduler.Connect()
    $task = $scheduler.GetFolder('\').GetTask($Name)
    $task.SetSecurityDescriptor($task.GetSecurityDescriptor($AllAccessInformation) + '(A;;GRGX;;;BU)', 0)
}

function New-TaskSetting([string]$MultipleInstances) {
    New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -Priority $NormalPriority `
        -ExecutionTimeLimit ([TimeSpan]::Zero) -MultipleInstances $MultipleInstances
}

function Register-WatchTask {
    $script = "-NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$ServiceDir\tetherless.ps1`" watch"
    $everyMinute = New-ScheduledTaskTrigger -Once -At (Get-Date) -RepetitionInterval (New-TimeSpan -Minutes 1)
    Register-ScheduledTask -TaskName $WatchTask -Force `
        -Action (New-ScheduledTaskAction -Execute $PowerShell -Argument $script) `
        -Trigger (New-ScheduledTaskTrigger -AtStartup), $everyMinute `
        -Principal (New-ScheduledTaskPrincipal -UserId 'S-1-5-18' -LogonType ServiceAccount -RunLevel Highest) `
        -Settings (New-TaskSetting 'IgnoreNew') | Out-Null
    Grant-TaskStart $WatchTask
    Start-ScheduledTask -TaskName $WatchTask
}

function Register-TrayTask {
    $script = "--headless $PowerShell -NoProfile -ExecutionPolicy Bypass -File `"$ServiceDir\tray.ps1`""
    Register-ScheduledTask -TaskName $TrayTask -Force `
        -Action (New-ScheduledTaskAction -Execute (Join-Path $SystemDir 'conhost.exe') -Argument $script) `
        -Trigger (New-ScheduledTaskTrigger -AtLogOn) `
        -Principal (New-ScheduledTaskPrincipal -GroupId 'S-1-5-32-545' -RunLevel Limited) `
        -Settings (New-TaskSetting 'Parallel') | Out-Null
    Start-ScheduledTask -TaskName $TrayTask
}

function Install-Service {
    Remove-ServiceTask
    Copy-ServiceFile
    Register-WatchTask
    Register-TrayTask
}

function Uninstall-Service {
    Remove-ServiceTask
    Remove-NetFirewallRule -DisplayName "sing-tun ($SingBox)" -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $ServiceDir -Recurse -Force
}

function Test-AwayFromPhone($Settings, $Wifi) {
    (Test-Installed) -and $Settings.PhoneId -and -not ($Wifi -and (Test-SameNetwork $Settings.Hotspot $Wifi.Network))
}

function Invoke-Auto {
    $settings = Read-Configuration $UserConfig
    $wifi = Get-Wifi
    $id = if ($wifi) { Get-PhoneId $wifi.Gateway $settings.Port } else { '' }
    if (-not $id) {
        if (-not (Test-AwayFromPhone $settings $wifi)) {
            throw 'no answer from the phone. Join its hotspot, open the Tetherless app (0.7.0 or later) and try again.'
        }
        Invoke-Elevated 'Install-Service'
        Write-Message "updated. It turns on by itself on the phone's hotspot."
        return
    }
    if (-not $wifi.Network) { throw 'Windows is still setting up this network. Try again in a few seconds.' }
    $settings.PhoneId = $id
    $settings.Hotspot = $wifi.Network
    Save-Configuration $settings $UserConfig
    Invoke-Elevated 'Install-Service'
    Write-Message 'waiting for the tunnel'
    if (-not (Wait-ForState 'on')) { throw 'it did not turn on. Find out why with: tetherless doctor' }
    Write-Message "on and automatic. From now on, join the phone's hotspot with the app open."
    Write-Message 'the icon next to the clock shows the state. Windows may keep it behind the arrow there.'
}

function Invoke-Pause {
    if (-not (Test-Installed)) { throw 'pause is for automatic mode. Run: tetherless auto' }
    Set-Pause $true
    if (-not (Wait-ForState 'paused')) { throw "still on. See $WatchLog" }
    Write-Message "paused. The phone's hotspot counts as tethering again until: tetherless resume"
}

function Invoke-Resume {
    if (-not (Test-Installed)) { throw 'resume is for automatic mode. Run: tetherless auto' }
    Set-Pause $false
    Write-Message "resumed. It turns on by itself on the phone's hotspot."
}

function Invoke-Manual {
    if (-not (Test-Installed)) { throw 'automatic mode is not installed' }
    Invoke-Elevated 'Uninstall-Service'
    Write-Message 'removed automatic mode'
}

function Show-Status {
    $settings = Read-Configuration $UserConfig
    Write-Message $(if (Test-Installed) { Get-State } else { 'off' })
    Write-Line "automatic: $(if (Test-Installed) { 'yes' } else { 'no' })"
    $wifi = Get-Wifi
    $reply = if ($wifi) { Invoke-Phone $wifi.Gateway $settings.Port 'status' } else { '' }
    if ($reply -match '^running (\d+) (\d+)$') {
        Write-Line "phone: running on port $($Matches[1]), $($Matches[2]) open connections"
    } else {
        Write-Line 'phone: not reachable'
    }
}

function Test-Url([string[]]$Options) {
    & (Join-Path $SystemDir 'curl.exe') -s -o NUL -m 8 @Options $ProbeUrl
    $LASTEXITCODE -eq 0
}

function Test-SavedPhone($Settings, $Wifi) {
    $saved = Read-Configuration $ServiceConfig
    (Get-PhoneId $Wifi.Gateway $Settings.Port) -eq $saved.PhoneId -and (Test-SameNetwork $saved.Hotspot $Wifi.Network)
}

function Test-ServiceCurrent {
    $changed = $ServiceFiles | Where-Object {
        (Get-FileHash -LiteralPath (Join-Path $PSScriptRoot $_)).Hash -ne (Get-FileHash -LiteralPath (Join-Path $ServiceDir $_)).Hash
    }
    -not $changed
}

function Confirm-Check([string]$Name, [string]$Fix, [scriptblock]$Test) {
    if (-not (& $Test)) {
        Write-Line "FAIL  $Name"
        Write-Line "      fix: $Fix"
        exit 1
    }
    Write-Line "ok    $Name"
}

function Confirm-Phone($Settings, $Wifi) {
    Confirm-Check 'connected to Wi-Fi' "turn on the phone's hotspot and join it" { [bool]$Wifi }
    Confirm-Check 'the app is running on the phone' 'open Tetherless on the phone and turn it on with the power button' {
        Test-AppRunning $Wifi.Gateway $Settings.Port
    }
    Confirm-Check 'the phone has mobile data' 'turn on mobile data on the phone and check its signal' {
        Test-Url '--socks5-hostname', "$($Wifi.Gateway):$($Settings.Port)"
    }
}

function Confirm-Service($Settings, $Wifi) {
    Confirm-Check 'automatic mode is installed' 'run: tetherless auto' { Test-Installed }
    Confirm-Check 'automatic mode is up to date' 'run: tetherless auto' { Test-ServiceCurrent }
    Confirm-Check 'automatic mode is running' 'run: tetherless auto' { Test-Watching }
    Confirm-Check 'this is the phone and the hotspot saved for automatic mode' 'run: tetherless auto' {
        Test-SavedPhone $Settings $Wifi
    }
    Confirm-Check 'automatic mode is not paused' 'run: tetherless resume' { -not (Test-Paused) }
    Confirm-Check 'no other sing-box is running' 'quit it; Tetherless turns on by itself' { (Get-State) -ne 'other-tunnel' }
    Confirm-Check 'the tunnel is on' "wait ten seconds; if it stays off, see $WatchLog" { (Get-State) -eq 'on' }
    Confirm-Check 'this PC reaches the internet' 'run: tetherless auto' { Test-Url '-4' }
}

function Invoke-Doctor {
    $settings = Read-Configuration $UserConfig
    $wifi = Get-Wifi
    Confirm-Phone $settings $wifi
    Confirm-Service $settings $wifi
    Write-Message 'everything works'
}

function Invoke-Main([string]$Name) {
    switch ($Name) {
        'auto' { Invoke-Auto }
        'pause' { Invoke-Pause }
        'resume' { Invoke-Resume }
        'manual' { Invoke-Manual }
        'status' { Show-Status }
        'doctor' { Invoke-Doctor }
        'version' { Write-Line "tetherless $Version" }
        'watch' { Invoke-Watch }
        'Install-Service' { Install-Service }
        'Uninstall-Service' { Uninstall-Service }
        default {
            Show-Usage
            exit 2
        }
    }
}

if ($MyInvocation.InvocationName -ne '.') {
    try {
        Invoke-Main $Command
    } catch {
        Write-Message $_.Exception.Message
        exit 1
    }
}

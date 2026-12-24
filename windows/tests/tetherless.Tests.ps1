BeforeAll {
    . "$PSScriptRoot\..\tetherless.ps1" -UserConfig "$TestDrive\config.json"

    $PhoneId = '00000000-0000-4000-8000-000000000001'
    $OtherId = '00000000-0000-4000-8000-000000000002'

    function Join-Network([string]$Network, [string]$Gateway = '192.0.2.1') {
        $script:Wifi = [pscustomobject]@{ Gateway = $Gateway; Network = $Network }
    }

    function Step([int]$Times = 1) {
        for ($i = 0; $i -lt $Times; $i++) { Step-Watch $Settings $Watch }
    }
}

Describe 'settings' {
    It 'has defaults' {
        $settings = Read-Configuration "$TestDrive\nothing.json"
        $settings.Port | Should -Be 1080
        $settings.RemoteDns | Should -Be '8.8.8.8'
    }

    It 'keeps names in any language' {
        $settings = Read-Configuration "$TestDrive\nothing.json"
        $settings.Hotspot = [string][char]0xD3F0
        $settings.Port = 2080
        Save-Configuration $settings "$TestDrive\folder\saved.json"
        $saved = Read-Configuration "$TestDrive\folder\saved.json"
        $saved.Hotspot | Should -Be ([string][char]0xD3F0)
        $saved.Port | Should -Be 2080
        $saved.BypassRoutes -join ' ' | Should -Be '100.64.0.0/10 fd7a:115c:a1e0::/48'
    }

    It 'refuses the port <port>' -ForEach @(@{ port = 0 }, @{ port = 65535 }, @{ port = '"text"' }) {
        Set-Content "$TestDrive\wrong.json" "{ `"Port`": $port }"
        { Read-Configuration "$TestDrive\wrong.json" } | Should -Throw '*must be a number*'
    }
}

Describe 'network names' {
    It 'treats <name> and <other> as the same: <same>' -ForEach @(
        @{ name = 'Galaxy'; other = 'Galaxy'; same = $true }
        @{ name = 'Galaxy'; other = 'Galaxy 2'; same = $true }
        @{ name = 'Galaxy 24'; other = 'Galaxy 24 3'; same = $true }
        @{ name = 'Galaxy'; other = 'Home'; same = $false }
        @{ name = ''; other = ''; same = $false }
    ) {
        Test-SameNetwork $name $other | Should -Be $same
    }
}

Describe 'answers of the phone' {
    It 'reads <text> as <reply>' -ForEach @(
        @{ text = "running 1080 0`n"; reply = 'running 1080 0' }
        @{ text = "stopping`r`nmore"; reply = 'stopping' }
        @{ text = 'cut off'; reply = 'cut off' }
        @{ text = ''; reply = '' }
        @{ text = 'x' * 1000; reply = 'x' * 64 }
    ) {
        $stream = New-Object IO.MemoryStream(, [Text.Encoding]::ASCII.GetBytes($text))
        Read-Reply $stream | Should -Be $reply
    }
}

Describe 'sing-box settings' {
    It 'sends everything to the phone' {
        $config = New-SingBoxConfig (Read-Configuration "$TestDrive\nothing.json") '192.0.2.1' | ConvertFrom-Json
        $config.route.final | Should -Be 'phone'
        $config.outbounds[0].server | Should -Be '192.0.2.1'
        $config.outbounds[0].server_port | Should -Be 1080
        $config.inbounds[0].strict_route | Should -BeTrue
        $config.inbounds[0].route_exclude_address.Count | Should -Be 2
        $config.dns.servers[0].server | Should -Be '8.8.8.8'
    }
}

Describe 'watching' {
    BeforeEach {
        New-Item -ItemType Directory -Force "$TestDrive\run", "$TestDrive\control" | Out-Null
        $StateFile = "$TestDrive\run\state"
        $WatchLog = "$TestDrive\run\watch.log"
        $PauseFile = "$TestDrive\control\paused"
        Remove-Item $StateFile, $WatchLog, $PauseFile -ErrorAction SilentlyContinue
        $Settings = Read-Configuration "$TestDrive\nothing.json"
        $Settings.PhoneId = $PhoneId
        $Settings.Hotspot = 'Phone'
        $Watch = New-Watch
        $script:Wifi = $null
        $script:App = $PhoneId
        $script:On = $false
        Mock Get-Wifi { $script:Wifi }
        Mock Get-PhoneId { $script:App }
        Mock Test-AppRunning { [bool]$script:App }
        Mock Test-OtherSingBox { $false }
        Mock Test-TunnelRunning { $script:On }
        Mock Start-Tunnel { $script:On = $true }
        Mock Stop-Tunnel { $script:On = $false }
    }

    It 'waits without Wi-Fi' {
        Step
        Get-State | Should -Be 'no-wifi'
    }

    It 'sends nothing to other networks' {
        Join-Network 'Home'
        Step
        Get-State | Should -Be 'other-network'
        Should -Invoke Get-PhoneId -Times 0
    }

    It 'notices that the app is closed' {
        Join-Network 'Phone'
        $script:App = ''
        Step
        Get-State | Should -Be 'app-closed'
    }

    It 'ignores another phone' {
        Join-Network 'Phone'
        $script:App = $OtherId
        Step
        Get-State | Should -Be 'other-phone'
        $script:On | Should -BeFalse
    }

    It 'leaves another sing-box alone' {
        Mock Test-OtherSingBox { $true }
        Join-Network 'Phone'
        Step
        Get-State | Should -Be 'other-tunnel'
        $script:On | Should -BeFalse
    }

    It 'turns on with the phone' {
        Join-Network 'Phone 2'
        Step
        Get-State | Should -Be 'on'
        $script:On | Should -BeTrue
        Should -Invoke Start-Tunnel -Times 1 -ParameterFilter { $Server -eq '192.0.2.1' }
    }

    It 'says again that it is blocked after a problem' {
        Join-Network 'Phone'
        Step
        $script:App = ''
        Step 3
        Write-Problem $Watch 'something else'
        Step
        Get-State | Should -Be 'blocked'
        @(Select-String -LiteralPath $WatchLog -Pattern 'the app stopped').Count | Should -Be 1
    }

    It 'blocks traffic while the app is stopped' {
        Join-Network 'Phone'
        Step
        $script:App = ''
        Step 2
        Get-State | Should -Be 'on'
        Step 3
        Get-State | Should -Be 'blocked'
        $script:On | Should -BeTrue
        $script:App = $PhoneId
        Step
        Get-State | Should -Be 'on'
    }

    It 'turns off when the hotspot is gone' {
        Join-Network 'Phone'
        Step
        $script:Wifi = $null
        Step 2
        $script:On | Should -BeTrue
        Step 2
        $script:On | Should -BeFalse
        Get-State | Should -Be 'no-wifi'
    }

    It 'follows the phone to a new address' {
        Join-Network 'Phone'
        Step
        Join-Network 'Phone' '198.51.100.1'
        Step 4
        Should -Invoke Start-Tunnel -Times 1 -ParameterFilter { $Server -eq '198.51.100.1' }
        Get-State | Should -Be 'on'
    }

    It 'stays off while it is paused' {
        Join-Network 'Phone'
        Step
        New-Item $PauseFile | Out-Null
        Step 2
        $script:On | Should -BeFalse
        Get-State | Should -Be 'paused'
        Remove-Item $PauseFile
        Step
        Get-State | Should -Be 'on'
    }
}

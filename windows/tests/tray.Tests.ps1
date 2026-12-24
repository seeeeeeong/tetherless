BeforeAll {
    . "$PSScriptRoot\..\tray.ps1"
    $CheckColumn = 30
}

Describe 'texts' {
    It 'says the same things in <_>' -ForEach 'en', 'ko' {
        $Texts[$_].Keys | Sort-Object | Should -Be ($Texts['en'].Keys | Sort-Object)
    }

    It 'falls back to English' {
        (Get-Text 'fr')['help'] | Should -Be 'Help'
    }

    It 'reads Korean correctly' {
        (Get-Text 'ko')['hide'].Length | Should -Be 7
    }
}

Describe 'state' {
    BeforeEach {
        $StateFile = "$TestDrive\state"
        Mock Test-Watching { $true }
    }

    It 'is missing without the service' {
        Get-State | Should -Be 'missing'
    }

    It 'is what the service reports' {
        [IO.File]::WriteAllText($StateFile, "blocked`n")
        Get-State | Should -Be 'blocked'
    }

    It 'is missing when the service does not run any more' {
        [IO.File]::WriteAllText($StateFile, "on`n")
        Mock Test-Watching { $false }
        Get-State | Should -Be 'missing'
    }

    It 'is missing when the report is unknown' {
        [IO.File]::WriteAllText($StateFile, "something new`n")
        Get-State | Should -Be 'missing'
    }
}

Describe 'service' {
    BeforeEach { $WatchTask = 'Tetherless is not installed' }

    It 'does not run without its task' {
        Test-Watching | Should -BeFalse
    }

    It 'cannot be started without its task' {
        { Start-Watching } | Should -Not -Throw
    }
}

Describe 'icon' {
    It 'shows <state> as <look>' -ForEach @(
        @{ state = 'on'; look = 'connected' }
        @{ state = 'paused'; look = 'idle' }
        @{ state = 'other-network'; look = 'idle' }
        @{ state = 'blocked'; look = 'problem' }
        @{ state = 'missing'; look = 'problem' }
    ) {
        Get-Look $state | Should -Be $look
    }

    It 'draws <_>' -ForEach 'connected', 'idle', 'problem' {
        (New-Glyph $_ $false).Width | Should -Be 32
    }
}

Describe 'menu' {
    BeforeEach {
        $StateFile = "$TestDrive\state"
        $PauseFile = "$TestDrive\paused"
        Remove-Item $PauseFile -ErrorAction SilentlyContinue
        Mock Test-Watching { $true }
        Mock Start-Watching { }
        $script:Tray = New-Tray 'en'
    }

    It 'explains the state' {
        [IO.File]::WriteAllText($StateFile, "app-closed`n")
        Update-Tray $script:Tray
        $script:Tray.Parts.Title.Text | Should -Be "The phone app isn't open"
        $script:Tray.Icon.Text | Should -BeLike 'Tetherless: *'
    }

    It 'shows one sentence per line' {
        [IO.File]::WriteAllText($StateFile, "app-closed`n")
        Update-Tray $script:Tray
        $script:Tray.Parts.Details[0].Text | Should -Be 'This PC is using tethering data.'
        $script:Tray.Parts.Details[1].Text | Should -Be 'Open Tetherless on the phone to switch.'
        [IO.File]::WriteAllText($StateFile, "on`n")
        Update-Tray $script:Tray
        $script:Tray.Parts.Details[1].Text | Should -Be ''
    }

    It 'makes room for every sentence in <_>' -ForEach 'en', 'ko' {
        $tray = New-Tray $_
        foreach ($state in 'on', 'blocked', 'paused', 'no-wifi', 'app-closed', 'other-phone', 'other-tunnel', 'missing') {
            [IO.File]::WriteAllText($StateFile, "$state`n")
            Update-Tray $tray
            $tray.Parts.Menu.Show(0, 0)
            foreach ($line in @($tray.Parts.Title) + $tray.Parts.Details | Where-Object { $_.Available }) {
                $needed = $CheckColumn + [Windows.Forms.TextRenderer]::MeasureText($line.Text, $line.Font).Width
                $needed | Should -BeLessOrEqual $tray.Parts.Menu.Width -Because "'$($line.Text)' must fit"
            }
            $tray.Parts.Menu.Close()
        }
    }

    It 'cannot be switched without the service' {
        Remove-Item $StateFile -ErrorAction SilentlyContinue
        Update-Tray $script:Tray
        $script:Tray.Parts.Automatic.Enabled | Should -BeFalse
        $script:Tray.Parts.Automatic.Checked | Should -BeFalse
    }

    It 'starts the service when it does not run' {
        [IO.File]::WriteAllText($StateFile, "on`n")
        Update-Tray $script:Tray
        Should -Invoke Start-Watching -Times 0
        Mock Test-Watching { $false }
        Update-Tray $script:Tray
        Should -Invoke Start-Watching -Times 1 -Exactly
    }

    It 'pauses and resumes' {
        [IO.File]::WriteAllText($StateFile, "on`n")
        Update-Tray $script:Tray
        $script:Tray.Parts.Automatic.Checked | Should -BeTrue
        Switch-Automatic
        Test-Paused | Should -BeTrue
        $script:Tray.Parts.Automatic.Checked | Should -BeFalse
        Switch-Automatic
        Test-Paused | Should -BeFalse
    }
}

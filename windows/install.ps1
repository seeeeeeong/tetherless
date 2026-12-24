& {
    if ($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') {
        throw 'tetherless cannot be installed: Smart App Control or another app control policy on this PC does not allow its scripts.'
    }
    Set-StrictMode -Version 3.0
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Add-Type -AssemblyName System.IO.Compression.FileSystem

    $singBox = '1.14.10'
    $checksums = @{
        amd64 = 'd7511909646e200c4e37ca518755d9c111d890eb41db7314e88c92c5f8005a77'
        arm64 = 'd222b986517aaf285e3ded7caa957dadf6f2a5b589ccad853b02fcf33025e2b4'
    }
    $releases = 'https://github.com/seeeeeeong/tetherless/releases/latest/download'
    if ($env:TETHERLESS_RELEASES) { $releases = $env:TETHERLESS_RELEASES }
    $target = Join-Path $env:LOCALAPPDATA 'Programs\Tetherless'
    $commands = Join-Path $target 'bin'
    $work = Join-Path ([IO.Path]::GetTempPath()) "tetherless-$([Guid]::NewGuid())"
    $architecture = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'arm64' } else { 'amd64' }

    function Get-Archive([string]$Url, [string]$Name) {
        $archive = Join-Path $work "$Name.zip"
        Invoke-WebRequest -Uri $Url -OutFile $archive -UseBasicParsing
        $archive
    }

    function Get-Checksum([string]$Path) {
        $stream = [IO.File]::OpenRead($Path)
        try {
            [BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($stream)).Replace('-', '')
        } finally {
            $stream.Dispose()
        }
    }

    function Expand-Zip([string]$Archive, [string]$Name) {
        $folder = Join-Path $work $Name
        [IO.Compression.ZipFile]::ExtractToDirectory($Archive, $folder)
        $folder
    }

    function Add-ToPath([string]$Folder) {
        $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment', $true)
        $path = [string]$key.GetValue('Path', '', 'DoNotExpandEnvironmentNames')
        if (($path -split ';') -notcontains $Folder) {
            $key.SetValue('Path', "$path;$Folder".TrimStart(';'), 'ExpandString')
            [Environment]::SetEnvironmentVariable('TETHERLESS_INSTALLED', '1', 'User')
            [Environment]::SetEnvironmentVariable('TETHERLESS_INSTALLED', [NullString]::Value, 'User')
        }
        $key.Dispose()
        if (($env:Path -split ';') -notcontains $Folder) { $env:Path += ";$Folder" }
    }

    New-Item -ItemType Directory -Force -Path $work, $target | Out-Null
    try {
        Write-Host 'tetherless: downloading'
        $program = Expand-Zip (Get-Archive "$releases/tetherless-windows.zip" 'tetherless') 'program'
        $name = "sing-box-$singBox-windows-$architecture"
        $archive = Get-Archive "https://github.com/SagerNet/sing-box/releases/download/v$singBox/$name.zip" 'sing-box'
        if ((Get-Checksum $archive) -ne $checksums[$architecture]) { throw 'the sing-box download is damaged. Try again.' }
        $engine = Expand-Zip $archive 'engine'
        Copy-Item -Path "$program\*", "$engine\$name\sing-box.exe" -Destination $target -Recurse -Force
    } finally {
        [IO.Directory]::Delete($work, $true)
    }
    Add-ToPath $commands
    Write-Host "tetherless: installed. Join the phone's hotspot with the Tetherless app open, then run: tetherless auto"
}

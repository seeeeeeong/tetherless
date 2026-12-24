& {
    Set-StrictMode -Version 3.0
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

    $singBox = '1.14.10'
    $checksums = @{
        amd64 = 'd7511909646e200c4e37ca518755d9c111d890eb41db7314e88c92c5f8005a77'
        arm64 = 'd222b986517aaf285e3ded7caa957dadf6f2a5b589ccad853b02fcf33025e2b4'
    }
    $releases = 'https://github.com/seeeeeeong/tetherless/releases/latest/download'
    if ($env:TETHERLESS_RELEASES) { $releases = $env:TETHERLESS_RELEASES }
    $target = Join-Path $env:LOCALAPPDATA 'Programs\Tetherless'
    $work = Join-Path ([IO.Path]::GetTempPath()) ([Guid]::NewGuid())
    $architecture = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'arm64' } else { 'amd64' }

    function Get-Archive([string]$Url, [string]$Name) {
        $archive = Join-Path $work "$Name.zip"
        Invoke-WebRequest -Uri $Url -OutFile $archive -UseBasicParsing
        $archive
    }

    New-Item -ItemType Directory -Force -Path $work, $target | Out-Null
    try {
        Write-Host 'tetherless: downloading'
        $tetherlessArchive = Get-Archive "$releases/tetherless-windows.zip" 'tetherless'
        $name = "sing-box-$singBox-windows-$architecture"
        $singBoxArchive = Get-Archive "https://github.com/SagerNet/sing-box/releases/download/v$singBox/$name.zip" 'sing-box'
        if ((Get-FileHash -LiteralPath $singBoxArchive).Hash -ne $checksums[$architecture]) {
            throw 'the sing-box download is damaged. Try again.'
        }
        Expand-Archive -LiteralPath $tetherlessArchive -DestinationPath $target -Force
        Expand-Archive -LiteralPath $singBoxArchive -DestinationPath $work -Force
        Copy-Item -LiteralPath (Join-Path $work "$name\sing-box.exe") -Destination $target -Force
    } finally {
        Remove-Item -LiteralPath $work -Recurse -Force
    }

    $path = [Environment]::GetEnvironmentVariable('Path', 'User')
    if (($path -split ';') -notcontains $target) {
        [Environment]::SetEnvironmentVariable('Path', "$path;$target".TrimStart(';'), 'User')
    }
    if (($env:Path -split ';') -notcontains $target) { $env:Path += ";$target" }
    Write-Host "tetherless: installed. Join the phone's hotspot with the Tetherless app open, then run: tetherless auto"
}

& {
    $ErrorActionPreference = 'Stop'
    if ($env:PROCESSOR_ARCHITECTURE -ne 'AMD64') { throw 'bb3 requires Windows x64.' }

    $repo = 'https://pkgs.bedrock.bio'
    if ($env:BB3_REPOSITORY) { $repo = $env:BB3_REPOSITORY }
    $version = $env:BB3_VERSION
    $base = "$repo/latest/cli"
    if ($version) { $base = "$repo/archive/cli/$version" }
    if ($version -and $version -cnotmatch '^\d+\.\d+\.\d+(-(dev|rc)\.\d+)?$') { throw "Invalid bb3 version: $version" }

    $root = Join-Path $env:LOCALAPPDATA 'bb3'
    $bin = Join-Path $root 'bin'
    $tmp = Join-Path $root ([IO.Path]::GetRandomFileName())
    $zip = Join-Path $tmp 'bb3.zip'
    $url = "$base/bb3-windows-amd64.zip"
    New-Item -ItemType Directory -Path $tmp -Force | Out-Null
    try {
        Invoke-WebRequest -UseBasicParsing $url -OutFile $zip
        $expected = (Invoke-RestMethod "$url.sha256").Trim()
        if ((Get-FileHash $zip -Algorithm SHA256).Hash -ne $expected) { throw 'bb3 checksum mismatch' }
        $stage = Join-Path $tmp 'bin'
        Expand-Archive $zip $stage
        $installed = & "$stage/bb3.exe" --version
        if ($LASTEXITCODE -ne 0 -or $installed -cnotmatch '^bb3 (\d+\.\d+\.\d+(-(dev|rc)\.\d+)?)$') { throw 'Invalid bb3 version' }
        if ($version -and $installed -ne "bb3 $version") { throw 'Unexpected bb3 version' }
        $version = $installed.Substring(4)
        $previous = Join-Path $root 'previous'
        if (Test-Path $previous) {
            if (Test-Path $bin) { Remove-Item $previous -Recurse -Force }
            else { Move-Item $previous $bin }
        }
        if (Test-Path $bin) { Move-Item $bin $previous }
        try {
            Move-Item $stage $bin
        } catch {
            if (Test-Path $previous) { Move-Item $previous $bin }
            throw
        }
        if (Test-Path $previous) { Remove-Item $previous -Recurse -Force }
    } finally {
        Remove-Item -LiteralPath $tmp -Recurse -Force
    }

    $path = [Environment]::GetEnvironmentVariable('Path', 'User')
    if ($path -split ';' -notcontains $bin) {
        [Environment]::SetEnvironmentVariable('Path', "$bin;$path", 'User')
    }
    if ($env:Path -split ';' -notcontains $bin) { $env:Path = "$bin;$env:Path" }
    Write-Host "Installed bb3 $version in $bin"
}

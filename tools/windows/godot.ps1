param(
    [ValidateSet('Setup', 'Editor', 'Play', 'Demo', 'Verify')]
    [string]$Action = 'Editor'
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$localTools = Join-Path $projectRoot '.tools'
$engineRoot = Join-Path $localTools 'godot'
$engineDir = Join-Path $engineRoot '4.6-stable'
$editorName = 'Godot_v4.6-stable_win64.exe'
$consoleName = 'Godot_v4.6-stable_win64_console.exe'
$godot = Join-Path $engineDir $consoleName

if ($Action -eq 'Setup' -and !(Test-Path -LiteralPath $godot -PathType Leaf)) {
    $download = 'https://downloads.godotengine.org/?flavor=stable&platform=windows.64&slug=win64.exe.zip&version=4.6'
    $sha512 = '3b2f0b4b3c490cb1a78db8fd2afc924412edab996b436c08e38957388976e9dfaf203cb50a8916036bc810f68da3dd6b9f16561e6549062ef225b4a97877081b'
    $stage = Join-Path $engineRoot ([guid]::NewGuid().ToString())
    $archive = Join-Path $stage 'godot.zip'
    $extracted = Join-Path $stage 'engine'
    New-Item -ItemType Directory -Path $stage -Force | Out-Null

    try {
        Write-Host 'Downloading Godot 4.6-stable for Windows x64...'
        Invoke-WebRequest -Uri $download -OutFile $archive -UseBasicParsing -TimeoutSec 600
        if ((Get-FileHash -LiteralPath $archive -Algorithm SHA512).Hash -ne $sha512) {
            throw 'The Godot archive does not match the official SHA-512 checksum.'
        }

        Expand-Archive -LiteralPath $archive -DestinationPath $extracted
        if (!(Test-Path -LiteralPath (Join-Path $extracted $editorName) -PathType Leaf) -or
            !(Test-Path -LiteralPath (Join-Path $extracted $consoleName) -PathType Leaf)) {
            throw 'The archive is missing the Godot Windows executables.'
        }
        New-Item -ItemType File -Path (Join-Path $extracted '_sc_') | Out-Null
        [System.IO.Directory]::Move($extracted, $engineDir)
    }
    finally {
        $resolvedStage = (Resolve-Path -LiteralPath $stage).ProviderPath
        if ((Split-Path -Parent $resolvedStage) -eq (Resolve-Path -LiteralPath $engineRoot).ProviderPath) {
            Remove-Item -LiteralPath $resolvedStage -Recurse -Force
        }
    }
}

if (!(Test-Path -LiteralPath $godot -PathType Leaf) -or
    !(Test-Path -LiteralPath (Join-Path $engineDir $editorName) -PathType Leaf)) {
    throw 'Godot 4.6 is missing. Run tools\windows\godot.ps1 Setup first.'
}

$previousAppData = $env:APPDATA
$env:APPDATA = (New-Item -ItemType Directory -Path (Join-Path $localTools 'appdata') -Force).FullName
try {
    if ($Action -in 'Setup', 'Verify') {
        & $godot --headless --path $projectRoot --import
        if ($LASTEXITCODE -ne 0 -or $Action -eq 'Setup') { exit $LASTEXITCODE }
    }

    switch ($Action) {
        'Editor' { & $godot --path $projectRoot --editor }
        'Play'   { & $godot --path $projectRoot }
        'Demo'   { & $godot --path $projectRoot -- --demo }
        'Verify' { & $godot --headless --path $projectRoot --fixed-fps 60 --script res://tests/verify.gd }
    }
    exit $LASTEXITCODE
}
finally {
    $env:APPDATA = $previousAppData
}

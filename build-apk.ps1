$ErrorActionPreference = 'Stop'

flutter build apk --release
if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}

$apkDirectory = Join-Path $PSScriptRoot 'build\app\outputs\flutter-apk'
$sourceApk = Join-Path $apkDirectory 'app-release.apk'
$namedApk = Join-Path $apkDirectory 'Wanderer.apk'

Copy-Item -LiteralPath $sourceApk -Destination $namedApk -Force
Write-Output "Created $namedApk"

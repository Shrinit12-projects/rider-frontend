param(
  [string]$DeviceId = 'emulator-5554',
  [string]$Flutter = 'flutter'
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$envFile = Join-Path $projectRoot '.env'

if (-not (Test-Path -LiteralPath $envFile)) {
  throw 'Missing .env file in the project root.'
}

$tokenLine = Get-Content -LiteralPath $envFile |
  Where-Object { $_ -match '^\s*MAPBOX_TOKEN\s*=' } |
  Select-Object -First 1

if (-not $tokenLine) {
  throw 'MAPBOX_TOKEN is missing from the project .env file.'
}

$mapboxToken = ($tokenLine -replace '^\s*MAPBOX_TOKEN\s*=\s*', '').Trim()
$mapboxToken = $mapboxToken.Trim('"').Trim("'")

if ([string]::IsNullOrWhiteSpace($mapboxToken)) {
  throw 'MAPBOX_TOKEN is empty in the project .env file.'
}

Push-Location $projectRoot
try {
  & $Flutter run -d $DeviceId "--dart-define=ACCESS_TOKEN=$mapboxToken"
  if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
  }
}
finally {
  Pop-Location
}

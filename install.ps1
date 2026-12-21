[CmdletBinding()]
param(
  [string]$Destination = (Join-Path $env:LOCALAPPDATA 'DSH-Portable'),
  [string]$Version = 'latest',
  [string]$ZipPath,
  [switch]$NoLaunch,
  [switch]$NoShortcut,
  [switch]$Web
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$repo = 'stevejoeyms/dsh_package'
$tempRoot = Join-Path $env:TEMP ('dsh-portable-' + [guid]::NewGuid().ToString('N'))

function Write-Step([string]$Message) { Write-Host ('[dsh-portable] ' + $Message) -ForegroundColor Cyan }

try {
  New-Item -ItemType Directory -Force -Path $tempRoot | Out-Null

  if ([string]::IsNullOrWhiteSpace($ZipPath)) {
    $api = if ($Version -eq 'latest') {
      'https://api.github.com/repos/' + $repo + '/releases/latest'
    } else {
      'https://api.github.com/repos/' + $repo + '/releases/tags/' + [uri]::EscapeDataString($Version)
    }
    Write-Step ('resolving release: ' + $Version)
    $release = Invoke-RestMethod -Uri $api -Headers @{ 'User-Agent' = 'dsh-portable-installer' } -TimeoutSec 60
    $asset = @($release.assets | Where-Object { $_.name -match '^DSH-Portable-.*-win-x64\.zip$' }) | Select-Object -First 1
    if (-not $asset) { throw ('No DSH-Portable ZIP asset found on release ' + $release.tag_name) }
    $ZipPath = Join-Path $tempRoot $asset.name
    Write-Step ('downloading ' + $asset.name + ' (' + [math]::Round($asset.size / 1MB, 1) + ' MB)')
    if (Get-Command curl.exe -ErrorAction SilentlyContinue) {
      & curl.exe -L --fail --retry 3 --silent --show-error -o $ZipPath $asset.browser_download_url
      if ($LASTEXITCODE -ne 0) { throw 'Download failed (curl).' }
    } else {
      Invoke-WebRequest -UseBasicParsing -Uri $asset.browser_download_url -OutFile $ZipPath -TimeoutSec 1800
    }
    $sumAsset = @($release.assets | Where-Object { $_.name -eq 'SHA256SUMS.txt' }) | Select-Object -First 1
    if ($sumAsset) {
      $sumPath = Join-Path $tempRoot 'SHA256SUMS.txt'
      Invoke-WebRequest -UseBasicParsing -Uri $sumAsset.browser_download_url -OutFile $sumPath -TimeoutSec 120
      $line = Get-Content -LiteralPath $sumPath | Where-Object { $_ -match [regex]::Escape($asset.name) + '$' } | Select-Object -First 1
      if (-not $line) { throw 'Checksum entry is missing from SHA256SUMS.txt.' }
      $expected = ($line -split '\s+')[0].ToUpperInvariant()
      $actual = (Get-FileHash -LiteralPath $ZipPath -Algorithm SHA256).Hash.ToUpperInvariant()
      if ($expected -ne $actual) { throw ('SHA256 mismatch: expected ' + $expected + ', got ' + $actual) }
      Write-Step 'checksum verified'
    } else {
      Write-Step 'WARNING: SHA256SUMS.txt is missing; skipping checksum verification'
    }
  } else {
    if (-not (Test-Path -LiteralPath $ZipPath)) { throw ('ZIP not found: ' + $ZipPath) }
    $ZipPath = (Resolve-Path -LiteralPath $ZipPath).Path
    Write-Step ('using local ZIP: ' + $ZipPath)
  }

  if (-not (Test-Path -LiteralPath $Destination)) {
    New-Item -ItemType Directory -Force -Path $Destination | Out-Null
  }
  $Destination = (Resolve-Path -LiteralPath $Destination).Path
  $running = @(Get-Process -Name 'DeepSeek Harness' -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq (Join-Path $Destination 'app\DeepSeek Harness.exe') })
  if ($running.Count -gt 0) { throw 'DSH Portable is running from the destination. Quit it before installing an update.' }

  Write-Step ('installing into ' + $Destination)
  if (Get-Command tar.exe -ErrorAction SilentlyContinue) {
    # Extract directly over the destination, stripping the DSH-Portable\ prefix.
    # tar.exe handles the long LibreOffice paths that Copy-Item cannot.
    & tar.exe -xf $ZipPath -C $Destination --strip-components=1
    if ($LASTEXITCODE -ne 0) { throw 'Extraction failed (tar).' }
  } else {
    $stage = Join-Path $tempRoot 'extract'
    New-Item -ItemType Directory -Force -Path $stage | Out-Null
    Expand-Archive -LiteralPath $ZipPath -DestinationPath $stage -Force
    $payload = Join-Path $stage 'DSH-Portable'
    if (-not (Test-Path -LiteralPath (Join-Path $payload 'setup.ps1'))) { throw 'Unexpected ZIP layout: DSH-Portable\setup.ps1 not found.' }
    & robocopy.exe $payload $Destination /E /NFL /NDL /NJH /NJS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { throw ('Copy failed (robocopy exit ' + $LASTEXITCODE + ').') }
  }

  if (-not (Test-Path -LiteralPath (Join-Path $Destination 'setup.ps1'))) { throw 'setup.ps1 is missing after extraction.' }

  Write-Step 'running setup (plugins, skills, runtime config)'
  $setup = Join-Path $Destination 'setup.ps1'
  $setupArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $setup, '-NoPause')
  if ($NoShortcut) { $setupArgs += '-NoShortcut' }
  if ($Web) { $setupArgs += '-Web' }
  & powershell @setupArgs
  if ($LASTEXITCODE -ne 0) { throw 'setup.ps1 failed. See setup.log in the install directory.' }

  $useWebLauncher = [bool]$Web -or (Test-Path -LiteralPath (Join-Path $Destination 'web-home\.web-fallback-active'))
  $launcher = if ($useWebLauncher) { 'start-dsh-web.cmd' } else { 'start-dsh.cmd' }
  $shortcutLabel = if ($useWebLauncher) { '"DSH Portable (Web)"' } else { '"DSH Portable"' }
  Write-Host ''
  Write-Host ('DSH Portable is ready: ' + $Destination) -ForegroundColor Green
  Write-Host ('Start it with ' + $launcher + ', or the ' + $shortcutLabel + ' Start Menu shortcut.')
  if (-not $NoLaunch) {
    Start-Process -FilePath (Join-Path $Destination $launcher) -WorkingDirectory $Destination
  }
} finally {
  if (Test-Path -LiteralPath $tempRoot) { Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction SilentlyContinue }
}
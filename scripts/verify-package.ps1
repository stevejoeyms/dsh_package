[CmdletBinding()]
param(
  [Parameter(Mandatory = $true)][string]$ZipPath,
  [string]$WorkDir = (Join-Path $env:TEMP ('dsh-verify-' + [guid]::NewGuid().ToString('N')))
)
$ErrorActionPreference = 'Stop'
$ZipPath = (Resolve-Path -LiteralPath $ZipPath).Path
if (Test-Path -LiteralPath $WorkDir) { Remove-Item -LiteralPath $WorkDir -Recurse -Force }
New-Item -ItemType Directory -Force -Path $WorkDir | Out-Null
try {
  & tar.exe -xf $ZipPath -C $WorkDir
  if ($LASTEXITCODE -ne 0) { throw 'extraction failed' }
  $pkg = Join-Path $WorkDir 'DSH-Portable'
  & (Join-Path $pkg 'setup.ps1') -NoPause -NoShortcut
  if ($LASTEXITCODE -ne 0) { throw 'setup failed' }
  $profile = Join-Path $pkg 'home\profiles\desktop\package.json'
  $manifest = Get-Content -LiteralPath $profile -Raw | ConvertFrom-Json
  $bundles = @($manifest.dsh.profile.bundles)
  foreach ($expected in @('dsh-meeting-workspace','@local/data-expert','@local/aimem-memory','@local/playwrightme-connection')) {
    if ($bundles -notcontains $expected) { throw ('bundle missing: ' + $expected) }
  }
  foreach ($dir in @('dsh-meeting-workspace','@local\data-expert','@local\aimem-memory','@local\playwrightme-connection')) {
    if (-not (Test-Path -LiteralPath (Join-Path $pkg ('home\profiles\desktop\node_modules\' + $dir)))) { throw ('installed package missing: ' + $dir) }
  }
  $skills = @(Get-ChildItem -LiteralPath (Join-Path $pkg 'home\skills') -Directory)
  if ($skills.Count -lt 9) { throw ('expected 9 skills, got ' + $skills.Count) }
  if (-not (Test-Path -LiteralPath (Join-Path $pkg 'home\playwrightme.json'))) { throw 'playwrightme.json missing' }
  Write-Host 'VERIFY PASS' -ForegroundColor Green
  Write-Host ('Payload: ' + $pkg)
  Write-Host ('Skills: ' + $skills.Count)
} finally {
  if (Test-Path -LiteralPath $WorkDir) { Remove-Item -LiteralPath $WorkDir -Recurse -Force -ErrorAction SilentlyContinue }
}

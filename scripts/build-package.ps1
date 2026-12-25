[CmdletBinding()]
param(
  [Parameter(Mandatory = $true)][string]$PayloadDir,
  [string]$OutputZip = '',
  [string]$Version = ''
)
$ErrorActionPreference = 'Stop'
$PayloadDir = (Resolve-Path -LiteralPath $PayloadDir).Path
$manifest = Get-Content -Raw -LiteralPath (Join-Path $PayloadDir 'VERSION.json') | ConvertFrom-Json
if ($Version -and $Version -ne $manifest.packageVersion) { throw 'Version mismatch' }
if (!$OutputZip) { $OutputZip = Join-Path (Split-Path -Parent $PayloadDir) $manifest.releaseAsset }
$OutputZip = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputZip)
if ((Split-Path -Parent $OutputZip) -eq $PayloadDir) { throw 'Output must be outside the payload' }
if ((Split-Path -Leaf $OutputZip) -ne $manifest.releaseAsset) { throw 'Unexpected asset name' }
$required = @(
  'app/DeepSeek Harness.exe', 'app/resources/app.asar', 'template/profile/package.json',
  'runtime/playwright/node/node.exe', 'runtime/playwright/vendor/node_modules/@playwright/mcp/cli.js',
  'setup.ps1', 'setup.cmd', 'setup-web.cmd', 'start-dsh.cmd', 'start-dsh-web.cmd',
  'scripts/unpack-asar.py', 'scripts/web-cli.mjs',
  'template/local-asr/current', 'verify-package.ps1', 'docs/E2E.md'
)
foreach ($item in $required) {
  if (!(Test-Path -LiteralPath (Join-Path $PayloadDir $item))) { throw "Missing $item" }
}
$entries = @($manifest.artifacts.PSObject.Properties)
$packages = @(Get-ChildItem -LiteralPath (Join-Path $PayloadDir 'plugins') -Filter '*.tgz')
if ($entries.Count -ne 8 -or $packages.Count -ne 8) { throw 'Expected eight plugin archives' }
foreach ($entry in $entries) {
  $file = Join-Path $PayloadDir ('plugins/' + $entry.Name)
  if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $entry.Value) { throw "Invalid $file" }
}
foreach ($dir in 'home','web-home','userdata','setup.log','app/resources/app-unpacked') {
  if (Test-Path -LiteralPath (Join-Path $PayloadDir $dir)) { throw "Unexpected local state: $dir" }
}
$parent = Split-Path -Parent $OutputZip
$temp = Join-Path $parent (([guid]::NewGuid()).ToString() + '.zip')
$sumFile = Join-Path $parent 'SHA256SUMS.txt'
$env:COPYFILE_DISABLE = '1'
try {
  & tar -a -cf $temp -C (Split-Path -Parent $PayloadDir) (Split-Path -Leaf $PayloadDir)
  if ($LASTEXITCODE -ne 0) { throw 'ZIP creation failed' }
  $hash = (Get-FileHash -LiteralPath $temp -Algorithm SHA256).Hash
  Move-Item -LiteralPath $temp -Destination $OutputZip -Force
  ($hash + '  ' + $manifest.releaseAsset) | Set-Content -LiteralPath $sumFile -Encoding ASCII
} finally {
  if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp }
}
$release = Join-Path $parent 'VERSION.json'
$manifest | Add-Member -NotePropertyName releaseSha256 -NotePropertyValue $hash -Force
$manifest | Add-Member -NotePropertyName releaseSize -NotePropertyValue (Get-Item -LiteralPath $OutputZip).Length -Force
[IO.File]::WriteAllText($release, (($manifest | ConvertTo-Json -Depth 10) + "`n"), [Text.UTF8Encoding]::new($false))
& (Join-Path $PSScriptRoot 'verify-package.ps1') -ZipPath $OutputZip -ExpectedVersion $manifest.packageVersion -ReleaseManifest $release
if (!$? -or $LASTEXITCODE -ne 0) { throw 'ZIP verification failed' }

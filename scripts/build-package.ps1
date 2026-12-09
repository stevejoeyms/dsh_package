[CmdletBinding()]
param(
  [Parameter(Mandatory = $true)][string]$PayloadDir,
  [string]$OutputZip = '',
  [string]$Version = '1.0.2'
)
$ErrorActionPreference = 'Stop'
$PayloadDir = (Resolve-Path -LiteralPath $PayloadDir).Path
if ([string]::IsNullOrWhiteSpace($OutputZip)) {
  $OutputZip = Join-Path (Split-Path -Parent $PayloadDir) ('DSH-Portable-' + $Version + '-win-x64.zip')
}
$required = @(
  'app\DeepSeek Harness.exe',
  'app\resources\app.asar',
  'plugins\dsh-meeting-workspace-0.2.8.tgz',
  'plugins\local-data-expert-0.1.2.tgz',
  'plugins\local-aimem-memory-0.1.22.tgz',
  'plugins\local-playwrightme-connection-0.1.6.tgz',
  'runtime\playwright\node\node.exe',
  'template\profile\package.json',
  'setup.ps1',
  'start-dsh.cmd'
)
foreach ($item in $required) {
  if (-not (Test-Path -LiteralPath (Join-Path $PayloadDir $item))) { throw ('Missing payload file: ' + $item) }
}
if (Test-Path -LiteralPath $OutputZip) { Remove-Item -LiteralPath $OutputZip -Force }
$parent = Split-Path -Parent $OutputZip
$name = Split-Path -Leaf $PayloadDir
Push-Location -LiteralPath $parent
try {
  & tar.exe -a -cf $OutputZip $name
  if ($LASTEXITCODE -ne 0) { throw 'tar.exe failed to create the ZIP.' }
} finally { Pop-Location }
$hash = (Get-FileHash -LiteralPath $OutputZip -Algorithm SHA256).Hash
$sumFile = Join-Path $parent 'SHA256SUMS.txt'
($hash + '  ' + (Split-Path -Leaf $OutputZip)) | Set-Content -LiteralPath $sumFile -Encoding ASCII
Write-Host ('Created ' + $OutputZip)
Write-Host ('SHA256 ' + $hash)

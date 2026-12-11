[CmdletBinding()]
param(
  [Parameter(Mandatory = $true)][string]$ZipPath,
  [string]$ExpectedVersion = '',
  [string]$SumsFile = ''
)
$ErrorActionPreference = 'Stop'
$ZipPath = (Resolve-Path -LiteralPath $ZipPath).Path
$zipDir = Split-Path -Parent $ZipPath
if ([string]::IsNullOrWhiteSpace($SumsFile)) { $SumsFile = Join-Path $zipDir 'SHA256SUMS.txt' }
if (-not ('System.IO.Compression.ZipFile' -as [type])) { Add-Type -AssemblyName System.IO.Compression.FileSystem }

function Check([string]$name, [bool]$ok, [string]$detail) {
  if ($ok) { Write-Host ('PASS  ' + $name.PadRight(20) + $detail); return 0 }
  Write-Host ('FAIL  ' + $name.PadRight(20) + $detail)
  return 1
}
function Read-Entry($zip, [string]$path) {
  $e = $zip.GetEntry($path)
  if ($null -eq $e) { return $null }
  $sr = New-Object System.IO.StreamReader($e.Open())
  $txt = $sr.ReadToEnd()
  $sr.Close()
  return $txt
}

$fail = 0
$zip = [System.IO.Compression.ZipFile]::OpenRead($ZipPath)
try {
  $entries = @($zip.Entries | Where-Object { $_.Name -ne '' })
  $names = @($entries | ForEach-Object { $_.FullName })
  $roots = @($names | ForEach-Object { ($_ -split '/')[0] } | Sort-Object -Unique)
  $fail += Check 'single-root' ($roots.Count -eq 1) ('roots=' + ($roots -join ','))
  $root = $roots[0]

  $fail += Check 'setup.ps1' ($names -contains ($root + '/setup.ps1')) 'present'
  $fail += Check 'VERSION.json' ($names -contains ($root + '/VERSION.json')) 'present'
  $fail += Check 'app.asar' ($names -contains ($root + '/app/resources/app.asar')) 'app/resources/app.asar'

  $tgz = @($names | Where-Object { $_ -like ($root + '/plugins/*.tgz') })
  $fail += Check 'plugin-count' ($tgz.Count -eq 4) ('tgz=' + $tgz.Count)
  foreach ($family in @('meeting', 'data-expert', 'aimem', 'playwright')) {
    $hit = @($tgz | Where-Object { $_ -like ('*' + $family + '*') })
    $fail += Check ('plugin-' + $family) ($hit.Count -eq 1) (($hit | ForEach-Object { Split-Path -Leaf $_ }) -join ',')
  }

  $versionJson = (Read-Entry $zip ($root + '/VERSION.json')) | ConvertFrom-Json
  $pkgVersion = [string]$versionJson.packageVersion
  if ($ExpectedVersion -ne '') {
    $fail += Check 'version-json' ($pkgVersion -eq $ExpectedVersion) ('packageVersion=' + $pkgVersion + ' expected=' + $ExpectedVersion)
  } else {
    Write-Output ('INFO  version-json        packageVersion=' + $pkgVersion)
  }
  $aimemTgz = @($tgz | Where-Object { $_ -like '*aimem*' })[0]
  $aimemVersion = ''
  if ($null -ne $versionJson.plugins -and $versionJson.plugins.PSObject.Properties.Name -contains '@local/aimem-memory') {
    $aimemVersion = [string]$versionJson.plugins.'@local/aimem-memory'
    $fail += Check 'version-plugins' ($aimemTgz -like ('*' + $aimemVersion + '*')) ('aimem=' + $aimemVersion + ' tgz=' + (Split-Path -Leaf $aimemTgz))
  }
  $asset = [string]$versionJson.releaseAsset
  if ($asset -ne '') { $fail += Check 'version-asset' ($asset -eq (Split-Path -Leaf $ZipPath)) ('releaseAsset=' + $asset) }

  $setupText = Read-Entry $zip ($root + '/setup.ps1')
  $refs = @($tgz | Where-Object { $setupText.Contains((Split-Path -Leaf $_)) })
  $fail += Check 'setup-refs-all' ($refs.Count -eq $tgz.Count) ('refs=' + $refs.Count + '/' + $tgz.Count)

  $zipBytes = (Get-Item -LiteralPath $ZipPath).Length
  $rawBytes = ($entries | Measure-Object -Property Length -Sum).Sum
  $sha = (Get-FileHash -LiteralPath $ZipPath -Algorithm SHA256).Hash
  $recordedSha = [string]$versionJson.releaseSha256
  if ($recordedSha -match '^[0-9A-Fa-f]{64}$') {
    $fail += Check 'version-sha' ($recordedSha.ToUpper() -eq $sha) ('in-zip=' + $recordedSha.Substring(0, 16) + ' actual=' + $sha.Substring(0, 16))
  } else {
    Write-Output ('INFO  version-sha        deferred: ' + $recordedSha)
  }
  $recordedSize = $versionJson.releaseSize
  if ($null -ne $recordedSize) { $fail += Check 'version-size' ([long]$recordedSize -eq $zipBytes) ('in-zip=' + $recordedSize + ' actual=' + $zipBytes) }

  Write-Output ('INFO  entries=' + $entries.Length + '  zipBytes=' + $zipBytes + '  payloadBytes=' + $rawBytes)
  Write-Output ('INFO  sha256=' + $sha)
  Write-Output ('INFO  root=' + $root)
  foreach ($t in $tgz) { Write-Output ('INFO  tgz  ' + (Split-Path -Leaf $t)) }

  if (Test-Path -LiteralPath $SumsFile) {
    $line = @(Get-Content -LiteralPath $SumsFile | Where-Object { $_ -like ('*' + (Split-Path -Leaf $ZipPath)) })
    $ok = $false
    if ($line.Count -ge 1) { $ok = (((($line[0].Trim()) -split '\s+')[0]).ToUpper() -eq $sha) }
    $fail += Check 'sha256sums' $ok ('file=' + (Split-Path -Leaf $SumsFile))
  } else {
    Write-Output ('INFO  sha256sums         not found: ' + $SumsFile)
  }
}
finally { $zip.Dispose() }

if ($fail -gt 0) { Write-Output ('RESULT FAIL failed=' + $fail); exit 1 }
Write-Output 'RESULT PASS'

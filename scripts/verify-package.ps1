[CmdletBinding()]
param(
  [Parameter(Mandatory = $true)][string]$ZipPath,
  [string]$ExpectedVersion = '',
  [string]$SumsFile = '',
  [string]$ReleaseManifest = ''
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
  $fail += Check 'setup-web.cmd' ($names -contains ($root + '/setup-web.cmd')) 'present'
  $fail += Check 'start-dsh-web.cmd' ($names -contains ($root + '/start-dsh-web.cmd')) 'present'
  $fail += Check 'unpack-asar.py' ($names -contains ($root + '/scripts/unpack-asar.py')) 'present'
  $fail += Check 'web-cli.mjs' ($names -contains ($root + '/scripts/web-cli.mjs')) 'present'
  $fail += Check 'VERSION.json' ($names -contains ($root + '/VERSION.json')) 'present'
  $fail += Check 'app.asar' ($names -contains ($root + '/app/resources/app.asar')) 'app/resources/app.asar'

  $tgz = @($names | Where-Object { $_ -like ($root + '/plugins/*.tgz') })
  $fail += Check 'plugin-count' ($tgz.Count -eq 8) ('tgz=' + $tgz.Count)
  foreach ($family in @('meeting', 'data-expert', 'aimem', 'playwright', 'privacy', 'email-copilot', 'jira', 'ppt-expert')) {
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
  $ext = "$root/extensions/playwright"
  $browser = (Read-Entry $zip "$ext/manifest.json") | ConvertFrom-Json
  $fail += Check 'extension-version' ($browser.manifest_version -eq 3 -and $browser.version -eq $versionJson.playwrightExtension.version) $browser.version
  foreach ($file in 'LICENSE','lib/background.mjs','connect.html','status.html','lib/ui/connect.js','lib/ui/status.js') {
    $fail += Check 'extension-file' ($names -contains "$ext/$file") $file
  }
  $aimemTgz = @($tgz | Where-Object { $_ -like '*aimem*' })[0]
  $aimemVersion = ''
  if ($null -ne $versionJson.plugins -and $versionJson.plugins.PSObject.Properties.Name -contains '@local/aimem-memory') {
    $aimemVersion = [string]$versionJson.plugins.'@local/aimem-memory'
    $fail += Check 'version-plugins' ($aimemTgz -like ('*' + $aimemVersion + '*')) ('aimem=' + $aimemVersion + ' tgz=' + (Split-Path -Leaf $aimemTgz))
  }
  $asset = [string]$versionJson.releaseAsset
  if ($asset -ne '') { $fail += Check 'version-asset' ($asset -eq (Split-Path -Leaf $ZipPath)) ('releaseAsset=' + $asset) }

  $startup = Read-Entry $zip ($root + '/start-dsh.cmd')
  $fail += Check 'desktop-home' ($startup.Contains('%USERPROFILE%\.dsh') -and !$startup.Contains('%ROOT%home')) 'default desktop profile'
  $webStartup = Read-Entry $zip ($root + '/start-dsh-web.cmd')
  $fail += Check 'web-fallback' ($null -ne $webStartup -and $webStartup.Contains('web-home') -and $webStartup.Contains('DSH_PROFILE=web') -and $webStartup.Contains('DSH_INSTALL_DIR=') -and $webStartup.Contains('web-cli.mjs')) 'pure-node web launcher'
  $asar = $zip.GetEntry($root + '/app/resources/app.asar').Open()
  $hasher = [Security.Cryptography.SHA256]::Create()
  try { $asarHash = [BitConverter]::ToString($hasher.ComputeHash($asar)).Replace('-', '') }
  finally { $asar.Dispose(); $hasher.Dispose() }
  $fail += Check 'desktop-asar' ($asarHash -eq $versionJson.asarSha256) $asarHash
  $setupText = Read-Entry $zip ($root + '/setup.ps1')
  $fail += Check 'setup-manifest' ($setupText.Contains('$manifest.artifacts')) 'manifest-driven'
  $artifacts = @($versionJson.artifacts.PSObject.Properties)
  $fail += Check 'artifact-count' ($artifacts.Count -eq 8) ('declared=' + $artifacts.Count)
  foreach ($entry in $artifacts) {
    $member = $zip.GetEntry($root + '/plugins/' + $entry.Name)
    if ($null -eq $member) { throw ('Missing ' + $entry.Name) }
    $hashAlgorithm = [Security.Cryptography.SHA256]::Create()
    $stream = $member.Open()
    try { $sha256 = [BitConverter]::ToString($hashAlgorithm.ComputeHash($stream)).Replace('-', '') }
    finally { $stream.Dispose(); $hashAlgorithm.Dispose() }
    $fail += Check 'plugin-sha256' ($entry.Value -eq $sha256) $entry.Name
  }
  $id = (Read-Entry $zip ($root + '/template/local-asr/current')).Trim()
  $fail += Check 'asr-id' ($id -match '^[0-9a-f]{64}$') $id
  foreach ($file in 'tokens.txt','model.int8.onnx','sherpa-onnx-offline.exe') {
    $fail += Check 'asr-file' ($names -contains "$root/template/local-asr/versions/$id/$file") $file
  }
  $local = @($names | Where-Object { $_ -match '^[^/]+/(home/|web-home/|userdata/|setup\.log$|app/resources/app-unpacked/)' })
  $fail += Check 'clean-profile' ($local.Count -eq 0) ('local files=' + $local.Count)

  $zipBytes = (Get-Item -LiteralPath $ZipPath).Length
  $rawBytes = ($entries | Measure-Object -Property Length -Sum).Sum
  $sha = (Get-FileHash -LiteralPath $ZipPath -Algorithm SHA256).Hash
  # The archive cannot contain its own final digest.
  if ($ReleaseManifest) {
    $external = Get-Content -LiteralPath $ReleaseManifest -Raw -Encoding UTF8 | ConvertFrom-Json
    $fail += Check 'version-sha' ($external.releaseSha256 -eq $sha) 'external VERSION.json'
    $fail += Check 'version-size' ($external.releaseSize -eq $zipBytes) "bytes=$zipBytes"
    foreach ($field in 'packageVersion','releaseAsset','dshVersion','platform','asarSha256') {
      $fail += Check "manifest-$field" ($external.$field -ceq $versionJson.$field) 'external vs embedded'
    }
    foreach ($field in 'sources','plugins','artifacts') {
      $keys = @($versionJson.$field.PSObject.Properties.Name)
      $same = $keys.Count -eq 8 -and @($external.$field.PSObject.Properties.Name).Count -eq 8
      foreach ($key in $keys) {
        if (!$external.$field.$key -or $external.$field.$key -cne $versionJson.$field.$key) { $same = $false }
      }
      $fail += Check "manifest-$field" $same 'external vs embedded'
    }
  }

  Write-Output ('INFO  entries=' + $entries.Length + '  zipBytes=' + $zipBytes + '  payloadBytes=' + $rawBytes)
  Write-Output ('INFO  sha256=' + $sha)
  Write-Output ('INFO  root=' + $root)
  foreach ($t in $tgz) { Write-Output ('INFO  tgz  ' + (Split-Path -Leaf $t)) }

  if (Test-Path -LiteralPath $SumsFile) {
    $line = @(Get-Content -LiteralPath $SumsFile | Where-Object { $_.Trim() -match ('^[a-f0-9]{64}\s+' + [regex]::Escape((Split-Path -Leaf $ZipPath)) + '$') })
    $ok = $false
    if ($line.Count -eq 1) { $ok = (((($line[0].Trim()) -split '\s+')[0]).ToUpper() -eq $sha) }
    $fail += Check 'sha256sums' $ok ('file=' + (Split-Path -Leaf $SumsFile))
  } else {
    throw ('Missing SHA256SUMS: ' + $SumsFile)
  }
}
finally { $zip.Dispose() }

if ($fail -gt 0) { Write-Output ('RESULT FAIL failed=' + $fail); exit 1 }
Write-Output 'RESULT PASS'

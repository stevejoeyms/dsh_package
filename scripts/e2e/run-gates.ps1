# Reference runner for docs/E2E-PLAYBOOK.md. Reads gates.json, expands tokens,
# evaluates expect, prints PASS/FAIL/KNOWNRED/SKIP/MANUAL and writes a receipt.
[CmdletBinding()]
param(
  [string]$Manifest = '',
  [string[]]$Only = @(),
  [string[]]$Skip = @(),
  [switch]$IncludeOptIn,
  [switch]$Strict,
  [switch]$List,
  [string]$Receipt = '',
  [string]$Python = '',
  [string]$Node = '',
  [string]$AimemRepo = '',
  [string]$PackageDir = '',
  [string]$PackageTgz = '',
  [string]$Zip = '',
  [string]$Payload = '',
  [string]$ExpectedVersion = ''
)
$ErrorActionPreference = 'Stop'

function Get-RepoRoot {
  if ($PSScriptRoot) { return (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) }
  return (Get-Location).Path
}
function Find-Dep([string]$relative) {
  $base = Join-Path $env:LOCALAPPDATA 'Programs\DeepSeek Harness\resources\runtime\primary-runtime\dependencies'
  $candidate = Join-Path $base $relative
  if (Test-Path -LiteralPath $candidate) { return $candidate }
  return ''
}
function Test-Named([string]$id, [string]$layer, $set) {
  foreach ($token in $set) {
    if ($token -eq $id -or $token -eq $layer) { return $true }
    if ($id.StartsWith($token + '-')) { return $true }
  }
  return $false
}

$repoRoot = Get-RepoRoot
if (-not $Manifest) { $Manifest = Join-Path $repoRoot 'scripts\e2e\gates.json' }
if (-not (Test-Path -LiteralPath $Manifest)) { Write-Host ('manifest not found: ' + $Manifest); exit 2 }
try { $doc = Get-Content -LiteralPath $Manifest -Raw -Encoding UTF8 | ConvertFrom-Json }
catch { Write-Host ('manifest unreadable: ' + $_.Exception.Message); exit 2 }

if (-not $Python) { $Python = Find-Dep 'python\python.exe' }
if (-not $Node) { $Node = Find-Dep 'node\bin\node.exe' }
if (-not $AimemRepo) {
  $guess = Join-Path $repoRoot '..\ds_aimem'
  if (Test-Path -LiteralPath $guess) { $AimemRepo = (Resolve-Path -LiteralPath $guess).Path }
}
if (-not $ExpectedVersion -and $Zip -and ($Zip -match 'DSH-Portable-(\d+\.\d+\.\d+)')) { $ExpectedVersion = $Matches[1] }

$vars = @{
  python = $Python; node = $Node; aimem_repo = $AimemRepo; dsh_package = $repoRoot;
  package_dir = $PackageDir; package_tgz = $PackageTgz; zip = $Zip;
  payload = $Payload; expected_version = $ExpectedVersion
}

$onlySet = @($Only | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$skipSet = @($Skip | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })

if ($List) {
  foreach ($g in $doc.gates) {
    '{0,-20} {1,-3} {2,-7} optIn={3,-6} {4}' -f $g.id, $g.layer, $g.cost, ([bool]$g.optIn), $g.why
  }
  exit 0
}

Write-Host ('E2E gates  manifest=' + $Manifest)
Write-Host ('            python=' + $(if ($Python) { $Python } else { '<missing>' }))
Write-Host ('            node=' + $(if ($Node) { $Node } else { '<missing>' }))
Write-Host ('            aimem_repo=' + $(if ($AimemRepo) { $AimemRepo } else { '<missing>' }))

$results = @()
$failCount = 0
foreach ($g in $doc.gates) {
  $id = [string]$g.id
  $layer = [string]$g.layer
  if ($onlySet.Count -gt 0 -and -not (Test-Named $id $layer $onlySet)) { continue }
  if ($skipSet.Count -gt 0 -and (Test-Named $id $layer $skipSet)) { continue }

  if ($g.manual) {
    Write-Host ('MANUAL  ' + $id + '  ' + $g.why)
    foreach ($step in @($g.steps)) { Write-Host ('          - ' + $step) }
    $results += [pscustomobject]@{ id = $id; layer = $layer; status = 'MANUAL'; ms = 0; detail = '' }
    continue
  }
  if ($g.optIn -and -not $IncludeOptIn) {
    Write-Host ('SKIP    ' + $id + '  (opt-in; add -IncludeOptIn)')
    $results += [pscustomobject]@{ id = $id; layer = $layer; status = 'SKIP'; ms = 0; detail = 'opt-in' }
    continue
  }

  $missing = @()
  foreach ($need in @($g.requires)) {
    if ($need -and -not $vars[[string]$need]) { $missing += ('-' + $need) }
  }
  if ($missing.Count -gt 0) {
    $status = if ($Strict) { 'FAIL' } else { 'SKIP' }
    $detail = 'missing ' + ($missing -join ' ')
    Write-Host (($status + '    ').Substring(0, 8) + $id + '  ' + $detail)
    if ($status -eq 'FAIL') { $failCount++ }
    $results += [pscustomobject]@{ id = $id; layer = $layer; status = $status; ms = 0; detail = $detail }
    continue
  }

  $expanded = [string]$g.ps
  foreach ($key in $vars.Keys) { $expanded = $expanded.Replace('{' + $key + '}', [string]$vars[$key]) }
  $workdir = [string]$g.cwd
  foreach ($key in $vars.Keys) { $workdir = $workdir.Replace('{' + $key + '}', [string]$vars[$key]) }

  $saved = @{}
  if ($g.env) {
    foreach ($prop in $g.env.PSObject.Properties) {
      $saved[$prop.Name] = [Environment]::GetEnvironmentVariable($prop.Name)
      [Environment]::SetEnvironmentVariable($prop.Name, [string]$prop.Value)
    }
  }

  $pushed = $false
  if ($workdir -and (Test-Path -LiteralPath $workdir)) { Push-Location -LiteralPath $workdir; $pushed = $true }
  $watch = [System.Diagnostics.Stopwatch]::StartNew()
  $global:LASTEXITCODE = 0
  $output = ''
  $previousEap = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  try { $output = (& ([scriptblock]::Create($expanded)) *>&1 | Out-String) }
  catch { $output = (($_ | Out-String) + $output) }
  finally { $ErrorActionPreference = $previousEap }
  $code = $LASTEXITCODE
  $watch.Stop()
  if ($pushed) { Pop-Location }
  foreach ($key in $saved.Keys) { [Environment]::SetEnvironmentVariable($key, $saved[$key]) }

  $problems = @()
  if ($null -ne $g.expect.exit -and $code -ne [int]$g.expect.exit) {
    $problems += ('exit=' + $code + ' want=' + $g.expect.exit)
  }
  foreach ($needle in @($g.expect.contains)) {
    if ($needle -and $output -notlike ('*' + $needle + '*')) { $problems += ('missing "' + $needle + '"') }
  }
  foreach ($needle in @($g.expect.notContains)) {
    if ($needle -and $output -like ('*' + $needle + '*')) { $problems += ('unexpected "' + $needle + '"') }
  }

  $status = if ($problems.Count -eq 0) { 'PASS' } else { 'FAIL' }
  $detail = ($problems -join '; ')
  if ($status -eq 'FAIL' -and $g.knownRed) {
    $until = [datetime]::Parse([string]$g.knownRed.until)
    if ([datetime]::Today -le $until) {
      $status = 'KNOWNRED'
      $detail = $detail + '; known-red until ' + $until.ToString('yyyy-MM-dd') + ': ' + $g.knownRed.reason
    } else {
      $detail = $detail + '; known-red EXPIRED on ' + $until.ToString('yyyy-MM-dd')
    }
  }
  if ($status -eq 'FAIL') { $failCount++ }

  $line = '{0,-8} {1,-20} {2,7:N1}s' -f $status, $id, ($watch.Elapsed.TotalSeconds)
  if ($detail) { $line = $line + '  ' + $detail }
  Write-Host $line
  if ($status -eq 'FAIL') {
    $tail = ($output -split "`n" | Select-Object -Last 8) -join "`n"
    Write-Host ('         --- output tail ---')
    Write-Host ($tail -replace '(?m)^', '         ')
  }
  $results += [pscustomobject]@{ id = $id; layer = $layer; status = $status; ms = [int]$watch.ElapsedMilliseconds; detail = $detail }
}

$pass = @($results | Where-Object { $_.status -eq 'PASS' }).Count
$skipCount = @($results | Where-Object { $_.status -eq 'SKIP' }).Count
$manualCount = @($results | Where-Object { $_.status -eq 'MANUAL' }).Count
$redCount = @($results | Where-Object { $_.status -eq 'KNOWNRED' }).Count
Write-Host ('')
Write-Host ('RESULT  pass=' + $pass + ' fail=' + $failCount + ' knownred=' + $redCount + ' skip=' + $skipCount + ' manual=' + $manualCount)

if ($Receipt) {
  $summary = [pscustomobject]@{
    pass = $pass; fail = $failCount; knownRed = $redCount; skip = $skipCount; manual = $manualCount
  }
  $body = [pscustomobject]@{
    schema = 1
    at = (Get-Date).ToString('o')
    host = $env:COMPUTERNAME
    manifest = $Manifest
    python = $Python
    node = $Node
    aimemRepo = $AimemRepo
    gates = $results
    summary = $summary
  }
  $json = $body | ConvertTo-Json -Depth 6
  Set-Content -LiteralPath $Receipt -Value $json -Encoding UTF8
  Write-Host ('receipt ' + $Receipt)
}

if ($failCount -gt 0) { exit 1 }
exit 0

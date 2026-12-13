# Windows PowerShell 5.1 / PowerShell 7. Commands are fixed, inputs are arguments.
[CmdletBinding()]
param(
  [string[]]$Only = @(), [string[]]$Skip = @(),
  [switch]$IncludeOptIn, [switch]$Strict, [switch]$List,
  [string]$Receipt, [string]$Python, [string]$Node, [string]$AimemRepo,
  [string]$PackageTgz, [string]$Zip, [string]$Payload, [string]$ExpectedVersion
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$manifest = Get-Content -Raw -Encoding UTF8 -LiteralPath "$PSScriptRoot/gates.json" | ConvertFrom-Json
$lock = Get-Content -Raw -Encoding UTF8 -LiteralPath "$root/VERSION.json" | ConvertFrom-Json
function Absolute([string]$value, [string]$fallback) {
  if (!$value) { $value = $fallback }
  return $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($value)
}
$Payload = Absolute $Payload "$root/payload/DSH-Portable"
$deps = "$Payload/app/resources/runtime/primary-runtime/dependencies"
$Python = Absolute $Python "$deps/python/python.exe"
$Node = Absolute $Node "$deps/node/bin/node.exe"
$AimemRepo = Absolute $AimemRepo "$root/../ds_aimem"
$Zip = Absolute $Zip "$root/payload/$($lock.releaseAsset)"
$artifact = @($lock.artifacts.PSObject.Properties | Where-Object Name -Like 'aimem-memory-*.tgz')
if ($artifact.Count -ne 1) { throw 'Expected one AIMem artifact in VERSION.json' }
$PackageTgz = Absolute $PackageTgz "$Payload/plugins/$($artifact[0].Name)"
if (!$ExpectedVersion) { $ExpectedVersion = $lock.packageVersion }
$hostExe = if ($PSVersionTable.PSEdition -eq 'Desktop') { "$PSHOME/powershell.exe" } else { "$PSHOME/pwsh" + $(if ($IsWindows) { '.exe' }) }

function Tokens($items) {
  foreach ($item in $items) {
    foreach ($part in $item.Split(',')) {
      if (!$part.Trim()) { throw 'Empty selector' }
      $part.Trim()
    }
  }
}
$Only = @(Tokens $Only)
$Skip = @(Tokens $Skip)
$valid = @($manifest.gates.id) + @($manifest.gates.layer)
foreach ($token in ($Only + $Skip)) {
  if ($token -notin $valid) { Write-Host "Unknown gate or layer: $token"; exit 2 }
}
$selected = @($manifest.gates | Where-Object {
  (!$Only.Count -or $_.id -in $Only -or $_.layer -in $Only) -and
  $_.id -notin $Skip -and $_.layer -notin $Skip
})
if (!$selected.Count) { Write-Host 'No gates selected'; exit 2 }
if ($List) { $selected | Format-Table id,layer,optIn,manual,why -Wrap; exit 0 }

function Invoke-Checked([string]$exe, [string[]]$arguments, [string]$pattern) {
  # Windows PowerShell maps native stderr (including unittest success) to ErrorRecord.
  $previous = $ErrorActionPreference
  if ($exe -eq 'git') {
    $exe = (Get-Command git -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
  }
  if (!(Test-Path -LiteralPath $exe -PathType Leaf)) { throw "Missing executable: $exe" }
  try {
    $ErrorActionPreference = 'Continue'
    $global:LASTEXITCODE = -1
    $lines = & $exe @arguments 2>&1
    $code = $LASTEXITCODE
  } finally { $ErrorActionPreference = $previous }
  $output = ($lines | ForEach-Object { "$_" }) -join [Environment]::NewLine
  if ($code -ne 0 -or ($pattern -and $output -notmatch $pattern)) {
    Write-Host (($lines | Select-Object -Last 10) -join [Environment]::NewLine)
    throw "exit=$code expected=0 required=$pattern"
  }
  return $output
}
function Assert-Hash($path, $expected) {
  if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $expected) {
    throw "SHA256 mismatch: $(Split-Path -Leaf $path)"
  }
}
function Assert-Source {
  $head = Invoke-Checked git @('-C',$AimemRepo,'rev-parse','HEAD')
  if ($head -ne $lock.sources.ds_aimem) { throw "AIMem HEAD=$head expected=$($lock.sources.ds_aimem)" }
  if (Invoke-Checked git @('-C',$AimemRepo,'status','--porcelain')) { throw 'Dirty AIMem tree' }
}
function Run-Gate($gate) {
  if ($gate.layer -in 'L2','L3') {
    Assert-Hash $PackageTgz $artifact[0].Value
    if ($env:OS -ne 'Windows_NT') { throw 'Requires Windows x64 and Harness Python 3.12' }
  }
  if ($gate.layer -in 'F0','L1') { Assert-Source }
  $py = @('-I','-B','-X','utf8')
  switch ($gate.id) {
    'F0-clean-tree' { return }
    'F1-version-agree' {
      Invoke-Checked $Python ($py + @("$PSScriptRoot/check-version.py",$AimemRepo,'--expect',$lock.plugins.'@local/aimem-memory')) 'VERSION OK'
    }
    'L1-node-tests' {
      Invoke-Checked $Node @('--test','--test-reporter=tap','dsh-plugin/client.test.cjs','dsh-plugin/aimem-admin.test.cjs','dsh-plugin/aimem-llm-bridge.test.cjs','dsh-plugin/index.test.mjs') '(?m)^# pass [1-9]'
    }
    { $_ -in 'L1p-core-unittest','L1-plugin-unittest' } {
      $suite = if ($gate.id -eq 'L1p-core-unittest') { 'core' } else { 'plugin' }
      $argsList = $py + @("$PSScriptRoot/source-tests.py",$suite)
      if ($env:OS -eq 'Windows_NT' -and $suite -eq 'plugin') {
        Assert-Hash $PackageTgz $artifact[0].Value
        $argsList += @('--tgz',$PackageTgz)
      }
      Invoke-Checked $Python $argsList '(?s)Ran [1-9]\d* tests? .*OK'
    }
    'L2-mcp-contract' {
      Invoke-Checked $Python ($py + @('-S',"$PSScriptRoot/mcp-smoke.py",$PackageTgz)) 'MCP-SMOKE OK'
    }
    'L3-packaged-e2e' {
      Invoke-Checked $Python ($py + @('-S',"$PSScriptRoot/mcp-smoke.py",$PackageTgz,'--sync')) 'MCP-SYNC OK'
    }
    'L4-release-zip' {
      if ($ExpectedVersion -ne $lock.packageVersion) { throw 'ExpectedVersion conflicts with VERSION.json' }
      Assert-Hash $Zip $lock.releaseSha256
      Invoke-Checked $hostExe @('-NoProfile','-NonInteractive','-File',"$root/scripts/verify-package.ps1",'-ZipPath',$Zip,'-ExpectedVersion',$ExpectedVersion,'-ReleaseManifest',"$root/VERSION.json") 'RESULT PASS'
    }
    default { throw "Unsupported gate $($gate.id)" }
  }
}

$results = foreach ($g in $selected) {
  $watch = [Diagnostics.Stopwatch]::StartNew()
  $detail = ''
  if ($g.manual) {
    $status = 'MANUAL'
    $detail = $g.steps -join ' '
  } elseif ($g.optIn -and !$IncludeOptIn -and !$Only.Count) {
    $status = 'SKIP'
    $detail = 'opt-in'
  } else {
    try {
      if ($g.layer -in 'F0','L1') { $cwd = $AimemRepo } else { $cwd = $root }
      Push-Location -LiteralPath $cwd
      try { $log = Run-Gate $g } finally { Pop-Location }
      $status = 'PASS'
      if ($g.layer -eq 'L1') {
        $detail = (($log -split '\r?\n') | Where-Object { $_ -cmatch '^(Ran |OK|# (pass|fail|skipped) )' }) -join ' '
      }
    } catch { $status = 'FAIL'; $detail = $_.Exception.Message }
  }
  Write-Host "$status $($g.id) $detail"
  [pscustomobject]@{id=$g.id; layer=$g.layer; status=$status; ms=$watch.ElapsedMilliseconds; detail=$detail}
}
$summary = @{}
foreach ($state in 'PASS','FAIL','SKIP','MANUAL') {
  $summary[$state] = @($results | Where-Object status -eq $state).Count
}
Write-Host "RESULT pass=$($summary.PASS) fail=$($summary.FAIL) skip=$($summary.SKIP) manual=$($summary.MANUAL)"
if ($Receipt) {
  [pscustomobject]@{
    schema=2; at=(Get-Date).ToString('o'); version=$lock.packageVersion
    expectedZipSha256=$lock.releaseSha256; expectedAimemCommit=$lock.sources.ds_aimem
    expectedTgzSha256=$artifact[0].Value; gates=@($results); summary=$summary
  } | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $Receipt -Encoding UTF8
}
if ($summary.FAIL -or ($Strict -and ($summary.SKIP -or !$summary.PASS))) { exit 1 }
exit 0

# Offline regression checks for the runner itself. No Windows binaries are executed.
$ErrorActionPreference = 'Stop'
$exe = (Get-Process -Id $PID).Path
$tmp = Join-Path ([IO.Path]::GetTempPath()) ("dsh gate's " + [guid]::NewGuid())
$null = New-Item -ItemType Directory -Path $tmp
$receipt = Join-Path $tmp 'receipt.json'
$bad = Join-Path $tmp 'bad.zip'
Set-Content -LiteralPath $bad -Value 'bad'
function Check([int]$expected, [string]$status, [string[]]$options) {
  $out = & $exe -NoProfile -File "$PSScriptRoot/run-gates.ps1" -Receipt $receipt @options
  if ($LASTEXITCODE -ne $expected) { throw "Unexpected exit for $options : $out" }
  if ($status) {
    $body = Get-Content -Raw -LiteralPath $receipt | ConvertFrom-Json
    if ($body.gates.Count -ne 1 -or $body.gates[0].status -ne $status) { throw "Bad receipt: $out" }
  }
  Write-Host "PASS $options"
}
try {
  Check 2 '' @('-Only','typo')
  Check 2 '' @('-Only','L4','-Skip','L4')
  Check 1 'MANUAL' @('-Only','L5','-Strict')
  Check 1 'FAIL' @('-Only','L2','-PackageTgz',$bad)
  Check 1 'FAIL' @('-Only','L3','-PackageTgz',$bad)
  Check 1 'FAIL' @('-Only','L4','-Zip',$bad)
  Check 1 'FAIL' @('-Only','L4','-ExpectedVersion','0.0.0')
  Check 1 'FAIL' @('-Only','F0-clean-tree','-AimemRepo',$tmp)
} finally {
  Remove-Item -LiteralPath $tmp -Recurse -Force
}

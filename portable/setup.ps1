[CmdletBinding()]
param(
  [switch]$NoPause,
  [switch]$NoShortcut
)

$ErrorActionPreference = 'Stop'
$Root = $PSScriptRoot
if ([string]::IsNullOrEmpty($Root)) { $Root = Split-Path -Parent $MyInvocation.MyCommand.Path }
if (-not (Test-Path -LiteralPath (Join-Path $Root 'app\DeepSeek Harness.exe'))) {
  $cwd = (Get-Location).Path
  if (Test-Path -LiteralPath (Join-Path $cwd 'app\DeepSeek Harness.exe')) { $Root = $cwd }
}
$Exe = Join-Path $Root 'app\DeepSeek Harness.exe'
$HomeDir = if ([string]::IsNullOrWhiteSpace($env:DSH_HOME)) {
  Join-Path $env:USERPROFILE '.dsh'
} else {
  $env:DSH_HOME.Trim()
}
if (![IO.Path]::IsPathRooted($HomeDir)) { throw 'Use an absolute DSH_HOME.' }
$ProfileDir = Join-Path $HomeDir 'profiles\desktop'
$Log = Join-Path $Root 'setup.log'

function Stop-Setup([string]$Message) {
  Write-Host ''
  Write-Host "ERROR: $Message" -ForegroundColor Red
  Write-Host "See $Log for details."
  if (-not $NoPause) { Read-Host 'Press Enter to exit' | Out-Null }
  exit 1
}

if (-not (Test-Path -LiteralPath $Exe)) { Stop-Setup "Missing app\DeepSeek Harness.exe. Extract the whole ZIP before running setup." }

$running = @(Get-Process -Name 'DeepSeek Harness' -ErrorAction SilentlyContinue | Where-Object { $_.SessionId -eq [Diagnostics.Process]::GetCurrentProcess().SessionId })
if ($running.Count -gt 0) {
  Stop-Setup 'Quit DeepSeek Harness from the tray and run setup again.'
}

Write-Host '[setup] installing bundled plugins (offline)...'
Set-Content -LiteralPath $Log -Value ('DSH Portable setup ' + (Get-Date -Format o)) -Encoding UTF8
$manifest = Get-Content -LiteralPath (Join-Path $Root 'VERSION.json') -Raw | ConvertFrom-Json
$plugins = @($manifest.artifacts.PSObject.Properties)
if ($plugins.Count -ne 5) { Stop-Setup 'Incomplete plugin manifest.' }
foreach ($entry in $plugins) {
  $path = Join-Path $Root ('plugins\' + $entry.Name)
  if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $entry.Value) {
    Stop-Setup ('Plugin checksum mismatch: ' + $entry.Name)
  }
}
$plugins = $plugins.Name
New-Item -ItemType Directory -Force -Path $ProfileDir | Out-Null
if (-not (Test-Path -LiteralPath (Join-Path $ProfileDir 'package.json'))) {
  Get-ChildItem -LiteralPath (Join-Path $Root 'template\profile') -File | ForEach-Object {
    if (!(Test-Path -LiteralPath (Join-Path $ProfileDir $_.Name))) {
      Copy-Item -LiteralPath $_.FullName -Destination $ProfileDir
    }
  }
  Write-Host '[setup] initialized a clean desktop profile'
}

# A profile that was previously used for development can carry a pnpm lock that
# pins a bundled plugin to a local link: directory. pnpm then keeps that link and
# never installs the packaged tarball, so the app silently runs an old version.
# Two places remember that link: the profile lock and the virtual-store lock under
# node_modules\.pnpm; deleting only the first one lets pnpm resurrect the link from
# the second, so both are dropped together. Detect the drift up front and force a
# clean install for the affected plugins.
$lockPath = Join-Path $ProfileDir 'pnpm-lock.yaml'
$drift = New-Object System.Collections.ArrayList
$linked = $false
foreach ($entry in $manifest.plugins.PSObject.Properties) {
  $installed = Join-Path (Join-Path $ProfileDir 'node_modules') $entry.Name
  if (-not (Test-Path -LiteralPath $installed)) { continue }
  $item = Get-Item -LiteralPath $installed -Force
  # pnpm normally links packages into its own virtual store.
  $store = [IO.Path]::GetFullPath((Join-Path $ProfileDir 'node_modules/.pnpm')) + [IO.Path]::DirectorySeparatorChar
  $target = [string]($item.Target | Select-Object -First 1)
  if ($target -and ![IO.Path]::IsPathRooted($target)) {
    $target = [IO.Path]::GetFullPath((Join-Path (Split-Path -Parent $installed) $target))
  }
  if ($item.LinkType -and !$target.StartsWith($store, [StringComparison]::OrdinalIgnoreCase)) {
    $linked = $true
    [void]$drift.Add(($entry.Name + ' is a ' + $item.LinkType + ' -> ' + ($item.Target -join ',')))
    continue
  }
  $manifestFile = Join-Path $installed 'package.json'
  if (-not (Test-Path -LiteralPath $manifestFile)) {
    [void]$drift.Add(($entry.Name + ' has no readable package.json'))
    continue
  }
  $current = ([IO.File]::ReadAllText($manifestFile, [Text.Encoding]::UTF8) | ConvertFrom-Json).version
  if ($current -ne $entry.Value) {
    [void]$drift.Add(($entry.Name + ' ' + $current + ' -> ' + $entry.Value))
  }
}
if ($drift.Count -gt 0) {
  Write-Host '[setup] repairing a stale plugin install:'
  foreach ($line in $drift) { Write-Host ('[setup]   ' + $line) }
  foreach ($entry in $manifest.plugins.PSObject.Properties) {
    $installed = Join-Path (Join-Path $ProfileDir 'node_modules') $entry.Name
    if (Test-Path -LiteralPath $installed) {
      $node = Get-Item -LiteralPath $installed -Force
      if ($node.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        # Never recurse through a developer junction into the original source.
        [IO.Directory]::Delete($installed, $false)
      } else {
        Remove-Item -LiteralPath $installed -Recurse -Force
      }
    }
  }
  $modulesDir = Join-Path $ProfileDir 'node_modules'
  $pnpmLock = Join-Path (Join-Path $modulesDir '.pnpm') 'lock.yaml'
  $workspaceState = Join-Path $modulesDir '.pnpm-workspace-state-v1.json'
  $modulesState = Join-Path $modulesDir '.modules.yaml'
  if (-not $linked) {
    foreach ($candidate in @($lockPath, $pnpmLock)) {
      if ((Test-Path -LiteralPath $candidate) -and ((Get-Content -LiteralPath $candidate -Raw) -match 'version:\s*link:')) { $linked = $true }
    }
  }
  if ($linked) {
    foreach ($stale in @($lockPath, $pnpmLock, $modulesState, $workspaceState)) {
      if (Test-Path -LiteralPath $stale) { Remove-Item -LiteralPath $stale -Force }
    }
    Write-Host '[setup]   dropped both pnpm locks and the modules state so links cannot win over packaged tarballs'
  }
}

$env:DSH_HOME = $HomeDir
$env:DSH_PROFILE = 'desktop'

# Run from the package root and pass only ASCII relative paths. PowerShell 5.1 can
# transcode non-ASCII native arguments; the Unicode working directory is preserved
# by the OS and Node resolves the final absolute path itself.
Push-Location -LiteralPath $Root
try {
  foreach ($file in $plugins) {
    if (-not (Test-Path -LiteralPath (Join-Path $Root ('plugins\' + $file)))) { Stop-Setup "Missing plugin package: $file" }
    Write-Host ("[setup]   " + $file)
    & '.\app\resources\runtime\cli\bin\dsh.cmd' plugin --profile desktop add ('.\plugins\' + $file) --offline --ignore-scripts 2>&1 | Tee-Object -FilePath $Log -Append
    if ($LASTEXITCODE -ne 0) { Stop-Setup "Plugin installation failed: $file" }
  }
} finally {
  Pop-Location
}

$mismatch = New-Object System.Collections.ArrayList
foreach ($entry in $manifest.plugins.PSObject.Properties) {
  $manifestFile = Join-Path (Join-Path (Join-Path $ProfileDir 'node_modules') $entry.Name) 'package.json'
  if (-not (Test-Path -LiteralPath $manifestFile)) {
    [void]$mismatch.Add($entry.Name + ' missing')
    continue
  }
  $current = ([IO.File]::ReadAllText($manifestFile, [Text.Encoding]::UTF8) | ConvertFrom-Json).version
  if ($current -ne $entry.Value) { [void]$mismatch.Add($entry.Name + ' ' + $current + ' (expected ' + $entry.Value + ')') }
}
if ($mismatch.Count -gt 0) {
  Stop-Setup ('Installed plugin versions do not match the package: ' + ($mismatch -join '; '))
}

$meeting = Join-Path $HomeDir 'meeting-workspace-v2\desktop'
New-Item -ItemType Directory -Force -Path $meeting | Out-Null
$asr = Join-Path $meeting 'local-asr'
if (-not (Test-Path -LiteralPath $asr)) {
  $stage = Join-Path $meeting ('asr-' + [guid]::NewGuid().ToString('N'))
  Copy-Item -LiteralPath (Join-Path $Root 'template\local-asr') -Destination $stage -Recurse
  [IO.Directory]::Move($stage, $asr)
}

Write-Host '[setup] copying skills...'
$skillsTarget = Join-Path $HomeDir 'skills'
New-Item -ItemType Directory -Force -Path $skillsTarget | Out-Null
Get-ChildItem -LiteralPath (Join-Path $Root 'skills') -Directory | ForEach-Object {
  $target = Join-Path $skillsTarget $_.Name
  if (-not (Test-Path -LiteralPath $target)) {
    Copy-Item -LiteralPath $_.FullName -Destination $target -Recurse -Force
  }
}

Write-Host '[setup] configuring the bundled Playwright runtime...'
$nodeExe = Join-Path $Root 'runtime\playwright\node\node.exe'
$cliJs = Join-Path $Root 'runtime\playwright\vendor\node_modules\@playwright\mcp\cli.js'
if ((Test-Path -LiteralPath $nodeExe) -and (Test-Path -LiteralPath $cliJs)) {
  $json = @{ node = $nodeExe; cli = $cliJs } | ConvertTo-Json
  $descriptor = Join-Path $HomeDir 'playwrightme.json'
  if (!(Test-Path -LiteralPath $descriptor)) {
    [IO.File]::WriteAllText($descriptor, $json, (New-Object System.Text.UTF8Encoding($false)))
  }
} else {
  Stop-Setup 'Missing Playwright runtime.'
}

if (-not $NoShortcut) {
  try {
    $startMenu = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'
    $lnkPath = Join-Path $startMenu 'DSH Portable.lnk'
    $shell = New-Object -ComObject WScript.Shell
    $lnk = $shell.CreateShortcut($lnkPath)
    $lnk.TargetPath = Join-Path $Root 'start-dsh.cmd'
    $lnk.WorkingDirectory = $Root
    $lnk.IconLocation = $Exe + ',0'
    $lnk.Description = 'DeepSeek Harness Portable'
    $lnk.Save()
    Write-Host '[setup] Start Menu shortcut: DSH Portable'
  } catch {
    Write-Host ('[setup] WARNING: could not create the Start Menu shortcut: ' + $_.Exception.Message)
  }
}

Write-Host ''
Write-Host 'Installation complete.' -ForegroundColor Green
Write-Host 'Start with: start-dsh.cmd  (or the "DSH Portable" Start Menu shortcut)'
Write-Host 'Using your usual DeepSeek Harness desktop profile.'
if (-not $NoPause) { Read-Host 'Press Enter to exit' | Out-Null }

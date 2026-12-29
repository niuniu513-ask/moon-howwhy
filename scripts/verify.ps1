param(
  [string]$MoonHome = $env:MOON_HOME,
  [string]$VcVars = $env:MOON_VCVARS
)
$ErrorActionPreference = 'Stop'
if ($MoonHome) {
  $env:MOON_HOME = $MoonHome
  $env:PATH = "$MoonHome/bin;$env:PATH"
}
function Import-VcVars([string]$Path) {
  Write-Host "Loading MSVC x64 environment: $Path"
  $envLines = & cmd.exe /d /s /c "call `"$Path`" >nul && set"
  if ($LASTEXITCODE -ne 0) { throw "vcvars failed: $LASTEXITCODE ($Path)" }
  foreach ($line in $envLines) {
    $separator = $line.IndexOf('=')
    if ($separator -gt 0) {
      [Environment]::SetEnvironmentVariable($line.Substring(0, $separator), $line.Substring($separator + 1), 'Process')
    }
  }
}
# Native uses MSVC on Windows. Load vcvars64 when the caller has not already
# prepared a Developer Command Prompt; -VcVars / MOON_VCVARS takes precedence.
if ($env:OS -eq 'Windows_NT' -and -not ((Get-Command 'cl.exe' -ErrorAction SilentlyContinue) -and $env:INCLUDE -and $env:LIB)) {
  $candidates = @()
  if ($VcVars) { $candidates += $VcVars }
  $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
  if (Test-Path -LiteralPath $vswhere) {
    $discovered = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -find 'VC\Auxiliary\Build\vcvars64.bat'
    if ($LASTEXITCODE -eq 0 -and $discovered) { $candidates += @($discovered | Select-Object -First 1) }
  }
  $selected = $candidates | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -First 1
  if ($selected) { Import-VcVars $selected }
}
if ($env:OS -eq 'Windows_NT' -and -not ((Get-Command 'cl.exe' -ErrorAction SilentlyContinue) -and $env:INCLUDE -and $env:LIB)) {
  throw 'Native checks need MSVC x64 Build Tools. Install the C++ workload or pass -VcVars / set MOON_VCVARS to vcvars64.bat.'
}
function Invoke-Checked([string]$Command, [string[]]$Arguments) {
  & $Command @Arguments
  if ($LASTEXITCODE -ne 0) { throw "$Command failed: $LASTEXITCODE" }
}
Push-Location (Split-Path $PSScriptRoot -Parent)
try {
  Invoke-Checked 'moon' @('version','--all')
  Invoke-Checked 'moon' @('fmt','--check')
  Invoke-Checked 'moon' @('info')
  Invoke-Checked 'moon' @('check','--deny-warn','--target','all','-j','1')
  foreach ($target in @('native','js','wasm-gc','wasm')) {
    Invoke-Checked 'moon' @('build','--deny-warn','--target',$target,'-j','1')
    Invoke-Checked 'moon' @('test','--deny-warn','--target',$target,'-j','1')
    Invoke-Checked 'moon' @('run','cmd/demo','--target',$target)
  }
  Invoke-Checked 'python' @('scripts/oracle.py')
  Invoke-Checked 'moon' @('fmt')
  Invoke-Checked 'moon' @('test','--deny-warn','--target','js','-j','1')
  Invoke-Checked 'node' @('scripts/cli.mjs','examples.json')
  Invoke-Checked 'node' @('scripts/cli.mjs','extended-examples.json')
  Invoke-Checked 'node' @('scripts/check-cli.mjs')
} finally { Pop-Location }

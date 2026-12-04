param([string]$MoonHome = $env:MOON_HOME)
$ErrorActionPreference = 'Stop'
if ($MoonHome) {
  $env:MOON_HOME = $MoonHome
  $env:PATH = "$MoonHome/bin;$env:PATH"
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
  foreach ($target in @('js','wasm-gc','wasm')) {
    Invoke-Checked 'moon' @('build','--deny-warn','--target',$target,'-j','1')
    Invoke-Checked 'moon' @('test','--deny-warn','--target',$target,'-j','1')
    Invoke-Checked 'moon' @('run','cmd/demo','--target',$target)
  }
  Invoke-Checked 'python' @('scripts/oracle.py')
  Invoke-Checked 'moon' @('fmt')
  Invoke-Checked 'moon' @('test','--deny-warn','--target','js','-j','1')
  Invoke-Checked 'node' @('scripts/cli.mjs','examples.json')
} finally { Pop-Location }

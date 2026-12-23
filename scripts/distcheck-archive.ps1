# Extract a release archive and smoke-test the bundled binary.
param([Parameter(Mandatory)][string]$Archive)

if (-not (Test-Path $Archive)) {
  Write-Error "distcheck-archive.ps1: archive not found: $Archive"
  exit 1
}

$workdir = Join-Path $env:RUNNER_TEMP "speedsx-distcheck-$(Get-Random)"
New-Item -ItemType Directory -Force -Path $workdir | Out-Null
try {
  Expand-Archive -Path $Archive -DestinationPath $workdir -Force
  $bin = Join-Path $workdir "speedsx.exe"
  if (-not (Test-Path $bin)) {
    Write-Error "distcheck-archive.ps1: speedsx.exe not in archive"
    exit 1
  }
  $env:PATH = "$env:SystemRoot\system32;$env:SystemRoot"
  & $bin --version
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
} finally {
  Remove-Item -Recurse -Force $workdir -ErrorAction SilentlyContinue
}
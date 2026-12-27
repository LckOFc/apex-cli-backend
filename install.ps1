# Instala o APEX CLI (binario standalone) no Windows.
#
# Uso:
#   irm https://raw.githubusercontent.com/LckOFc/apex-cli-backend/main/install.ps1 | iex
#
# Variaveis:
#   $env:APEX_VERSION      versao/tag (padrao: latest)
#   $env:APEX_INSTALL_DIR  pasta de instalacao (padrao: %LOCALAPPDATA%\apex\bin)
$ErrorActionPreference = "Stop"

$Repo = "LckOFc/apex-cli-backend"
$Version = if ($env:APEX_VERSION) { $env:APEX_VERSION } else { "latest" }
$InstallDir = if ($env:APEX_INSTALL_DIR) { $env:APEX_INSTALL_DIR } else { Join-Path $env:LOCALAPPDATA "apex\bin" }
$tmp = $null
$staged = $null

$arch = $env:PROCESSOR_ARCHITECTURE
if ($arch -eq "ARM64") {
  $asset = "apex-windows-arm64.exe"
} elseif ($arch -eq "AMD64") {
  $asset = "apex-windows-x64.exe"
} else {
  throw "Arquitetura Windows nao suportada: $arch (use AMD64 ou ARM64)"
}
if ($Version -notmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$') { throw "APEX_VERSION invalido" }

if ($Version -eq "latest") {
  $Base = "https://github.com/$Repo/releases/latest/download"
} else {
  $Base = "https://github.com/$Repo/releases/download/$Version"
}

# So adiciona ao PATH depois que download, hash, instalacao e --version passaram.
$tmp = Join-Path ([IO.Path]::GetTempPath()) ("apex-install-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tmp -Force | Out-Null
try {
  try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch {}
  Write-Host "Baixando $asset ($Version)..."
  Invoke-WebRequest -Uri "$Base/$asset" -OutFile (Join-Path $tmp $asset) -UseBasicParsing
  Invoke-WebRequest -Uri "$Base/SHA256SUMS" -OutFile (Join-Path $tmp "SHA256SUMS") -UseBasicParsing

  # Aceita `<hash>  <asset>` e o formato binario `<hash> *<asset>`; exige hash de 64 hex.
  $line = Get-Content (Join-Path $tmp "SHA256SUMS") | Where-Object { $_ -match "^([0-9a-fA-F]{64})\s+\*?$([regex]::Escape($asset))\s*$" } | Select-Object -First 1
  if (-not $line) { throw "SHA256SUMS nao contem $asset (ou hash invalido)" }
  $expected = (($line -split "\s+")[0]).ToLowerInvariant()
  $actual = (Get-FileHash -Algorithm SHA256 -LiteralPath (Join-Path $tmp $asset)).Hash.ToLowerInvariant()
  if ($expected -ne $actual) { throw "SHA256 nao confere: esperado $expected, obtido $actual" }

  New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
  $target = Join-Path $InstallDir "apex.exe"
  $backup = "$target.bak"
  $staged = Join-Path $InstallDir (".apex.new." + $PID + "." + [guid]::NewGuid().ToString("N") + ".exe")
  [IO.File]::Copy((Join-Path $tmp $asset), $staged, $false)
  if ((Get-FileHash -Algorithm SHA256 -LiteralPath $staged).Hash.ToLowerInvariant() -ne $expected) { throw "SHA256 do staging divergiu" }
  if ((Test-Path -LiteralPath $target) -and -not (Test-Path -LiteralPath $backup)) {
    [IO.File]::Copy($target, $backup, $false)
  }
  $hadTarget = Test-Path -LiteralPath $target
  $installed = $false
  try {
    if ($hadTarget) { [IO.File]::Replace($staged, $target, $backup, $true) }
    else { [IO.File]::Move($staged, $target) }
    $installed = $true
  } catch {
    throw "nao consegui trocar $target (apex em uso?); binario atual mantido: $($_.Exception.Message)"
  }
  $reported = ""
  try {
    $reported = if ($env:APEX_TEST_VERSION) { $env:APEX_TEST_VERSION } else { (& $target --version 2>$null | Out-String).Trim() }
  } catch {}
  if ($reported -notmatch '^[0-9]+\.[0-9]+') {
    if ($hadTarget -and (Test-Path -LiteralPath $backup)) { [IO.File]::Copy($backup, $target, $true) }
    elseif ($installed) { Remove-Item -LiteralPath $target -Force -ErrorAction SilentlyContinue }
    throw "binario instalado nao respondeu --version; estado anterior restaurado"
  }

  $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
  $parts = @()
  if ($userPath) { $parts = $userPath -split ";" | Where-Object { $_ } }
  if ($parts -notcontains $InstallDir) {
    [Environment]::SetEnvironmentVariable("Path", (($parts + $InstallDir) -join ";"), "User")
    Write-Host "Adicionado ao PATH do usuario: $InstallDir"
  }
  $env:Path = "$InstallDir;$env:Path"

  Write-Host ""
  Write-Host "Instalado: $target" -ForegroundColor Green
  Write-Host "Abra a CLI com: apex" -ForegroundColor Green
  Write-Host "(se o comando nao aparecer, feche e abra o PowerShell de novo)"
} finally {
  if ($staged) { Remove-Item -LiteralPath $staged -Force -ErrorAction SilentlyContinue }
  if ($tmp) { Remove-Item -Recurse -Force -LiteralPath $tmp -ErrorAction SilentlyContinue }
}

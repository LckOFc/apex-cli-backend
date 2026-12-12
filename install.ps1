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

$arch = $env:PROCESSOR_ARCHITECTURE
if ($arch -eq "ARM64") {
  $asset = "apex-windows-arm64.exe"
} else {
  $asset = "apex-windows-x64.exe"
}

if ($Version -eq "latest") {
  $Base = "https://github.com/$Repo/releases/latest/download"
} else {
  $Base = "https://github.com/$Repo/releases/download/$Version"
}

$tmp = Join-Path $env:TEMP ("apex-install-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tmp -Force | Out-Null
try {
  Write-Host "Baixando $asset ($Version)..."
  Invoke-WebRequest -Uri "$Base/$asset" -OutFile (Join-Path $tmp $asset) -UseBasicParsing
  Invoke-WebRequest -Uri "$Base/SHA256SUMS" -OutFile (Join-Path $tmp "SHA256SUMS") -UseBasicParsing

  $line = Get-Content (Join-Path $tmp "SHA256SUMS") | Where-Object { $_ -match "\s$([regex]::Escape($asset))$" } | Select-Object -First 1
  if (-not $line) { throw "SHA256SUMS nao contem $asset" }
  $expected = (($line -split "\s+")[0]).ToLower()
  $actual = (Get-FileHash -Algorithm SHA256 -Path (Join-Path $tmp $asset)).Hash.ToLower()
  if ($expected -ne $actual) { throw "SHA256 nao confere: esperado $expected, obtido $actual" }

  New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
  $target = Join-Path $InstallDir "apex.exe"
  Copy-Item -Path (Join-Path $tmp $asset) -Destination $target -Force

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
  Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
}

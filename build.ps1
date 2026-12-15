<#
  Build helper for this machine.

  Two environment quirks are handled here:
   * IDF_PATH is set globally to an ESP-IDF checkout that no longer exists.
     ESPHome then skips its own toolchain install and fails with
     "cmake executable not found in ESP-IDF environment". Cleared below.
   * Direct GitHub release downloads are extremely slow/blocked on this
     network, so the ESP-IDF framework comes through a mirror and the
     toolchain through Espressif's asset CDN.

  Usage:
    .\build.ps1              # compile
    .\build.ps1 config       # validate only
    .\build.ps1 run          # compile + flash over USB (first time)
    .\build.ps1 upload       # compile + OTA
    .\build.ps1 logs         # serial / network logs
    .\build.ps1 clean
#>
param(
    [ValidateSet("config", "compile", "run", "upload", "logs", "clean")]
    [string]$Task = "compile"
)

$env:IDF_PATH = $null
$env:ESPHOME_ESP_IDF_PREFIX = "D:\esphome\idf-tools"
$env:ESPHOME_IDF_FRAMEWORK_MIRRORS = "https://gh-proxy.com/https://github.com/esphome-libs/esp-idf/releases/download/v{VERSION}/esp-idf-v{VERSION}.tar.xz"
$env:IDF_GITHUB_ASSETS = "dl.espressif.com/github_assets"

$esphome = "D:\esphome\.venv\Scripts\esphome.exe"
Push-Location $PSScriptRoot
try {
    & $esphome $Task respk44-media-player.yaml
    $code = $LASTEXITCODE
} finally {
    Pop-Location
}
exit $code

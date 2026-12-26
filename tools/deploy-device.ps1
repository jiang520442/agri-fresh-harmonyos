$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$hdc = 'D:\DevEcoStudio611\sdk\default\openharmony\toolchains\hdc.exe'
$hap = Join-Path $root 'harmonyos-app\entry\build\default\outputs\default\entry-default-unsigned.hap'
$bundle = 'com.example.agrifresh'

if (-not (Test-Path $hdc)) { throw "hdc not found: $hdc" }
if (-not (Test-Path $hap)) { throw "HAP not found: $hap. Build first with hvigorw assembleHap." }

$raw = & $hdc list targets
$targets = @($raw | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -notmatch 'Empty|Fail|\[' })
if ($targets.Count -eq 0) {
    Write-Output 'NO_DEVICE: Connect a HarmonyOS device via USB and enable Developer Options > USB debugging.'
    exit 2
}
$target = $targets[0]
Write-Output "Target device: $target"

& $hdc -t $target install -r -g $hap
if ($LASTEXITCODE -ne 0) {
    throw "Install failed (code $LASTEXITCODE). Configure automatic signing in DevEco Studio (File > Project Structure > Signing Configs) and rebuild."
}

& $hdc -t $target shell aa start -a EntryAbility -b $bundle
if ($LASTEXITCODE -ne 0) { throw "Launch failed (code $LASTEXITCODE)." }
Write-Output "SUCCESS: $bundle installed and launched."

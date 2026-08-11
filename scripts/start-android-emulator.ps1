# Arranca Medium Phone (ATD liviano) y espera boot completo.
param(
  [string]$Avd = "Medium_Phone",
  [int]$TimeoutMinutes = 5
)

$ErrorActionPreference = "Continue"
$sdk = Join-Path $env:LOCALAPPDATA "Android\Sdk"
$adb = Join-Path $sdk "platform-tools\adb.exe"
$emu = Join-Path $sdk "emulator\emulator.exe"

$env:ANDROID_HOME = $sdk
$env:ANDROID_SDK_ROOT = $sdk

function Get-BootCompleted {
  try {
    $v = & $adb shell getprop sys.boot_completed 2>$null
    if ($null -eq $v) { return "" }
    return ("$v").Trim()
  } catch {
    return ""
  }
}

function Test-EmuReady {
  $devs = & $adb devices 2>$null | Out-String
  return (($devs -match 'emulator-\d+\s+device') -and ((Get-BootCompleted) -eq '1'))
}

if (Test-EmuReady) {
  Write-Host "Emulador ya listo."
  & $adb devices -l
  exit 0
}

$avdDir = Join-Path $env:USERPROFILE ".android\avd\$Avd.avd"
if (Test-Path $avdDir) {
  Remove-Item (Join-Path $avdDir "multiinstance.lock") -Force -ErrorAction SilentlyContinue
  Remove-Item (Join-Path $avdDir "hardware-qemu.ini.lock") -Recurse -Force -ErrorAction SilentlyContinue
}

$zombies = Get-Process -Name "qemu-system-x86_64", "qemu-system-x86_64-headless", "emulator" -ErrorAction SilentlyContinue
if ($zombies) {
  Write-Host "Cerrando emuladores colgados..."
  $zombies | Stop-Process -Force -ErrorAction SilentlyContinue
  Start-Sleep 2
  & $adb kill-server 2>$null
  Start-Sleep 1
  & $adb start-server 2>$null | Out-Null
}

Write-Host "Iniciando Medium Phone..."
Start-Process -FilePath $emu -ArgumentList @(
  "-avd", $Avd,
  "-gpu", "swiftshader_indirect",
  "-no-snapshot",
  "-memory", "1024",
  "-cores", "2",
  "-no-audio",
  "-no-boot-anim"
)

$deadline = (Get-Date).AddMinutes($TimeoutMinutes)
do {
  Start-Sleep 4
  $devs = (& $adb devices 2>$null | Out-String)
  $boot = Get-BootCompleted
  Write-Host "boot='$boot' ..."
  if (($devs -match 'emulator-\d+\s+device') -and ($boot -eq '1')) {
    Write-Host "Emulador listo (boot completo)."
    & $adb devices -l
    exit 0
  }
} while ((Get-Date) -lt $deadline)

Write-Error "Timeout: el emulador no termino de arrancar."
exit 1

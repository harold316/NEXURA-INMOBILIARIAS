# =============================================================================
# NEXURA — Liberar CPU (i3-2120 / 16GB)
# Cierra procesos pesados de desarrollo sin tocar archivos personales.
#
# Uso:
#   powershell -ExecutionPolicy Bypass -File .\scripts\liberar_cpu.ps1
#   powershell -ExecutionPolicy Bypass -File .\scripts\liberar_cpu.ps1 -KeepCursor
#   powershell -ExecutionPolicy Bypass -File .\scripts\liberar_cpu.ps1 -KeepEmulator
#   powershell -ExecutionPolicy Bypass -File .\scripts\liberar_cpu.ps1 -WhatIf
# =============================================================================

param(
  [switch]$KeepCursor,
  [switch]$KeepCode,
  [switch]$KeepEmulator,
  [switch]$KeepChatGPT,
  [switch]$WhatIf
)

$ErrorActionPreference = 'Continue'

function Write-Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host "    OK: $msg" -ForegroundColor Green }
function Write-Skip($msg) { Write-Host "    --  $msg" -ForegroundColor DarkGray }

function Stop-ByName([string[]]$Names, [string]$Label) {
  $procs = Get-Process -Name $Names -ErrorAction SilentlyContinue
  if (-not $procs) {
    Write-Skip "$Label (no hay procesos)"
    return
  }
  foreach ($p in $procs) {
    $mb = [math]::Round($p.WorkingSet64 / 1MB, 0)
    if ($WhatIf) {
      Write-Host "    WhatIf: $($p.ProcessName) PID $($p.Id) (${mb} MB)" -ForegroundColor Yellow
    } else {
      try {
        Stop-Process -Id $p.Id -Force -ErrorAction Stop
        Write-Ok "$($p.ProcessName) PID $($p.Id) (${mb} MB)"
      } catch {
        Write-Host "    AVISO: no se pudo cerrar $($p.ProcessName) PID $($p.Id): $_" -ForegroundColor Yellow
      }
    }
  }
}

Write-Host @"

========================================================
  Liberar CPU — Dell / i3-2120
========================================================
KeepCursor=$KeepCursor  KeepCode=$KeepCode
KeepEmulator=$KeepEmulator  KeepChatGPT=$KeepChatGPT
WhatIf=$WhatIf

"@ -ForegroundColor White

# 1) ChatGPT escritorio
Write-Step 'ChatGPT Classic / app escritorio'
if ($KeepChatGPT) {
  Write-Skip 'conservado (-KeepChatGPT)'
} else {
  Stop-ByName @('ChatGPT Classic', 'ChatGPT', 'ChatGPTDesktop') 'ChatGPT'
}

# 2) VS Code (deja Cursor por defecto si pasas -KeepCursor)
Write-Step 'Visual Studio Code'
if ($KeepCode) {
  Write-Skip 'conservado (-KeepCode)'
} else {
  Stop-ByName @('Code') 'VS Code'
}

# 3) Cursor: solo se cierra si NO pasas -KeepCursor
Write-Step 'Cursor'
if ($KeepCursor) {
  Write-Skip 'conservado (-KeepCursor)'
} else {
  Stop-ByName @('Cursor') 'Cursor'
}

# 4) Emulador Android — NO usar "adb emu kill" (se cuelga si esta offline)
Write-Step 'Emulador Android (qemu/emulator)'
if ($KeepEmulator) {
  Write-Skip 'conservado (-KeepEmulator)'
} else {
  $avdRoot = Join-Path $env:USERPROFILE '.android\avd'
  if (Test-Path $avdRoot) {
    Get-ChildItem $avdRoot -Directory -Filter '*.avd' -ErrorAction SilentlyContinue | ForEach-Object {
      Remove-Item (Join-Path $_.FullName 'multiinstance.lock') -Force -ErrorAction SilentlyContinue
      Remove-Item (Join-Path $_.FullName 'hardware-qemu.ini.lock') -Recurse -Force -ErrorAction SilentlyContinue
    }
  }
  Stop-ByName @('qemu-system-x86_64', 'emulator') 'Emulador'
}

# 5) ADB colgado
Write-Step 'ADB'
Stop-ByName @('adb') 'adb'
if (-not $WhatIf) {
  $adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
  if (Test-Path $adb) {
    Start-Sleep -Seconds 1
    & $adb start-server 2>$null | Out-Null
    Write-Ok 'adb start-server'
  }
}

# 6) Daemons Java / Gradle / JDT
Write-Step 'Daemons Java / Gradle / Language servers pesados'
$java = Get-Process -Name 'java' -ErrorAction SilentlyContinue
if (-not $java) {
  Write-Skip 'Java (ninguno)'
} else {
  foreach ($p in $java) {
    $cmd = (Get-CimInstance Win32_Process -Filter "ProcessId=$($p.Id)" -ErrorAction SilentlyContinue).CommandLine
    $mb = [math]::Round($p.WorkingSet64 / 1MB, 0)
    $isHeavy = $cmd -match 'GradleDaemon|GradleWrapperMain|gradle-server|org\.gradle|jdt\.ls|eclipse\.jdt|LanguageServer|kotlin-daemon'
    if ($isHeavy) {
      if ($WhatIf) {
        Write-Host "    WhatIf: java PID $($p.Id) (${mb} MB)" -ForegroundColor Yellow
      } else {
        try {
          Stop-Process -Id $p.Id -Force -ErrorAction Stop
          Write-Ok "java PID $($p.Id) (${mb} MB)"
        } catch {
          Write-Host "    AVISO: java PID $($p.Id): $_" -ForegroundColor Yellow
        }
      }
    } else {
      Write-Skip "java PID $($p.Id) (${mb} MB) — no Gradle/JDT (se deja)"
    }
  }
}

# 7) Plan de energia Alto rendimiento
Write-Step 'Plan de energia Alto rendimiento'
if ($WhatIf) {
  Write-Host '    WhatIf: powercfg /setactive SCHEME_MIN' -ForegroundColor Yellow
} else {
  try {
    powercfg /setactive SCHEME_MIN | Out-Null
    Write-Ok (powercfg /getactivescheme)
  } catch {
    Write-Host "    AVISO: no se pudo cambiar plan: $_" -ForegroundColor Yellow
  }
}

# Resumen
Write-Step 'Estado actual'
$os = Get-CimInstance Win32_OperatingSystem
$cpu = Get-CimInstance Win32_Processor
Write-Host ("    CPU load: {0}%  |  RAM libre: {1} GB / {2} GB" -f `
  $cpu.LoadPercentage, `
  [math]::Round($os.FreePhysicalMemory/1MB,1), `
  [math]::Round($os.TotalVisibleMemorySize/1MB,1))

Get-Process -Name 'Cursor','Code','ChatGPT Classic','ChatGPT','qemu-system-x86_64','emulator','java','dart' -ErrorAction SilentlyContinue |
  Sort-Object WorkingSet64 -Descending |
  Select-Object -First 12 Id, ProcessName, @{n='MB';e={[math]::Round($_.WorkingSet64/1MB,0)}} |
  Format-Table -AutoSize

Write-Host @"

Listo.
Siguiente:
  1) Arranca Medium_Phone_Compat
  2) Lanza NEXURA (CPU bajo · emulador ya corriendo)

"@ -ForegroundColor Green

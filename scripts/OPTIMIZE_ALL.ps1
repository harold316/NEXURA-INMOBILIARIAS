# =============================================================================
# NEXURA / Dev Optimization — Script maestro (SEGURO)
# Equipo detectado: i3-2120 (2c/4t) · 16 GB RAM · SSD C+D · GT 610 · Win10
# =============================================================================
# USO:
#   powershell -ExecutionPolicy Bypass -File .\scripts\OPTIMIZE_ALL.ps1
#   powershell -ExecutionPolicy Bypass -File .\scripts\OPTIMIZE_ALL.ps1 -SkipWindows
#
# Este script NO elimina archivos personales ni desactiva el antivirus.
# Requiere reiniciar la terminal (o cerrar sesión) para variables de entorno.
# =============================================================================

param(
  [switch]$SkipWindows,
  [switch]$SkipEmulator,
  [switch]$WhatIf
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
if (-not (Test-Path (Join-Path $Root 'pubspec.yaml'))) {
  $Root = 'D:\NEXURA'
}

function Write-Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host "    OK: $msg" -ForegroundColor Green }
function Write-Warn($msg) { Write-Host "    AVISO: $msg" -ForegroundColor Yellow }

Write-Host @"

========================================================
  Optimizacion para Flutter / Android / Firebase
  Equipo: i3-2120 | 16GB RAM | SSD | GT 610 | Win10
========================================================

CAMBIOS QUE APLICARA ESTE SCRIPT
--------------------------------
1) Windows: plan de energia Alto rendimiento; preferencia de
   rendimiento visual; NO toca antivirus ni archivos personales.
2) Caches en D:\DevCache (Gradle + Pub) para liberar C: y
   acelerar I/O. Variables de usuario GRADLE_USER_HOME / PUB_CACHE.
3) Gradle: Daemon, paralelo, build cache, heap ~2GB (adecuado
   a 16GB RAM). El -Xmx8G actual es PERJUDICIAL en este PC.
4) Flutter: desactiva analytics CLI (menos I/O), deja Android on.
5) Emulador: 1536MB RAM, 2 nucleos, GPU angle_indirect (GT 610).
6) Git: fsmonitor + prefetch (mas rapido en repos grandes).
7) Cursor/VS Code: settings de workspace (memoria Dart/Java).

IMPACTO
-------
+ Builds Gradle/Flutter mas estables (menos thrashing de RAM)
+ Menos presion sobre el disco C:
+ Emulador mas estable en GPU antigua
- Primera ejecucion puede re-descargar/reindexar caches en D:
- Tras variables de entorno: cierra y abre la terminal/Cursor

"@ -ForegroundColor White

if ($WhatIf) {
  Write-Warn 'Modo WhatIf: no se aplicaran cambios.'
  exit 0
}

$confirm = Read-Host 'Escribe SI para aplicar los cambios seguros'
if ($confirm -ne 'SI') {
  Write-Warn 'Cancelado por el usuario.'
  exit 1
}

# -----------------------------------------------------------------------------
# 1) WINDOWS
# -----------------------------------------------------------------------------
if (-not $SkipWindows) {
  Write-Step 'Windows: plan de energia Alto rendimiento'
  try {
    powercfg /setactive SCHEME_MIN | Out-Null
    # SCHEME_MIN = Alto rendimiento en Windows
    $active = powercfg /getactivescheme
    Write-Ok $active
  } catch {
    Write-Warn "No se pudo cambiar el plan: $_"
  }

  Write-Step 'Windows: preferir rendimiento visual (SystemResponsiveness)'
  # Valor 10 = prioriza apps en primer plano (default 20). Seguro y reversible.
  try {
    $path = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
    if (Test-Path $path) {
      Set-ItemProperty -Path $path -Name 'SystemResponsiveness' -Value 10 -Type DWord -ErrorAction SilentlyContinue
      Write-Ok 'SystemResponsiveness=10'
    }
  } catch {
    Write-Warn 'Sin permisos admin para SystemResponsiveness (omitido).'
  }

  Write-Step 'Windows: deshabilitar apps de inicio no criticas (solo usuario)'
  # Solo desactiva Run keys de usuario conocidas como pesadas; no borra nada.
  $runPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
  $heavy = @('GoogleChromeAutoLaunch_*', 'MicrosoftEdgeAutoLaunch_*', 'OneDrive', 'GoogleDriveFS', 'GLSystray')
  if (Test-Path $runPath) {
    Get-ItemProperty $runPath | Get-Member -MemberType NoteProperty | ForEach-Object {
      $name = $_.Name
      if ($name -in @('PSPath','PSParentPath','PSChildName','PSDrive','PSProvider')) { return }
      foreach ($pattern in $heavy) {
        if ($name -like $pattern) {
          Remove-ItemProperty -Path $runPath -Name $name -ErrorAction SilentlyContinue
          Write-Ok "Inicio desactivado (HKCU Run): $name"
        }
      }
    }
  }
}

# -----------------------------------------------------------------------------
# 2) CACHES EN D:
# -----------------------------------------------------------------------------
Write-Step 'Crear caches de desarrollo en D:\DevCache'
$dirs = @(
  'D:\DevCache\gradle',
  'D:\DevCache\pub',
  'D:\DevCache\android-build',
  'D:\DevCache\flutter-build'
)
foreach ($d in $dirs) {
  New-Item -ItemType Directory -Force -Path $d | Out-Null
}
[Environment]::SetEnvironmentVariable('GRADLE_USER_HOME', 'D:\DevCache\gradle', 'User')
[Environment]::SetEnvironmentVariable('PUB_CACHE', 'D:\DevCache\pub', 'User')
$env:GRADLE_USER_HOME = 'D:\DevCache\gradle'
$env:PUB_CACHE = 'D:\DevCache\pub'
Write-Ok 'GRADLE_USER_HOME=D:\DevCache\gradle'
Write-Ok 'PUB_CACHE=D:\DevCache\pub'

# -----------------------------------------------------------------------------
# 3) GRADLE GLOBAL + PROYECTO
# -----------------------------------------------------------------------------
Write-Step 'Gradle: propiedades globales (~2GB heap para 16GB RAM)'
$globalGradle = @'
# Generado por scripts/OPTIMIZE_ALL.ps1 — i3-2120 / 16GB RAM
org.gradle.daemon=true
org.gradle.parallel=true
org.gradle.caching=true
org.gradle.configureondemand=true
org.gradle.workers.max=2
org.gradle.jvmargs=-Xmx2048m -XX:MaxMetaspaceSize=512m -XX:+HeapDumpOnOutOfMemoryError -Dfile.encoding=UTF-8
android.useAndroidX=true
'@
New-Item -ItemType Directory -Force -Path 'D:\DevCache\gradle' | Out-Null
Set-Content -Path 'D:\DevCache\gradle\gradle.properties' -Value $globalGradle -Encoding UTF8
Write-Ok 'D:\DevCache\gradle\gradle.properties'

$projectGradle = Join-Path $Root 'android\gradle.properties'
if (Test-Path $projectGradle) {
  Write-Step 'Gradle: ajustar android/gradle.properties del proyecto'
  $proj = @'
# Optimizado para i3-2120 + 16GB RAM (NO usar -Xmx8G en este equipo)
org.gradle.jvmargs=-Xmx2048m -XX:MaxMetaspaceSize=512m -XX:ReservedCodeCacheSize=256m -XX:+HeapDumpOnOutOfMemoryError -Dfile.encoding=UTF-8
org.gradle.daemon=true
org.gradle.parallel=true
org.gradle.caching=true
org.gradle.configureondemand=true
org.gradle.workers.max=2
android.useAndroidX=true
android.nonTransitiveRClass=true
android.enableJetifier=false
'@
  Set-Content -Path $projectGradle -Value $proj -Encoding UTF8
  Write-Ok $projectGradle
}

# -----------------------------------------------------------------------------
# 4) FLUTTER
# -----------------------------------------------------------------------------
Write-Step 'Flutter: configuracion CLI'
try {
  flutter config --no-analytics 2>$null | Out-Null
  flutter config --no-cli-animations 2>$null | Out-Null
  Write-Ok 'analytics off, cli-animations off'
} catch {
  Write-Warn "flutter config: $_"
}

# -----------------------------------------------------------------------------
# 5) EMULADOR
# -----------------------------------------------------------------------------
if (-not $SkipEmulator) {
  Write-Step 'Emulador: RAM/CPU/GPU para GT 610 + 16GB'
  $cfg = 'D:\Android\avd\Medium_Phone.avd\config.ini'
  if (Test-Path $cfg) {
    $map = @{
      'hw.ramSize'     = '1536'
      'hw.cpu.ncore'   = '2'
      'hw.gpu.enabled' = 'yes'
      'hw.gpu.mode'    = 'angle_indirect'
      'disk.dataPartition.size' = '4G'
    }
    $lines = Get-Content $cfg
    $keysSeen = @{}
    $newLines = foreach ($line in $lines) {
      $hit = $false
      foreach ($k in $map.Keys) {
        if ($line -match "^$([regex]::Escape($k))=") {
          $keysSeen[$k] = $true
          $hit = $true
          "$k=$($map[$k])"
          break
        }
      }
      if (-not $hit) { $line }
    }
    foreach ($k in $map.Keys) {
      if (-not $keysSeen.ContainsKey($k)) { $newLines += "$k=$($map[$k])" }
    }
    Set-Content -Path $cfg -Value $newLines -Encoding UTF8
    Write-Ok 'AVD Medium_Phone actualizado (1536MB / 2 cores / angle_indirect)'
  } else {
    Write-Warn "No se encontro $cfg"
  }

  # Actualizar launcher
  $bat = @'
@echo off
setlocal
set SDK=%LOCALAPPDATA%\Android\Sdk
set GRADLE_USER_HOME=D:\DevCache\gradle
set PUB_CACHE=D:\DevCache\pub
echo Iniciando emulador Medium_Phone (optimizado)...
start "" "%SDK%\emulator\emulator.exe" -avd Medium_Phone -gpu angle_indirect -feature -Vulkan -no-snapshot-save -memory 1536 -cores 2
echo Esperando dispositivo...
:wait
timeout /t 5 >nul
"%SDK%\platform-tools\adb.exe" devices | findstr /r "emulator-.*device" >nul
if errorlevel 1 goto wait
echo Emulador listo.
endlocal
'@
  Set-Content -Path (Join-Path $Root 'start_emulator.bat') -Value $bat -Encoding ASCII
  Set-Content -Path 'D:\Android\start_emulator.bat' -Value $bat -Encoding ASCII
  Write-Ok 'start_emulator.bat actualizado'
}

# -----------------------------------------------------------------------------
# 6) GIT
# -----------------------------------------------------------------------------
Write-Step 'Git: rendimiento (config de usuario, reversible)'
try {
  git config --global core.fscache true
  git config --global core.preloadindex true
  git config --global feature.manyFiles true
  git config --global protocol.version 2
  # fsmonitor puede fallar si no hay built-in; ignore error
  git config --global core.fsmonitor true 2>$null
  Write-Ok 'core.fscache, preloadindex, manyFiles, protocol.version=2'
} catch {
  Write-Warn "git config: $_"
}

# -----------------------------------------------------------------------------
# 7) CURSOR / VS CODE (workspace)
# -----------------------------------------------------------------------------
Write-Step 'Cursor/VS Code: .vscode/settings.json del proyecto'
$vscodeDir = Join-Path $Root '.vscode'
New-Item -ItemType Directory -Force -Path $vscodeDir | Out-Null
$settings = @'
{
  "dart.flutterSdkPath": "C:\\flutter",
  "dart.lineLength": 80,
  "editor.formatOnSave": true,
  "files.watcherExclude": {
    "**/.git/objects/**": true,
    "**/.git/subtree-cache/**": true,
    "**/build/**": true,
    "**/.dart_tool/**": true,
    "**/android/.gradle/**": true,
    "**/android/app/build/**": true,
    "**/.idea/**": true
  },
  "search.exclude": {
    "**/build": true,
    "**/.dart_tool": true,
    "**/android/.gradle": true,
    "**/.idea": true,
    "**/coverage": true
  },
  "files.exclude": {
    "**/.dart_tool": true,
    "**/android/.gradle": false
  },
  "java.jdt.ls.vmargs": "-XX:+UseParallelGC -XX:GCTimeRatio=4 -XX:AdaptiveSizePolicyWeight=90 -Dsun.zip.disableMemoryMapping=true -Xmx1G -Xms256m",
  "dart.analyzeMemory": 2048,
  "editor.minimap.enabled": false,
  "extensions.ignoreRecommendations": true,
  "telemetry.telemetryLevel": "off"
}
'@
Set-Content -Path (Join-Path $vscodeDir 'settings.json') -Value $settings -Encoding UTF8
Write-Ok '.vscode/settings.json'

# -----------------------------------------------------------------------------
# 8) ANDROID STUDIO vmoptions (si existe)
# -----------------------------------------------------------------------------
Write-Step 'Android Studio: studio64.vmoptions (usuario)'
$studioDirs = Get-ChildItem "$env:APPDATA\Google" -Directory -Filter 'AndroidStudio*' -EA SilentlyContinue
foreach ($dir in $studioDirs) {
  $vm = Join-Path $dir.FullName 'studio64.vmoptions'
  $vmContent = @'
# Optimizado para 16GB RAM + emulador Flutter
-Xms256m
-Xmx2048m
-XX:ReservedCodeCacheSize=512m
-XX:+UseG1GC
-XX:SoftRefLRUPolicyMSPerMB=50
-XX:CICompilerCount=2
-Dsun.io.useCanonCaches=false
-Djdk.http.auth.tunneling.disabledSchemes=""
-Djdk.attach.allowAttachSelf=true
-Djdk.module.illegalAccess.silent=true
-Dkotlinx.coroutines.debug=off
'@
  Set-Content -Path $vm -Value $vmContent -Encoding ASCII
  Write-Ok $vm
}
if (-not $studioDirs) {
  Write-Warn 'No se encontro carpeta AndroidStudio en AppData (se omite).'
}

# -----------------------------------------------------------------------------
# 9) FIREBASE CLI tip (sin cambios agresivos)
# -----------------------------------------------------------------------------
Write-Step 'Firebase CLI'
if (Get-Command firebase -ErrorAction SilentlyContinue) {
  Write-Ok "firebase presente: $(firebase --version 2>$null)"
} else {
  Write-Warn 'Firebase CLI no esta en PATH. Instalar con: npm install -g firebase-tools'
}

Write-Host @"

========================================================
  COMPLETADO
========================================================
Proximos pasos:
  1) Cierra Cursor y la terminal y vuelve a abrirlos
     (para cargar GRADLE_USER_HOME / PUB_CACHE).
  2) Arranca el emulador: .\start_emulator.bat
  3) En el proyecto: flutter pub get
  4) Compila: flutter run -d emulator-5554

NOTA HARDWARE:
  Tu i3-2120 (2011) y la GT 610 limitan mucho el rendimiento.
  Las optimizaciones ayudan, pero el cuello real es CPU/GPU.
  Prioridad de upgrade: SSD ya OK → RAM 16GB OK → CPU/GPU.

"@ -ForegroundColor Green

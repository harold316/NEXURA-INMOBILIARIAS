# Flujo estable en PC con poca RAM: build SIN emulador -> arrancar emulador -> instalar -> run
$ErrorActionPreference = "Stop"
$sdk = Join-Path $env:LOCALAPPDATA "Android\Sdk"
$env:JAVA_HOME = "C:\Program Files\ojdkbuild\java-17-openjdk-17.0.3.0.6-1"
$env:ANDROID_HOME = $sdk
$env:Path = "$env:JAVA_HOME\bin;$sdk\platform-tools;$sdk\emulator;D:\flutter\bin;" + $env:Path
Set-Location "d:\NEXURA"

Write-Host "1) Cerrando emulador para liberar RAM..."
Get-Process -Name "qemu-system-x86_64","qemu-system-x86_64-headless","emulator" -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep 2
& "$sdk\platform-tools\adb.exe" kill-server 2>$null

Write-Host "2) Compilando APK debug (sin emulador)..."
flutter build apk --debug --dart-define=FIREBASE_OPTIONAL=true
if ($LASTEXITCODE -ne 0) { throw "Build falló" }

Write-Host "3) Arrancando Medium Phone..."
& "$PSScriptRoot\start-android-emulator.ps1" -Avd Medium_Phone -TimeoutMinutes 5
if ($LASTEXITCODE -ne 0) { throw "Emulador no arrancó" }

Write-Host "4) Instalando y ejecutando..."
flutter install -d emulator-5554
flutter run -d emulator-5554 --dart-define=FIREBASE_OPTIONAL=true --no-enable-impeller

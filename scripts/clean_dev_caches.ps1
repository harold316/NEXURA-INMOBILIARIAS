# Limpieza SEGURA de caches de build (no toca codigo fuente ni credenciales).
# Uso: powershell -ExecutionPolicy Bypass -File .\scripts\clean_dev_caches.ps1

param([switch]$Aggressive)

$ErrorActionPreference = 'Continue'
Write-Host 'Limpiando caches de desarrollo...' -ForegroundColor Cyan

$targets = @(
  'D:\NEXURA\build',
  'D:\NEXURA\.dart_tool',
  'D:\NEXURA\android\.gradle',
  'D:\NEXURA\android\app\build',
  'D:\NEXURA\android\build'
)

foreach ($t in $targets) {
  if (Test-Path $t) {
    Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue
    Write-Host "  eliminado: $t"
  }
}

if ($Aggressive) {
  Write-Host 'Modo agresivo: caches Gradle transforms (se regeneran solos)...'
  Remove-Item -Recurse -Force 'D:\DevCache\gradle\caches\transforms*' -EA SilentlyContinue
  Remove-Item -Recurse -Force 'D:\DevCache\gradle\caches\build-cache-*' -EA SilentlyContinue
  Write-Host '  OK agresivo'
}

Write-Host 'Listo. Ejecuta: flutter pub get' -ForegroundColor Green

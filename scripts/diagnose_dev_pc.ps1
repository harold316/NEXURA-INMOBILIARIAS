# Diagnostico rapido del equipo para Flutter/Android.
# Uso: powershell -ExecutionPolicy Bypass -File .\scripts\diagnose_dev_pc.ps1

Write-Host "`n=== HARDWARE ===" -ForegroundColor Cyan
Get-CimInstance Win32_Processor | Select-Object Name, NumberOfCores, NumberOfLogicalProcessors | Format-List
$cs = Get-CimInstance Win32_ComputerSystem
$os = Get-CimInstance Win32_OperatingSystem
"RAM total GB: $([math]::Round($cs.TotalPhysicalMemory/1GB,2)) | libre GB: $([math]::Round($os.FreePhysicalMemory/1MB,2))"
Get-PhysicalDisk | Select-Object FriendlyName, MediaType, @{N='SizeGB';E={[math]::Round($_.Size/1GB)}} | Format-Table -AutoSize
Get-CimInstance Win32_VideoController | Select-Object Name | Format-List

Write-Host "=== ENTORNO ===" -ForegroundColor Cyan
"GRADLE_USER_HOME=$([Environment]::GetEnvironmentVariable('GRADLE_USER_HOME','User'))"
"PUB_CACHE=$([Environment]::GetEnvironmentVariable('PUB_CACHE','User'))"
powercfg /getactivescheme
flutter --version 2>$null | Select-Object -First 1
"Java: $((java -version 2>&1 | Select-Object -First 1))"

Write-Host "`n=== DISCO ===" -ForegroundColor Cyan
Get-PSDrive C,D -EA SilentlyContinue | Select-Object Name, @{N='FreeGB';E={[math]::Round($_.Free/1GB,1)}} | Format-Table -AutoSize

Write-Host "`n=== EMULADOR / DEVICES ===" -ForegroundColor Cyan
flutter devices

@echo off
setlocal
set SDK=%LOCALAPPDATA%\Android\Sdk
set GRADLE_USER_HOME=D:\DevCache\gradle
set PUB_CACHE=D:\DevCache\pub
echo Iniciando emulador Medium_Phone (optimizado para GT 610)...
start "" "%SDK%\emulator\emulator.exe" -avd Medium_Phone -gpu angle_indirect -feature -Vulkan -no-snapshot-save -memory 1536 -cores 2
echo Esperando dispositivo...
:wait
timeout /t 5 >nul
"%SDK%\platform-tools\adb.exe" devices | findstr /r "emulator-.*device" >nul
if errorlevel 1 goto wait
echo Emulador listo. Selecciona "sdk gphone64" en Cursor y ejecuta la app.
endlocal

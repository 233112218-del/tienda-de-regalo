@echo off
chcp 65001 >nul
echo ================================================
echo  Copiando el proyecto fuera de OneDrive
echo  Destino: C:\dev\tienda-de-regalo
echo ================================================
echo.

set "ORIGEN=%~dp0"
if "%ORIGEN:~-1%"=="\" set "ORIGEN=%ORIGEN:~0,-1%"
set "DESTINO=C:\dev\tienda-de-regalo"

if exist "%DESTINO%" (
  echo Ya existe la carpeta %DESTINO%.
  echo Borrala o renombrala y vuelve a ejecutar este archivo.
  pause
  exit /b 1
)

mkdir "C:\dev" 2>nul

rem Copia todo menos las carpetas temporales que Flutter vuelve a generar
robocopy "%ORIGEN%" "%DESTINO%" /E /XD build .dart_tool ephemeral /XF mover_fuera_de_onedrive.bat /NFL /NDL /NJH /NP
if %ERRORLEVEL% GEQ 8 (
  echo.
  echo Hubo un error al copiar. Toma captura de esta ventana.
  pause
  exit /b 1
)

echo.
echo Copia lista. Descargando dependencias...
cd /d "%DESTINO%"
call flutter pub get

echo.
echo ================================================
echo  LISTO
echo  Abre en VS Code la carpeta: C:\dev\tienda-de-regalo
echo  y ahi ejecuta:  flutter run -d chrome
echo ================================================
pause

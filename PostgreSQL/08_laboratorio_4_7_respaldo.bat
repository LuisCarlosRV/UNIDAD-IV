@echo off
setlocal
REM Ajusta esta ruta si PostgreSQL 18 está instalado en otra ubicación.
set "PG_BIN=C:\Program Files\PostgreSQL\18\bin"
set "DB=bdventas"
set "OUT=%~dp0..\backup\PostgreSQL"
if not exist "%OUT%" mkdir "%OUT%"

echo Creando respaldo de %DB%...
"%PG_BIN%\pg_dump.exe" -U postgres -d %DB% -F c -f "%OUT%\bdventas.dump"
if errorlevel 1 (
  echo ERROR: pg_dump no pudo completar el respaldo.
  exit /b 1
)
echo Respaldo creado:
dir "%OUT%\bdventas.dump"
endlocal

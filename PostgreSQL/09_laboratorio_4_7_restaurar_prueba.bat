@echo off
setlocal
set "PG_BIN=C:\Program Files\PostgreSQL\18\bin"
set "DUMP=%~dp0..\backup\PostgreSQL\BDventas.dump"
echo Este proceso crea/reemplaza la base BDventas_restauracion.
"%PG_BIN%\createdb.exe" -U postgres BDventas_restauracion
if errorlevel 1 (
  echo No se pudo crear la base. Comprueba si ya existe.
  exit /b 1
)
"%PG_BIN%\pg_restore.exe" -U postgres -d BDventas_restauracion "%DUMP%"
if errorlevel 1 (
  echo ERROR al restaurar.
  exit /b 1
)
"%PG_BIN%\psql.exe" -U postgres -d BDventas_restauracion -c "SELECT COUNT(*) FROM ventas;"
endlocal

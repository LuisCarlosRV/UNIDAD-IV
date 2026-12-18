@echo off
setlocal
set "OUT=%~dp0..\backup\MongoDB"
if not exist "%OUT%" mkdir "%OUT%"

echo Creando respaldo de BDventas...
mongodump --uri="mongodb://127.0.0.1:27017/BDventas" --out="%OUT%\BDventas"
if errorlevel 1 (
  echo ERROR: mongodump no pudo completar el respaldo.
  exit /b 1
)
echo Respaldo creado en:
echo %OUT%\BDventas
endlocal

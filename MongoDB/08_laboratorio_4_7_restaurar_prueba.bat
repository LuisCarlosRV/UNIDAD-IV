@echo off
setlocal
set "DUMP=%~dp0..\backup\MongoDB\BDventas\BDventas"
echo Restaurando en BDventas_restauracion...
mongorestore --uri="mongodb://127.0.0.1:27017" --nsFrom="BDventas.*" --nsTo="BDventas_restauracion.*" "%DUMP%"
if errorlevel 1 (
  echo ERROR al restaurar.
  exit /b 1
)
echo Restauracion solicitada. Verifica las colecciones con mongosh.
endlocal

@echo off
chcp 65001 >nul
title Actualizar base de recoleccion - CaprimedinaUI_Data

echo ========================================================
echo   CaprimedinaUI_Data - Actualizador por Servidor
echo ========================================================
echo.

if "%~1"=="" (
    python "%~dp0fusionar_recoleccion.py"
) else (
    python "%~dp0fusionar_recoleccion.py" %*
)

echo.
echo Puedes compartir toda la carpeta CaprimedinaUI_Data (o solo nodes.lua).
pause

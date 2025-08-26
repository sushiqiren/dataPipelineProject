@echo off
echo =============================================================================
echo CADEMYCODE DATA PIPELINE DEPLOYMENT TEST
echo =============================================================================

set "DEV_DIR=%~dp0dev"
set "PROD_DIR=%~dp0production"
set "BACKUP_DIR=%~dp0backup"
set "LOG_DIR=%~dp0logs"

echo Dev directory: %DEV_DIR%
echo Production directory: %PROD_DIR%
echo Backup directory: %BACKUP_DIR%
echo Log directory: %LOG_DIR%

echo.
echo Creating directories...
if not exist "%PROD_DIR%" mkdir "%PROD_DIR%"
if not exist "%BACKUP_DIR%" mkdir "%BACKUP_DIR%"
if not exist "%LOG_DIR%" mkdir "%LOG_DIR%"

if not exist "%PROD_DIR%\data" mkdir "%PROD_DIR%\data"
if not exist "%PROD_DIR%\logs" mkdir "%PROD_DIR%\logs"
if not exist "%PROD_DIR%\config" mkdir "%PROD_DIR%\config"

echo Directories created successfully.

echo.
echo Checking prerequisites...
if not exist "%DEV_DIR%" (
    echo ERROR: Development directory not found: %DEV_DIR%
    pause
    exit /b 1
)

if not exist "%DEV_DIR%\data_pipeline.py" (
    echo ERROR: Pipeline script not found: %DEV_DIR%\data_pipeline.py
    pause
    exit /b 1
)

python --version >nul 2>&1
if errorlevel 1 (
    echo ERROR: Python is not installed or not in PATH
    pause
    exit /b 1
)

echo All prerequisites satisfied.

echo.
echo Running pipeline...
cd /d "%DEV_DIR%"
python data_pipeline.py

if errorlevel 1 (
    echo ERROR: Pipeline execution failed
    pause
    exit /b 1
) else (
    echo SUCCESS: Pipeline executed successfully
)

echo.
echo Testing complete.
pause

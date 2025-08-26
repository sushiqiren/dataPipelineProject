@echo off
setlocal enabledelayedexpansion

REM =============================================================================
REM Cademycode Data Pipeline Deployment Script
REM =============================================================================

echo =============================================================================
echo CADEMYCODE DATA PIPELINE DEPLOYMENT
echo =============================================================================
echo Started: %date% %time%
echo =============================================================================

REM Configuration
set "DEV_DIR=%~dp0dev"
set "PROD_DIR=%~dp0production"
set "BACKUP_DIR=%~dp0backup"
set "LOG_DIR=%~dp0logs"
set "PIPELINE_SCRIPT=data_pipeline.py"
set "CHANGELOG_FILE=changelog.txt"
set "VERSION_FILE=current_version.txt"

REM Data files to deploy
set DATA_FILES=cademycode_analytics.db student_analytics.csv cademycode_updated.db
set CONFIG_FILES=changelog.txt pipeline_errors.log

echo [INFO] Setting up directory structure...

REM Create directories
if not exist "%PROD_DIR%" mkdir "%PROD_DIR%"
if not exist "%BACKUP_DIR%" mkdir "%BACKUP_DIR%"
if not exist "%LOG_DIR%" mkdir "%LOG_DIR%"
if not exist "%PROD_DIR%\data" mkdir "%PROD_DIR%\data"
if not exist "%PROD_DIR%\logs" mkdir "%PROD_DIR%\logs"
if not exist "%PROD_DIR%\config" mkdir "%PROD_DIR%\config"

echo [SUCCESS] Directory structure created

REM Check prerequisites
echo [INFO] Checking prerequisites...
if not exist "%DEV_DIR%" (
    echo [ERROR] Development directory not found: %DEV_DIR%
    pause
    exit /b 1
)

if not exist "%DEV_DIR%\%PIPELINE_SCRIPT%" (
    echo [ERROR] Pipeline script not found: %DEV_DIR%\%PIPELINE_SCRIPT%
    pause
    exit /b 1
)

python --version >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Python is not installed or not in PATH
    pause
    exit /b 1
)

echo [SUCCESS] All prerequisites satisfied

REM Get current production version
set "CURRENT_VERSION=0.0.0"
if exist "%PROD_DIR%\%VERSION_FILE%" (
    set /p CURRENT_VERSION=<"%PROD_DIR%\%VERSION_FILE%"
)
echo [INFO] Current production version: !CURRENT_VERSION!

REM Run the pipeline
echo [INFO] Starting data pipeline execution...
cd /d "%DEV_DIR%"
python "%PIPELINE_SCRIPT%"

if errorlevel 1 (
    echo [ERROR] Pipeline execution failed
    echo [ERROR] Aborting deployment
    pause
    exit /b 1
)

echo [SUCCESS] Pipeline executed successfully

REM Validate pipeline output
echo [INFO] Validating pipeline output...
set "VALIDATION_PASSED=1"

for %%f in (%DATA_FILES%) do (
    if not exist "%DEV_DIR%\%%f" (
        echo [ERROR] Expected output file missing: %%f
        set "VALIDATION_PASSED=0"
    ) else (
        for %%s in ("%DEV_DIR%\%%f") do (
            if %%~zs==0 (
                echo [ERROR] Output file is empty: %%f
                set "VALIDATION_PASSED=0"
            ) else (
                echo [INFO] Validated: %%f (%%~zs bytes)
            )
        )
    )
)

if !VALIDATION_PASSED!==0 (
    echo [ERROR] Pipeline output validation failed
    pause
    exit /b 1
)

echo [SUCCESS] All pipeline outputs validated

REM Get latest development version from changelog
set "LATEST_VERSION=0.0.0"
if exist "%DEV_DIR%\%CHANGELOG_FILE%" (
    for /f "tokens=2" %%a in ('findstr /C:"VERSION:" "%DEV_DIR%\%CHANGELOG_FILE%"') do set "LATEST_VERSION=%%a"
)
REM Trim spaces from latest version
set "LATEST_VERSION=%LATEST_VERSION: =%"
echo [INFO] Latest development version: !LATEST_VERSION!

REM Compare versions (simple string comparison)
set "CURRENT_VERSION_TRIM=!CURRENT_VERSION: =!"
set "LATEST_VERSION_TRIM=!LATEST_VERSION: =!"

if "!LATEST_VERSION_TRIM!"=="!CURRENT_VERSION_TRIM!" (
    echo [INFO] No version update detected
    echo [INFO] Current version: !CURRENT_VERSION_TRIM!
    echo [INFO] Development version: !LATEST_VERSION_TRIM!
    echo [INFO] Skipping deployment - system is up to date
    
    echo =============================================================================
    echo NO DEPLOYMENT NEEDED - SYSTEM UP TO DATE
    echo =============================================================================
    pause
    exit /b 0
)

echo [INFO] New version detected: !CURRENT_VERSION! -^> !LATEST_VERSION!
echo [INFO] Proceeding with deployment...

REM Create backup
echo [INFO] Creating backup of current production files...
for /f "tokens=1-4 delims=/ " %%a in ('date /t') do set "backup_date=%%d%%b%%c"
for /f "tokens=1-2 delims=: " %%a in ('time /t') do set "backup_time=%%a%%b"
set "backup_time=!backup_time: =!"
set "BACKUP_SUBDIR=%BACKUP_DIR%\backup_!backup_date!_!backup_time!"

mkdir "!BACKUP_SUBDIR!" 2>nul

REM Backup existing files
for %%f in (%DATA_FILES%) do (
    if exist "%PROD_DIR%\data\%%f" (
        copy "%PROD_DIR%\data\%%f" "!BACKUP_SUBDIR!\" >nul 2>&1
        echo [INFO] Backed up: %%f
    )
)

for %%f in (%CONFIG_FILES%) do (
    if exist "%PROD_DIR%\config\%%f" (
        copy "%PROD_DIR%\config\%%f" "!BACKUP_SUBDIR!\" >nul 2>&1
    ) else if exist "%PROD_DIR%\logs\%%f" (
        copy "%PROD_DIR%\logs\%%f" "!BACKUP_SUBDIR!\" >nul 2>&1
    )
    echo [INFO] Backed up config: %%f
)

if exist "%PROD_DIR%\%VERSION_FILE%" (
    copy "%PROD_DIR%\%VERSION_FILE%" "!BACKUP_SUBDIR!\" >nul 2>&1
)

echo [SUCCESS] Backup created at: !BACKUP_SUBDIR!

REM Deploy files
echo [INFO] Deploying files to production...

for %%f in (%DATA_FILES%) do (
    if exist "%DEV_DIR%\%%f" (
        copy "%DEV_DIR%\%%f" "%PROD_DIR%\data\" >nul
        if errorlevel 1 (
            echo [ERROR] Failed to deploy: %%f
            pause
            exit /b 1
        )
        echo [INFO] Deployed data file: %%f
    )
)

for %%f in (%CONFIG_FILES%) do (
    if exist "%DEV_DIR%\%%f" (
        if "%%f"=="pipeline_errors.log" (
            copy "%DEV_DIR%\%%f" "%PROD_DIR%\logs\" >nul
        ) else (
            copy "%DEV_DIR%\%%f" "%PROD_DIR%\config\" >nul
        )
        if errorlevel 1 (
            echo [ERROR] Failed to deploy config: %%f
            pause
            exit /b 1
        )
        echo [INFO] Deployed config file: %%f
    )
)

echo [SUCCESS] File deployment completed

REM Verify deployment
echo [INFO] Verifying deployment...
set "VERIFY_PASSED=1"

for %%f in (%DATA_FILES%) do (
    if exist "%DEV_DIR%\%%f" (
        if exist "%PROD_DIR%\data\%%f" (
            for %%d in ("%DEV_DIR%\%%f") do set "dev_size=%%~zd"
            for %%p in ("%PROD_DIR%\data\%%f") do set "prod_size=%%~zp"
            
            if !dev_size!==!prod_size! (
                echo [INFO] Verified: %%f (!prod_size! bytes)
            ) else (
                echo [ERROR] Size mismatch for %%f: dev=!dev_size!, prod=!prod_size!
                set "VERIFY_PASSED=0"
            )
        ) else (
            echo [ERROR] File missing after deployment: %%f
            set "VERIFY_PASSED=0"
        )
    )
)

if !VERIFY_PASSED!==0 (
    echo [ERROR] Deployment verification failed
    echo [ERROR] Consider manual rollback from: !BACKUP_SUBDIR!
    pause
    exit /b 1
)

echo [SUCCESS] Deployment verification passed

REM Update version
echo !LATEST_VERSION! > "%PROD_DIR%\%VERSION_FILE%"
echo [INFO] Updated production version to: !LATEST_VERSION!

REM Generate deployment report
set "REPORT_FILE=%LOG_DIR%\deployment_report_!backup_date!_!backup_time!.txt"

echo ============================================================================= > "!REPORT_FILE!"
echo CADEMYCODE DATA PIPELINE DEPLOYMENT REPORT >> "!REPORT_FILE!"
echo ============================================================================= >> "!REPORT_FILE!"
echo Deployment Date: %date% %time% >> "!REPORT_FILE!"
echo Status: SUCCESS >> "!REPORT_FILE!"
echo. >> "!REPORT_FILE!"
echo VERSION INFORMATION: >> "!REPORT_FILE!"
echo - Previous Version: !CURRENT_VERSION! >> "!REPORT_FILE!"
echo - New Version: !LATEST_VERSION! >> "!REPORT_FILE!"
echo - Backup Location: !BACKUP_SUBDIR! >> "!REPORT_FILE!"
echo. >> "!REPORT_FILE!"
echo FILES DEPLOYED: >> "!REPORT_FILE!"
for %%f in (%DATA_FILES%) do (
    if exist "%PROD_DIR%\data\%%f" (
        for %%s in ("%PROD_DIR%\data\%%f") do echo - %%f (%%~zs bytes) >> "!REPORT_FILE!"
    )
)
echo. >> "!REPORT_FILE!"
echo CONFIGURATION FILES: >> "!REPORT_FILE!"
for %%f in (%CONFIG_FILES%) do (
    echo - %%f >> "!REPORT_FILE!"
)
echo. >> "!REPORT_FILE!"
echo ============================================================================= >> "!REPORT_FILE!"

echo [SUCCESS] Deployment report generated: !REPORT_FILE!

echo =============================================================================
echo DEPLOYMENT COMPLETED SUCCESSFULLY!
echo =============================================================================
echo Status: SUCCESS
echo Version: !CURRENT_VERSION! -^> !LATEST_VERSION!
echo Production Directory: %PROD_DIR%
echo Backup Directory: !BACKUP_SUBDIR!
echo Report: !REPORT_FILE!
echo =============================================================================

echo.
echo Press any key to view the production directory structure...
pause >nul

echo.
echo PRODUCTION DIRECTORY STRUCTURE:
echo %PROD_DIR%
dir "%PROD_DIR%" /s

echo.
echo Deployment completed successfully!
pause

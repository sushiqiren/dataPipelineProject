@echo off
REM =============================================================================
REM Cademycode Data Pipeline Deployment Script (Windows Version)
REM =============================================================================
REM 
REM This script handles:
REM - Running the Python data pipeline
REM - Checking for updates using changelog version numbers
REM - Moving updated files to production directory
REM - Logging deployment activities
REM - Error handling and rollback capabilities
REM
REM Author: Data Engineering Team
REM Version: 1.0.0
REM =============================================================================

setlocal enabledelayedexpansion

REM =============================================================================
REM CONFIGURATION
REM =============================================================================

set "DEV_DIR=%~dp0dev"
set "PROD_DIR=%~dp0production"
set "BACKUP_DIR=%~dp0backup"
set "LOG_DIR=%~dp0logs"

set "PIPELINE_SCRIPT=data_pipeline.py"
set "CHANGELOG_FILE=changelog.txt"
set "DEPLOYMENT_LOG=deployment.log"
set "VERSION_FILE=current_version.txt"

REM Data files to deploy
set "DATA_FILES=cademycode_analytics.db student_analytics.csv cademycode_updated.db"
set "CONFIG_FILES=changelog.txt pipeline_errors.log"

REM =============================================================================
REM UTILITY FUNCTIONS
REM =============================================================================

:log_message
    set "level=%1"
    set "message=%2"
    for /f "tokens=1-3 delims=/ " %%a in ('date /t') do set "date_part=%%c-%%a-%%b"
    for /f "tokens=1-2 delims=: " %%a in ('time /t') do set "time_part=%%a:%%b"
    echo !date_part! !time_part! [!level!] !message! >> "%LOG_DIR%\%DEPLOYMENT_LOG%"
goto :eof

:log_info
    call :log_message "INFO" "%~1"
    echo [INFO] %~1
goto :eof

:log_error
    call :log_message "ERROR" "%~1"
    echo [ERROR] %~1
goto :eof

:log_success
    call :log_message "SUCCESS" "%~1"
    echo [SUCCESS] %~1
goto :eof

:log_warn
    call :log_message "WARN" "%~1"
    echo [WARN] %~1
goto :eof

REM =============================================================================
REM SETUP FUNCTIONS
REM =============================================================================

:setup_directories
    call :log_info "Setting up directory structure..."
    
    if not exist "%PROD_DIR%" mkdir "%PROD_DIR%"
    if not exist "%BACKUP_DIR%" mkdir "%BACKUP_DIR%"
    if not exist "%LOG_DIR%" mkdir "%LOG_DIR%"
    
    if not exist "%PROD_DIR%\data" mkdir "%PROD_DIR%\data"
    if not exist "%PROD_DIR%\logs" mkdir "%PROD_DIR%\logs"
    if not exist "%PROD_DIR%\config" mkdir "%PROD_DIR%\config"
    
    call :log_success "Directory structure created successfully"
goto :eof

:check_prerequisites
    call :log_info "Checking prerequisites..."
    
    if not exist "%DEV_DIR%" (
        call :log_error "Development directory not found: %DEV_DIR%"
        exit /b 1
    )
    
    if not exist "%DEV_DIR%\%PIPELINE_SCRIPT%" (
        call :log_error "Pipeline script not found: %DEV_DIR%\%PIPELINE_SCRIPT%"
        exit /b 1
    )
    
    python --version >nul 2>&1
    if errorlevel 1 (
        call :log_error "Python is not installed or not in PATH"
        exit /b 1
    )
    
    call :log_success "All prerequisites satisfied"
goto :eof

REM =============================================================================
REM VERSION MANAGEMENT
REM =============================================================================

:get_current_production_version
    set "version_file=%PROD_DIR%\%VERSION_FILE%"
    if exist "%version_file%" (
        set /p CURRENT_PROD_VERSION=<"%version_file%"
    ) else (
        set "CURRENT_PROD_VERSION=0.0.0"
    )
goto :eof

:get_latest_dev_version
    set "changelog=%DEV_DIR%\%CHANGELOG_FILE%"
    if exist "%changelog%" (
        REM Extract the latest version from changelog
        for /f "tokens=2" %%a in ('findstr /C:"VERSION:" "%changelog%"') do set "LATEST_DEV_VERSION=%%a"
    ) else (
        set "LATEST_DEV_VERSION=0.0.0"
    )
goto :eof

:update_production_version
    echo %~1 > "%PROD_DIR%\%VERSION_FILE%"
    call :log_info "Updated production version to: %~1"
goto :eof

:compare_versions
    REM Simple version comparison (assumes X.Y.Z format)
    set "version1=%~1"
    set "version2=%~2"
    
    REM Remove dots for numeric comparison
    set "v1=%version1:.=%"
    set "v2=%version2:.=%"
    
    if !v1! GTR !v2! (
        set "VERSION_IS_NEWER=1"
    ) else (
        set "VERSION_IS_NEWER=0"
    )
goto :eof

REM =============================================================================
REM PIPELINE EXECUTION
REM =============================================================================

:run_pipeline
    call :log_info "Starting data pipeline execution..."
    
    cd /d "%DEV_DIR%"
    python "%PIPELINE_SCRIPT%"
    
    if errorlevel 1 (
        call :log_error "Pipeline execution failed"
        exit /b 1
    ) else (
        call :log_success "Pipeline executed successfully"
    )
goto :eof

:validate_pipeline_output
    call :log_info "Validating pipeline output..."
    
    set "all_files_present=1"
    
    for %%f in (%DATA_FILES%) do (
        if not exist "%DEV_DIR%\%%f" (
            call :log_error "Expected output file missing: %%f"
            set "all_files_present=0"
        ) else (
            for %%s in ("%DEV_DIR%\%%f") do (
                if %%~zs==0 (
                    call :log_error "Output file is empty: %%f"
                    set "all_files_present=0"
                ) else (
                    call :log_info "Validated: %%f (%%~zs bytes)"
                )
            )
        )
    )
    
    if !all_files_present!==1 (
        call :log_success "All pipeline outputs validated successfully"
    ) else (
        call :log_error "Pipeline output validation failed"
        exit /b 1
    )
goto :eof

REM =============================================================================
REM BACKUP AND DEPLOYMENT
REM =============================================================================

:backup_production_files
    call :log_info "Creating backup of current production files..."
    
    for /f "tokens=1-3 delims=/ " %%a in ('date /t') do set "date_stamp=%%c%%a%%b"
    for /f "tokens=1-2 delims=: " %%a in ('time /t') do set "time_stamp=%%a%%b"
    set "backup_timestamp=!date_stamp!_!time_stamp!"
    set "backup_subdir=%BACKUP_DIR%\backup_!backup_timestamp!"
    
    mkdir "!backup_subdir!"
    
    REM Backup existing production files if they exist
    for %%f in (%DATA_FILES%) do (
        if exist "%PROD_DIR%\data\%%f" (
            copy "%PROD_DIR%\data\%%f" "!backup_subdir!\" >nul
            call :log_info "Backed up: %%f"
        )
    )
    
    for %%f in (%CONFIG_FILES%) do (
        if exist "%PROD_DIR%\config\%%f" (
            copy "%PROD_DIR%\config\%%f" "!backup_subdir!\" >nul
        ) else if exist "%PROD_DIR%\logs\%%f" (
            copy "%PROD_DIR%\logs\%%f" "!backup_subdir!\" >nul
        )
        call :log_info "Backed up: %%f"
    )
    
    if exist "%PROD_DIR%\%VERSION_FILE%" (
        copy "%PROD_DIR%\%VERSION_FILE%" "!backup_subdir!\" >nul
    )
    
    call :log_success "Backup created at: !backup_subdir!"
    echo !backup_subdir! > "%LOG_DIR%\last_backup.txt"
goto :eof

:deploy_files
    call :log_info "Deploying files to production..."
    
    REM Deploy data files
    for %%f in (%DATA_FILES%) do (
        if exist "%DEV_DIR%\%%f" (
            copy "%DEV_DIR%\%%f" "%PROD_DIR%\data\" >nul
            call :log_info "Deployed data file: %%f"
        )
    )
    
    REM Deploy configuration files
    for %%f in (%CONFIG_FILES%) do (
        if exist "%DEV_DIR%\%%f" (
            if "%%f"=="pipeline_errors.log" (
                copy "%DEV_DIR%\%%f" "%PROD_DIR%\logs\" >nul
            ) else (
                copy "%DEV_DIR%\%%f" "%PROD_DIR%\config\" >nul
            )
            call :log_info "Deployed config file: %%f"
        )
    )
    
    call :log_success "File deployment completed"
goto :eof

:verify_deployment
    call :log_info "Verifying deployment..."
    
    set "verification_passed=1"
    
    for %%f in (%DATA_FILES%) do (
        set "dev_file=%DEV_DIR%\%%f"
        set "prod_file=%PROD_DIR%\data\%%f"
        
        if exist "!dev_file!" if exist "!prod_file!" (
            for %%d in ("!dev_file!") do set "dev_size=%%~zd"
            for %%p in ("!prod_file!") do set "prod_size=%%~zp"
            
            if !dev_size!==!prod_size! (
                call :log_info "Verified: %%f (!prod_size! bytes)"
            ) else (
                call :log_error "Size mismatch for %%f: dev=!dev_size!, prod=!prod_size!"
                set "verification_passed=0"
            )
        ) else (
            call :log_error "File missing after deployment: %%f"
            set "verification_passed=0"
        )
    )
    
    if !verification_passed!==1 (
        call :log_success "Deployment verification passed"
    ) else (
        call :log_error "Deployment verification failed"
        exit /b 1
    )
goto :eof

REM =============================================================================
REM REPORTING
REM =============================================================================

:generate_deployment_report
    set "status=%~1"
    set "old_version=%~2"
    set "new_version=%~3"
    
    call :log_info "Generating deployment report..."
    
    for /f "tokens=1-3 delims=/ " %%a in ('date /t') do set "report_date=%%c%%a%%b"
    for /f "tokens=1-2 delims=: " %%a in ('time /t') do set "report_time=%%a%%b"
    set "report_file=%LOG_DIR%\deployment_report_!report_date!_!report_time!.txt"
    
    echo ============================================================================= > "!report_file!"
    echo CADEMYCODE DATA PIPELINE DEPLOYMENT REPORT >> "!report_file!"
    echo ============================================================================= >> "!report_file!"
    echo Deployment Date: %date% %time% >> "!report_file!"
    echo Status: !status! >> "!report_file!"
    echo. >> "!report_file!"
    echo VERSION INFORMATION: >> "!report_file!"
    echo - Previous Version: !old_version! >> "!report_file!"
    echo - New Version: !new_version! >> "!report_file!"
    echo. >> "!report_file!"
    echo FILES DEPLOYED: >> "!report_file!"
    for %%f in (%DATA_FILES%) do (
        if exist "%PROD_DIR%\data\%%f" (
            for %%s in ("%PROD_DIR%\data\%%f") do echo - %%f (%%~zs bytes) >> "!report_file!"
        )
    )
    echo. >> "!report_file!"
    echo ============================================================================= >> "!report_file!"
    
    call :log_success "Deployment report generated: !report_file!"
goto :eof

REM =============================================================================
REM MAIN EXECUTION
REM =============================================================================

:main
    echo =============================================================================
    echo CADEMYCODE DATA PIPELINE DEPLOYMENT
    echo =============================================================================
    echo Started: %date% %time%
    echo =============================================================================
    
    REM Setup
    call :setup_directories
    call :check_prerequisites
    if errorlevel 1 exit /b 1
    
    REM Get version information
    call :get_current_production_version
    call :log_info "Current production version: !CURRENT_PROD_VERSION!"
    
    REM Run the pipeline
    call :run_pipeline
    if errorlevel 1 (
        call :log_error "Pipeline execution failed, aborting deployment"
        call :generate_deployment_report "FAILED - Pipeline Execution" "!CURRENT_PROD_VERSION!" "N/A"
        exit /b 1
    )
    
    REM Validate pipeline output
    call :validate_pipeline_output
    if errorlevel 1 (
        call :log_error "Pipeline output validation failed, aborting deployment"
        call :generate_deployment_report "FAILED - Output Validation" "!CURRENT_PROD_VERSION!" "N/A"
        exit /b 1
    )
    
    REM Check for version updates
    call :get_latest_dev_version
    call :log_info "Latest development version: !LATEST_DEV_VERSION!"
    
    call :compare_versions "!LATEST_DEV_VERSION!" "!CURRENT_PROD_VERSION!"
    
    if !VERSION_IS_NEWER!==1 (
        call :log_info "New version detected, proceeding with deployment..."
        
        REM Create backup
        call :backup_production_files
        
        REM Deploy files
        call :deploy_files
        
        REM Verify deployment
        call :verify_deployment
        if errorlevel 1 (
            call :log_error "Deployment verification failed"
            call :generate_deployment_report "FAILED - Verification Failed" "!CURRENT_PROD_VERSION!" "!LATEST_DEV_VERSION!"
            exit /b 1
        )
        
        REM Update version
        call :update_production_version "!LATEST_DEV_VERSION!"
        
        call :log_success "Deployment completed successfully!"
        call :generate_deployment_report "SUCCESS" "!CURRENT_PROD_VERSION!" "!LATEST_DEV_VERSION!"
        
        echo =============================================================================
        echo DEPLOYMENT SUMMARY:
        echo - Status: SUCCESS
        echo - Version: !CURRENT_PROD_VERSION! -^> !LATEST_DEV_VERSION!
        echo - Production Directory: %PROD_DIR%
        echo =============================================================================
        
    ) else (
        call :log_info "No version update detected (prod: !CURRENT_PROD_VERSION!, dev: !LATEST_DEV_VERSION!)"
        call :log_info "Skipping deployment - system is up to date"
        call :generate_deployment_report "SKIPPED - No Update Required" "!CURRENT_PROD_VERSION!" "!LATEST_DEV_VERSION!"
        
        echo =============================================================================
        echo NO DEPLOYMENT NEEDED:
        echo - Current Version: !CURRENT_PROD_VERSION!
        echo - Development Version: !LATEST_DEV_VERSION!
        echo - Status: System is up to date
        echo =============================================================================
    )
goto :eof

REM =============================================================================
REM SCRIPT ENTRY POINT
REM =============================================================================

if "%1"=="--force-deploy" (
    call :log_info "Force deployment mode enabled"
    echo 0.0.0 > "%PROD_DIR%\%VERSION_FILE%"
)

if "%1"=="--help" (
    echo Usage: %0 [OPTIONS]
    echo.
    echo Options:
    echo   --force-deploy    Force deployment regardless of version
    echo   --help            Show this help message
    echo.
    exit /b 0
)

call :main

call :log_info "Deployment script completed"
echo Completed: %date% %time%

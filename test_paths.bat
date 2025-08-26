@echo off
echo Script location: %~dp0
echo Current directory: %cd%
echo Dev directory should be: %~dp0dev
if exist "%~dp0dev" (
    echo Dev directory exists
) else (
    echo Dev directory does not exist
)
pause

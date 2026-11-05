
@echo off
setlocal EnableExtensions EnableDelayedExpansion
title iOS Sweet - HEROLTE Builder

set "REPO=berlecf-code/ios-a5xelte"
set "BRANCH=herolte"
set "ROOT=%~dp0"
set "OUT=%ROOT%out"
set "GH="

echo ==========================================
echo       iOS SWEET - GALAXY S7 HEROLTE
echo ==========================================

echo.
echo [1/6] Searching GitHub CLI...

REM Search PATH
for %%G in (gh.exe) do set "GH=%%~$PATH:G"

REM Search standard installation directories
if not defined GH if exist "%ProgramFiles%\GitHub CLI\gh.exe" set "GH=%ProgramFiles%\GitHub CLI\gh.exe"
if not defined GH if exist "%LOCALAPPDATA%\Programs\GitHub CLI\gh.exe" set "GH=%LOCALAPPDATA%\Programs\GitHub CLI\gh.exe"
if not defined GH if exist "%LOCALAPPDATA%\Microsoft\WinGet\Links\gh.exe" set "GH=%LOCALAPPDATA%\Microsoft\WinGet\Links\gh.exe"

if not defined GH (
    echo [ERROR] GitHub CLI not found.
    echo Install: winget install --id GitHub.cli --source winget
    pause
    exit /b 1
)

echo Found: %GH%

echo.
echo [2/6] Checking GitHub authentication...

"%GH%" auth status
if errorlevel 1 (
    echo Please authenticate:
    "%GH%" auth login
    if errorlevel 1 exit /b 1
)

echo.
echo [3/6] Checking repository...

"%GH%" repo view %REPO%
if errorlevel 1 (
    echo [ERROR] Cannot access repository.
    pause
    exit /b 1
)

echo.
echo [4/6] Saving previous workflow ID...

set "OLD_RUN="
for /f "delims=" %%R in ('"%GH%" run list --repo %REPO% --workflow xnu.yml --branch %BRANCH% --limit 1 --json databaseId --jq ".[0].databaseId" 2^>nul') do set "OLD_RUN=%%R"

echo Previous run: !OLD_RUN!

echo.
echo [5/6] Starting HEROLTE build...

"%GH%" workflow run xnu.yml --repo %REPO% --ref %BRANCH% -f macos_version=13.5 -f kernel_config=DEVELOPMENT -f machine_config=HEROLTE -f keep_going=true -f runner=macos-15-intel

if errorlevel 1 (
    echo [ERROR] Workflow start failed.
    pause
    exit /b 1
)

set "RUN_ID="

for /l %%I in (1,1,30) do (
    for /f "delims=" %%R in ('"%GH%" run list --repo %REPO% --workflow xnu.yml --branch %BRANCH% --limit 1 --json databaseId --jq ".[0].databaseId" 2^>nul') do set "RUN_ID=%%R"
    if defined RUN_ID if not "!RUN_ID!"=="!OLD_RUN!" goto FOUND
    timeout /t 3 /nobreak >nul
)

echo [ERROR] Cannot find new run.
pause
exit /b 1

:FOUND
echo.
echo Build ID: !RUN_ID!

echo.
echo [6/6] Waiting for compilation...

"%GH%" run watch !RUN_ID! --repo %REPO% --exit-status

if errorlevel 1 (
    echo [ERROR] Build failed.
    pause
    exit /b 1
)

if not exist "%OUT%" mkdir "%OUT%"

echo Downloading artifacts...

"%GH%" run download !RUN_ID! --repo %REPO% --dir "%OUT%"

echo.
echo ==========================================
echo BUILD FINISHED
echo ==========================================
echo Output: %OUT%
pause

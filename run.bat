@echo off
setlocal EnableDelayedExpansion

:: StackNotes Run Script

echo =======================================
echo        StackNotes Runner Utility       
echo =======================================
echo.

:menu
echo Select a platform to run:
echo 1) Android
echo 2) iOS
echo 3) Web (Chrome)
echo 4) Windows / Desktop
echo 5) Clean Project
echo 6) Update Packages
echo q) Quit
echo.

set /p choice="Enter your choice: "

if "%choice%"=="1" goto run_android
if "%choice%"=="2" goto run_ios
if "%choice%"=="3" goto run_web
if "%choice%"=="4" goto run_windows
if "%choice%"=="5" goto clean_project
if "%choice%"=="6" goto update_packages
if /i "%choice%"=="q" goto end
echo Invalid option. Please try again.
echo.
goto menu

:run_android
echo Running Android...
set "DEVICE_ID="
for /f "tokens=2 delims=•" %%a in ('flutter devices ^| findstr /i "android-"') do (
    if not defined DEVICE_ID set "DEVICE_ID=%%a"
)
if defined DEVICE_ID (
    set "DEVICE_ID=%DEVICE_ID: =%"
    call flutter run -d !DEVICE_ID!
) else (
    echo No Android device found!
)
goto after_action

:run_ios
echo Running iOS...
set "DEVICE_ID="
for /f "tokens=2 delims=•" %%a in ('flutter devices ^| findstr /i "ios"') do (
    if not defined DEVICE_ID set "DEVICE_ID=%%a"
)
if defined DEVICE_ID (
    set "DEVICE_ID=%DEVICE_ID: =%"
    call flutter run -d !DEVICE_ID!
) else (
    echo No iOS device found!
)
goto after_action

:run_web
echo Running Web...
call flutter run -d chrome
goto after_action

:run_windows
echo Running Windows/Desktop...
call flutter run -d windows
goto after_action

:clean_project
echo Cleaning project...
call flutter clean
goto after_action

:update_packages
echo Updating packages...
call flutter pub upgrade
goto after_action

:after_action
echo.
echo ---------------------------------------
goto menu

:end
echo Exiting...
endlocal

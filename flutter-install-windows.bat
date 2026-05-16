@echo off
echo ========================================
echo Flutter Installation Script for Windows
echo ========================================
echo.

echo Checking if Flutter is already installed...
flutter --version >nul 2>&1
if %errorlevel% equ 0 (
    echo Flutter is already installed!
    flutter --version
    echo.
    goto :build_apk
)

echo Flutter not found. Installing Flutter...
echo.

REM Create Flutter directory in C drive
if not exist "C:\flutter" mkdir "C:\flutter"

echo Downloading Flutter SDK...
powershell -Command "& {Invoke-WebRequest -Uri 'https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.19.6-stable.zip' -OutFile 'C:\flutter.zip'}"

echo Extracting Flutter SDK...
powershell -Command "& {Expand-Archive -Path 'C:\flutter.zip' -DestinationPath 'C:\' -Force}"

echo Cleaning up...
del "C:\flutter.zip"

echo Adding Flutter to PATH...
setx PATH "%PATH%;C:\flutter\bin" /M
set PATH=%PATH%;C:\flutter\bin

echo Flutter installation completed!
echo.

:build_apk
echo ========================================
echo Building PayCrypt APK
echo ========================================
echo.

cd /d "C:\Users\salma\paycrypt-mobile-app\apps\mobile"

echo Checking Flutter doctor...
flutter doctor

echo.
echo Installing Flutter dependencies...
flutter pub get

echo.
echo Cleaning previous builds...
flutter clean

echo.
echo Building release APK...
flutter build apk --release

echo.
echo ========================================
echo Build Completed!
echo ========================================
echo.

if exist "build\app\outputs\flutter-apk\app-release.apk" (
    echo APK built successfully!
    echo Location: build\app\outputs\flutter-apk\app-release.apk
    
    REM Get file size
    for %%F in ("build\app\outputs\flutter-apk\app-release.apk") do set size=%%~zF
    echo File size: %size% bytes
    
    REM Copy to desktop with timestamp
    for /f "tokens=2 delims==" %%a in ('wmic OS Get localdatetime /value') do set "dt=%%a"
    set "YYYY=%dt:~0,4%"
    set "MM=%dt:~4,2%"
    set "DD=%dt:~6,2%"
    set "HH=%dt:~8,2%"
    set "Min=%dt:~10,2%"
    set "SS=%dt:~12,2%"
    set "timestamp=%YYYY%%MM%%DD%_%HH%%Min%%SS%"
    
    copy "build\app\outputs\flutter-apk\app-release.apk" "%USERPROFILE%\Desktop\PayCrypt_%timestamp%.apk"
    echo APK also copied to desktop: PayCrypt_%timestamp%.apk
) else (
    echo ERROR: APK build failed!
    echo Please check the error messages above.
)

echo.
echo To install the APK on your device:
echo 1. Enable "Unknown sources" in Android settings
echo 2. Copy the APK to your Android device
echo 3. Tap on the APK file to install
echo.
echo Or use ADB if you have Android SDK:
echo adb install "build\app\outputs\flutter-apk\app-release.apk"

pause

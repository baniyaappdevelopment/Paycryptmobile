@echo off
echo ========================================
echo PayCrypt APK Build Script
echo ========================================
echo.

REM Check if Flutter is installed
flutter --version >nul 2>&1
if %errorlevel% neq 0 (
    echo ERROR: Flutter is not installed or not in PATH!
    echo.
    echo Please install Flutter first:
    echo 1. Download from: https://flutter.dev/docs/get-started/install/windows
    echo 2. Extract to C:\flutter
    echo 3. Add C:\flutter\bin to PATH
    echo 4. Restart Command Prompt
    echo.
    echo Then run this script again.
    pause
    exit /b 1
)

echo Flutter found:
flutter --version
echo.

echo Navigating to mobile app directory...
cd /d "C:\Users\salma\paycrypt-mobile-app\apps\mobile"

if not exist "pubspec.yaml" (
    echo ERROR: pubspec.yaml not found!
    echo Make sure you're in the correct directory.
    pause
    exit /b 1
)

echo.
echo Installing Flutter dependencies...
flutter pub get
if %errorlevel% neq 0 (
    echo ERROR: Failed to install dependencies!
    pause
    exit /b 1
)

echo.
echo Cleaning previous builds...
flutter clean

echo.
echo Building release APK...
flutter build apk --release
if %errorlevel% neq 0 (
    echo ERROR: APK build failed!
    echo.
    echo Common solutions:
    echo 1. Run: flutter doctor
    echo 2. Accept Android licenses: flutter doctor --android-licenses
    echo 3. Check Android SDK installation
    pause
    exit /b 1
)

echo.
echo ========================================
echo BUILD SUCCESSFUL!
echo ========================================
echo.

if exist "build\app\outputs\flutter-apk\app-release.apk" (
    echo APK Location: build\app\outputs\flutter-apk\app-release.apk
    
    REM Get file size
    for %%F in ("build\app\outputs\flutter-apk\app-release.apk") do (
        set size=%%~zF
        set /a sizeMB=!size!/1048576
    )
    echo File Size: !sizeMB! MB
    
    REM Copy to desktop with timestamp
    for /f "tokens=2 delims==" %%a in ('wmic OS Get localdatetime /value') do set "dt=%%a"
    set "YYYY=%dt:~0,4%"
    set "MM=%dt:~4,2%"
    set "DD=%dt:~6,2%"
    set "HH=%dt:~8,2%"
    set "Min=%dt:~10,2%"
    set "timestamp=%YYYY%%MM%%DD%_%HH%%Min%"
    
    copy "build\app\outputs\flutter-apk\app-release.apk" "%USERPROFILE%\Desktop\PayCrypt_%timestamp%.apk"
    echo.
    echo APK copied to desktop: PayCrypt_%timestamp%.apk
    echo.
    echo ========================================
    echo INSTALLATION INSTRUCTIONS
    echo ========================================
    echo.
    echo Method 1: Direct Installation
    echo 1. Copy the APK to your Android device
    echo 2. Enable "Unknown sources" in Android settings
    echo 3. Tap the APK file to install
    echo.
    echo Method 2: Using ADB (if available)
    echo adb install "build\app\outputs\flutter-apk\app-release.apk"
    echo.
    echo Your PayCrypt app is ready! 🎉
) else (
    echo ERROR: APK file not found!
    echo Something went wrong during the build process.
)

pause

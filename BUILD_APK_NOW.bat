@echo off
echo ========================================
echo 🚀 PAYCRYPT APK BUILDER
echo ========================================
echo.

REM Check if Flutter is working
flutter --version >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Flutter not found in PATH!
    echo.
    echo Please run this first:
    echo set PATH=%PATH%;C:\Users\salma\flutter\bin
    echo.
    pause
    exit /b 1
)

echo ✅ Flutter found:
flutter --version | head -1
echo.

REM Set Flutter path
set PATH=%PATH%;C:\Users\salma\flutter\bin

REM Navigate to app directory
cd /d "C:\Users\salma\paycrypt-mobile-app\apps\mobile"

echo 📦 Installing dependencies...
flutter pub get
if %errorlevel% neq 0 (
    echo ❌ Failed to install dependencies!
    pause
    exit /b 1
)

echo 🔧 Cleaning previous builds...
flutter clean

echo 🏗️  Building release APK...
echo This may take 2-5 minutes...
echo.

REM Try to build APK
flutter build apk --release

echo.
echo ========================================
echo 🔍 CHECKING BUILD RESULTS
echo ========================================

REM Check if APK was built successfully
if exist "build\app\outputs\flutter-apk\app-release.apk" (
    echo ✅ SUCCESS! APK Built Successfully!
    echo.
    
    REM Get file info
    for %%F in ("build\app\outputs\flutter-apk\app-release.apk") do (
        set size=%%~zF
        set /a sizeMB=!size!/1048576
    )
    
    echo 📱 APK Details:
    echo   Location: build\app\outputs\flutter-apk\app-release.apk
    echo   Size: !sizeMB! MB
    echo.
    
    REM Copy to desktop with timestamp
    for /f "tokens=2 delims==" %%a in ('wmic OS Get localdatetime /value') do set "dt=%%a"
    set "YYYY=%dt:~0,4%"
    set "MM=%dt:~4,2%"
    set "DD=%dt:~6,2%"
    set "HH=%dt:~8,2%"
    set "Min=%dt:~10,2%"
    set "timestamp=%YYYY%%MM%%DD%_%HH%%Min%"
    
    copy "build\app\outputs\flutter-apk\app-release.apk" "%USERPROFILE%\Desktop\PayCrypt_%timestamp%.apk" >nul 2>&1
    
    if exist "%USERPROFILE%\Desktop\PayCrypt_%timestamp%.apk" (
        echo ✅ APK copied to desktop: PayCrypt_%timestamp%.apk
    )
    
    echo.
    echo ========================================
    echo 📲 INSTALLATION INSTRUCTIONS
    echo ========================================
    echo.
    echo Method 1: Direct Installation
    echo 1. Transfer PayCrypt_%timestamp%.apk to your Android device
    echo 2. On Android: Settings → Security → Enable "Unknown sources"
    echo 3. Tap the APK file to install
    echo.
    echo Method 2: Using ADB (if you have Android SDK)
    echo adb install "build\app\outputs\flutter-apk\app-release.apk"
    echo.
    echo 🎉 Your PayCrypt app is ready for testing!
    
) else (
    echo ❌ APK Build Failed!
    echo.
    echo 🔧 Common Solutions:
    echo 1. Install Android Studio from: https://developer.android.com/studio
    echo 2. Set ANDROID_HOME environment variable
    echo 3. Run: flutter doctor --android-licenses
    echo 4. Check if Android SDK is properly installed
    echo.
    echo 📋 Current Status:
    echo   Flutter: ✅ Installed
    echo   Android SDK: ❌ Not Found
    echo   Dependencies: ✅ Installed
    echo.
    echo 🚀 Next Step: Install Android Studio to complete setup
)

echo.
pause

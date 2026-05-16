@echo off
echo ========================================
echo Build PayCrypt APK (Temporary Environment)
echo ========================================
echo.

REM Set temporary environment variables for this session
set ANDROID_HOME=C:\Users\salma\android-sdk
set ANDROID_SDK_ROOT=C:\Users\salma\android-sdk
set PATH=%PATH%;C:\Users\salma\flutter\bin;C:\Users\salma\android-sdk\cmdline-tools\latest\bin;C:\Users\salma\android-sdk\platform-tools

echo Flutter version:
flutter --version
echo.

echo Android SDK location: %ANDROID_HOME%
echo.

echo Navigating to mobile app directory...
cd /d "C:\Users\salma\paycrypt-mobile-app\apps\mobile"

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
echo Build Status Check
echo ========================================
echo.

if exist "build\app\outputs\flutter-apk\app-release.apk" (
    echo ✅ APK Built Successfully!
    echo.
    echo Location: build\app\outputs\flutter-apk\app-release.apk
    
    REM Get file size
    for %%F in ("build\app\outputs\flutter-apk\app-release.apk") do (
        set size=%%~zF
        set /a sizeMB=!size!/1048576
    )
    echo File Size: !sizeMB! MB
    
    REM Copy to desktop
    for /f "tokens=2 delims==" %%a in ('wmic OS Get localdatetime /value') do set "dt=%%a"
    set "YYYY=%dt:~0,4%"
    set "MM=%dt:~4,2%"
    set "DD=%dt:~6,2%"
    set "HH=%dt:~8,2%"
    set "Min=%dt:~10,2%"
    set "timestamp=%YYYY%%MM%%DD%_%HH%%Min%"
    
    copy "build\app\outputs\flutter-apk\app-release.apk" "%USERPROFILE%\Desktop\PayCrypt_%timestamp%.apk"
    echo.
    echo 📱 APK copied to desktop: PayCrypt_%timestamp%.apk
    echo.
    echo ========================================
    echo INSTALLATION INSTRUCTIONS
    echo ========================================
    echo.
    echo Method 1: Direct Installation
    echo 1. Transfer PayCrypt_%timestamp%.apk to your Android device
    echo 2. On Android: Settings → Security → Enable "Unknown sources"
    echo 3. Tap the APK file to install
    echo.
    echo Method 2: Using ADB (if available)
    echo adb install "build\app\outputs\flutter-apk\app-release.apk"
    echo.
    echo 🎉 Your PayCrypt app is ready!
) else (
    echo ❌ APK Build Failed!
    echo.
    echo Common solutions:
    echo 1. Make sure Android SDK is properly installed
    echo 2. Run: flutter doctor
    echo 3. Accept Android licenses: flutter doctor --android-licenses
    echo 4. Check if ANDROID_HOME is set correctly
    echo.
    echo Current ANDROID_HOME: %ANDROID_HOME%
    echo Current PATH includes: %PATH%
)

pause

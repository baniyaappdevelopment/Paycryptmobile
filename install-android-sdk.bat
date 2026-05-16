@echo off
echo ========================================
echo Android SDK Installation for Flutter
echo ========================================
echo.

echo Creating Android SDK directory...
if not exist "C:\Users\salma\android-sdk" mkdir "C:\Users\salma\android-sdk"

cd /d "C:\Users\salma\android-sdk"

echo.
echo Downloading Android SDK Command Line Tools...
powershell -Command "& {Invoke-WebRequest -Uri 'https://dl.google.com/android/repository/commandlinetools-win-11076708_latest.zip' -OutFile 'commandlinetools-win.zip'}"

echo.
echo Extracting Android SDK tools...
powershell -Command "& {Expand-Archive -Path 'commandlinetools-win.zip' -DestinationPath '.' -Force}"

echo.
echo Creating cmdline-tools directory structure...
if not exist "cmdline-tools\latest" mkdir "cmdline-tools\latest"
move cmdline-tools\* cmdline-tools\latest\ >nul 2>&1

echo.
echo Setting environment variables...
setx ANDROID_HOME "C:\Users\salma\android-sdk" /M
setx ANDROID_SDK_ROOT "C:\Users\salma\android-sdk" /M
setx PATH "%PATH%;C:\Users\salma\android-sdk\cmdline-tools\latest\bin;C:\Users\salma\android-sdk\platform-tools;C:\Users\salma\android-sdk\build-tools\33.0.2" /M

echo.
echo Installing Android SDK packages...
echo y | C:\Users\salma\android-sdk\cmdline-tools\latest\bin\sdkmanager.bat "platform-tools" "platforms;android-34" "build-tools;33.0.2"

echo.
echo Accepting licenses...
echo y | C:\Users\salma\android-sdk\cmdline-tools\latest\bin\sdkmanager.bat --licenses

echo.
echo Android SDK installation completed!
echo.
echo Please restart Command Prompt and then run:
echo cd C:\Users\salma\paycrypt-mobile-app\apps\mobile
echo flutter build apk --release

pause

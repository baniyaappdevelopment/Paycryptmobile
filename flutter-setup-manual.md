# Flutter Installation & APK Build - Windows Manual Guide

## 🚀 Quick Setup (Recommended)

### Step 1: Run the Automated Script
1. Double-click on `flutter-install-windows.bat`
2. Follow the on-screen instructions
3. The script will:
   - Install Flutter SDK to C:\flutter
   - Add Flutter to PATH
   - Build the PayCrypt APK automatically

---

## 📋 Manual Installation Steps

### Step 1: Download Flutter SDK
1. Go to [Flutter Official Site](https://flutter.dev/docs/get-started/install/windows)
2. Download Flutter SDK (zip file)
3. Extract to `C:\flutter`

### Step 2: Add Flutter to PATH
1. Press `Windows Key + R`, type `sysdm.cpl`, press Enter
2. Go to "Advanced" → "Environment Variables"
3. Under "System variables", find "Path"
4. Click "Edit" → "New"
5. Add `C:\flutter\bin`
6. Click OK on all windows

### Step 3: Verify Installation
Open Command Prompt and run:
```cmd
flutter --version
```

### Step 4: Setup Android Development
1. Install Android Studio from [developer.android.com](https://developer.android.com/studio)
2. Open Android Studio
3. Go to "File" → "Settings" → "Appearance & Behavior" → "System Settings" → "Android SDK"
4. Note the Android SDK path
5. Add Android SDK to PATH (similar to Step 2)

### Step 5: Accept Android Licenses
```cmd
flutter doctor --android-licenses
```

### Step 6: Check Flutter Doctor
```cmd
flutter doctor
```

---

## 🔨 Build APK Commands

### Navigate to Mobile App Directory
```cmd
cd C:\Users\salma\paycrypt-mobile-app\apps\mobile
```

### Install Dependencies
```cmd
flutter pub get
```

### Clean Previous Builds
```cmd
flutter clean
```

### Build Release APK
```cmd
flutter build apk --release
```

### Find Your APK
The APK will be located at:
```
C:\Users\salma\paycrypt-mobile-app\apps\mobile\build\app\outputs\flutter-apk\app-release.apk
```

---

## 📱 Install APK on Android Device

### Method 1: Direct Installation
1. Copy the APK file to your Android device
2. On your device, go to Settings → Security
3. Enable "Unknown sources" or "Install unknown apps"
4. Tap on the APK file to install

### Method 2: Using ADB (if you have Android SDK)
```cmd
adb install build\app\outputs\flutter-apk\app-release.apk
```

---

## 🧪 Common Issues & Solutions

### Issue: "flutter command not found"
**Solution:**
1. Make sure Flutter is added to PATH
2. Restart Command Prompt
3. Try running `C:\flutter\bin\flutter --version`

### Issue: Android license not accepted
**Solution:**
```cmd
flutter doctor --android-licenses
```

### Issue: Build fails with "Could not determine dependencies"
**Solution:**
```cmd
flutter clean
flutter pub cache repair
flutter pub get
```

### Issue: APK installation blocked
**Solution:**
1. Enable "Unknown sources" in Android settings
2. Or use "Install from USB storage" option

---

## 🎯 Quick Commands Summary

```cmd
# Navigate to project
cd C:\Users\salma\paycrypt-mobile-app\apps\mobile

# Get dependencies
flutter pub get

# Build APK
flutter build apk --release

# Find APK location
dir build\app\outputs\flutter-apk\*.apk

# Install with ADB (optional)
adb install build\app\outputs\flutter-apk\app-release.apk
```

---

## ✅ Success Indicators

You'll know everything worked when you see:
1. ✅ Flutter version displayed
2. ✅ "Doctor found issues in 0 categories"
3. ✅ "Built build\app\outputs\flutter-apk\app-release.apk"
4. ✅ APK file size displayed (usually 15-30 MB)
5. ✅ APK copied to desktop with timestamp

Your PayCrypt mobile app is now ready for testing! 🎉

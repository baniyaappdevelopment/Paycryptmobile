# 🚀 Flutter Installation & APK Build Guide

## ⚠️ Current Issue
The automated script requires administrator privileges to install Flutter to C:\ drive. Here are the working solutions:

---

## 🎯 Solution 1: Manual Flutter Installation (Recommended)

### Step 1: Download Flutter SDK
1. Open your web browser
2. Go to: https://flutter.dev/docs/get-started/install/windows
3. Click "Download Flutter SDK" (Windows version)
4. Save the zip file to your Downloads folder

### Step 2: Extract Flutter
1. Right-click the downloaded zip file
2. Select "Extract All..."
3. Extract to: `C:\flutter`
4. Click "Extract"

### Step 3: Add Flutter to PATH
1. Press `Windows Key + R`
2. Type `sysdm.cpl` and press Enter
3. Click "Environment Variables..."
4. Under "System variables", find "Path"
5. Click "Edit..."
6. Click "New"
7. Add: `C:\flutter\bin`
8. Click OK on all windows

### Step 4: Restart Command Prompt
1. Close all Command Prompt windows
2. Open a new Command Prompt

### Step 5: Verify Installation
```cmd
flutter --version
```

---

## 🎯 Solution 2: Install Flutter in User Directory (No Admin Required)

### Step 1: Create Flutter Directory
```cmd
mkdir C:\Users\salma\flutter
```

### Step 2: Download and Extract
1. Download Flutter SDK zip file
2. Extract to: `C:\Users\salma\flutter`

### Step 3: Add to User PATH
1. Press `Windows Key + R`
2. Type `sysdm.cpl` and press Enter
3. Click "Environment Variables..."
4. Under "User variables for salma", find "Path"
5. Click "Edit..."
6. Click "New"
7. Add: `C:\Users\salma\flutter\bin`
8. Click OK on all windows

### Step 4: Restart Command Prompt and Test
```cmd
flutter --version
```

---

## 🔨 Build APK After Flutter is Installed

### Navigate to Mobile App
```cmd
cd C:\Users\salma\paycrypt-mobile-app\apps\mobile
```

### Install Dependencies
```cmd
flutter pub get
```

### Build Release APK
```cmd
flutter build apk --release
```

### Find Your APK
The APK will be at:
```
C:\Users\salma\paycrypt-mobile-app\apps\mobile\build\app\outputs\flutter-apk\app-release.apk
```

---

## 📱 Install APK on Android Device

### Method 1: Direct Installation
1. Copy the APK file to your Android phone
2. On your phone: Settings → Security → Enable "Unknown sources"
3. Tap the APK file to install

### Method 2: Using ADB
If you have Android SDK installed:
```cmd
adb install build\app\outputs\flutter-apk\app-release.apk
```

---

## 🔧 Troubleshooting

### Issue: "flutter command not found"
**Solution:** Make sure you added Flutter to PATH and restarted Command Prompt

### Issue: "Access denied"
**Solution:** Run Command Prompt as administrator or install in user directory

### Issue: "Android license not accepted"
**Solution:**
```cmd
flutter doctor --android-licenses
```

### Issue: Build fails
**Solution:**
```cmd
flutter clean
flutter pub get
flutter build apk --release
```

---

## ✅ Success Checklist

- [ ] Flutter installed and `flutter --version` works
- [ ] Android SDK installed (for building APKs)
- [ ] `flutter doctor` shows no critical issues
- [ ] APK built successfully
- [ ] APK installed on Android device
- [ ] App opens and works correctly

---

## 🎉 Once Complete

Your PayCrypt mobile app will be ready with:
- ✅ Modern glassmorphism UI
- ✅ Real-time transaction updates
- ✅ Customer support chat
- ✅ Analytics dashboard
- ✅ Wallet QR codes
- ✅ Push notifications

Let me know when you've successfully installed Flutter and I'll help you build the APK!

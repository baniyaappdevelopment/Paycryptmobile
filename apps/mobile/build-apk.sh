#!/bin/bash

# Flutter APK Build Script for Paycrypt Mobile App

echo "🔨 Building Paycrypt Mobile APK..."

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
APP_NAME="PayCrypt"
BUILD_DIR="build"
APK_OUTPUT_DIR="$BUILD_DIR/app/outputs/flutter-apk"

echo -e "${BLUE}Step 1: Checking Flutter installation...${NC}"

# Check if Flutter is installed
if ! command -v flutter &> /dev/null; then
    echo -e "${RED}❌ Flutter is not installed or not in PATH${NC}"
    echo "Please install Flutter first: https://flutter.dev/docs/get-started/install"
    exit 1
fi

echo -e "${GREEN}✅ Flutter found: $(flutter --version | head -1)${NC}"

echo -e "${BLUE}Step 2: Navigating to mobile app directory...${NC}"
cd apps/mobile || {
    echo -e "${RED}❌ Could not navigate to apps/mobile directory${NC}"
    exit 1
}

echo -e "${BLUE}Step 3: Getting Flutter dependencies...${NC}"
flutter pub get

if [ $? -ne 0 ]; then
    echo -e "${RED}❌ Failed to get Flutter dependencies${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Dependencies installed successfully${NC}"

echo -e "${BLUE}Step 4: Checking for missing dependencies...${NC}"
flutter doctor

echo -e "${BLUE}Step 5: Cleaning previous builds...${NC}"
flutter clean

echo -e "${BLUE}Step 6: Building APK in release mode...${NC}"

# Build APK
flutter build apk --release --verbose

if [ $? -ne 0 ]; then
    echo -e "${RED}❌ APK build failed${NC}"
    echo "Please check the error messages above and fix any issues"
    exit 1
fi

echo -e "${GREEN}✅ APK build completed successfully!${NC}"

# Find the APK file
APK_PATH=$(find $APK_OUTPUT_DIR -name "app-release.apk" | head -1)

if [ -z "$APK_PATH" ]; then
    echo -e "${YELLOW}⚠️  APK file not found in expected location${NC}"
    echo "Searching for APK file..."
    find . -name "*.apk" -type f
    exit 1
fi

echo -e "${GREEN}🎉 APK built successfully!${NC}"
echo -e "${BLUE}📱 APK Location: $APK_PATH${NC}"

# Get file size
APK_SIZE=$(du -h "$APK_PATH" | cut -f1)
echo -e "${BLUE}📊 APK Size: $APK_SIZE${NC}"

# Create a copy with timestamp
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
APK_COPY_NAME="${APP_NAME}_${TIMESTAMP}.apk"
cp "$APK_PATH" "$APK_COPY_NAME"

echo -e "${GREEN}📋 APK copied as: $APK_COPY_NAME${NC}"

echo -e "${BLUE}Step 7: Generating build information...${NC}"
cat > build-info.txt << EOF
PayCrypt Mobile App - Build Information
========================================
Build Date: $(date)
Flutter Version: $(flutter --version | head -1)
APK File: $APK_PATH
APK Size: $APK_SIZE
Copy Name: $APK_COPY_NAME
Build Type: Release
Target Platform: Android
EOF

echo -e "${GREEN}✅ Build information saved to build-info.txt${NC}"

echo -e "${YELLOW}📝 Next steps:${NC}"
echo "1. Install the APK on an Android device or emulator"
echo "2. Test all features thoroughly"
echo "3. Upload to app store if ready for distribution"
echo -e "${BLUE}🔗 To install: adb install $APK_PATH${NC}"

echo -e "${GREEN}🎉 Build process completed successfully!${NC}"

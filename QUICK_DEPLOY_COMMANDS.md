# ⚡ Quick Deployment Commands

## 🖥️ Admin Panel to Vercel

```bash
# Navigate to admin panel
cd apps/admin

# Install dependencies
npm install

# Deploy to Vercel
vercel --prod

# Set environment variables in Vercel dashboard:
# NEXT_PUBLIC_SUPABASE_URL=your-supabase-url
# NEXT_PUBLIC_SUPABASE_ANON_KEY=your-anon-key  
# NEXT_PUBLIC_API_URL=https://your-backend-url.com
```

## ⚡ Backend API to AWS EC2

```bash
# Connect to EC2 instance
ssh -i your-key.pem ec2-user@your-ec2-ip

# Setup server (run once)
curl -fsSL https://rpm.nodesource.com/setup_18.x | sudo bash -
sudo yum install -y nodejs docker git
sudo systemctl start docker
sudo systemctl enable docker
sudo usermod -a -G docker ec2-user

# Deploy application
git clone https://github.com/your-username/paycrypt-mobile-app.git
cd paycrypt-mobile-app/services/api
npm install
cp .env.production.example .env.production
# Edit .env.production with your values
docker-compose -f docker-compose.prod.yml up -d
```

## 📱 Flutter APK Build

```bash
# Install Flutter (Linux example)
wget https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.19.6-stable.tar.xz
tar xf flutter_linux_3.19.6-stable.tar.xz
echo 'export PATH="$PATH:$PWD/flutter/bin"' >> ~/.bashrc
source ~/.bashrc

# Build APK
cd apps/mobile
flutter pub get
flutter build apk --release

# Find APK
find build/app/outputs/flutter-apk -name "*.apk"

# Install on device
adb install build/app/outputs/flutter-apk/app-release.apk
```

## 🔧 Windows Flutter Setup

```powersShell
# Download Flutter from flutter.dev
# Extract to C:\flutter
# Add to PATH: C:\flutter\bin

# Verify installation
flutter doctor

# Build APK
cd apps\mobile
flutter pub get
flutter build apk --release

# APK location: build\app\outputs\flutter-apk\app-release.apk
```

## 🧪 Test Deployments

```bash
# Test backend health
curl https://your-ec2-domain.com:4500/health

# Test admin panel
# Visit: https://your-vercel-app.vercel.app

# Test mobile app
# Install APK and test all features
```

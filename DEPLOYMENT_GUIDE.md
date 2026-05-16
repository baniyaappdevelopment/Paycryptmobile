# 🚀 Paycrypt Application Deployment Guide

This guide will help you deploy the complete Paycrypt application:
- Admin Panel (Next.js) → Vercel
- Backend API (Node.js) → AWS EC2
- Mobile App (Flutter) → APK Build

## 📋 Prerequisites

### For All Deployments:
- Git installed and configured
- Node.js 18+ installed
- AWS account with EC2 access
- Vercel account
- Supabase project created

### For Mobile App Build:
- Flutter SDK installed
- Android Studio or Android SDK
- Physical Android device or emulator

---

## 🖥️ Step 1: Deploy Admin Panel to Vercel

### 1.1 Prepare Environment Variables
Create a `.env.local` file in `apps/admin/`:

```bash
NEXT_PUBLIC_SUPABASE_URL=your-supabase-project-url
NEXT_PUBLIC_SUPABASE_ANON_KEY=your-supabase-anon-key
NEXT_PUBLIC_API_URL=https://your-backend-api-url.com
```

### 1.2 Install Vercel CLI
```bash
npm install -g vercel
```

### 1.3 Deploy to Vercel
```bash
cd apps/admin
vercel login
vercel --prod
```

### 1.4 Configure Environment Variables in Vercel Dashboard
1. Go to your Vercel project dashboard
2. Navigate to Settings → Environment Variables
3. Add all the required environment variables
4. Redeploy if needed

---

## ⚡ Step 2: Deploy Backend API to AWS EC2

### 2.1 Setup EC2 Instance
1. Launch EC2 instance (t2.micro or larger)
2. Choose Amazon Linux 2 AMI
3. Configure security groups for ports 80, 443, 4500
4. Create or use existing key pair

### 2.2 Connect to EC2 and Setup
```bash
ssh -i your-key.pem ec2-user@your-ec2-ip-address

# Update system
sudo yum update -y

# Install Node.js
curl -fsSL https://rpm.nodesource.com/setup_18.x | sudo bash -
sudo yum install -y nodejs

# Install Docker
sudo yum install -y docker
sudo systemctl start docker
sudo systemctl enable docker
sudo usermod -a -G docker ec2-user

# Install Git
sudo yum install -y git

# Log out and log back in for Docker permissions
exit
```

### 2.3 Deploy Application
```bash
ssh -i your-key.pem ec2-user@your-ec2-ip-address

# Clone repository
git clone https://github.com/your-username/paycrypt-mobile-app.git
cd paycrypt-mobile-app/services/api

# Install dependencies
npm install

# Create production environment file
cp .env.production.example .env.production
# Edit .env.production with your actual values

# Build and run with Docker
docker-compose -f docker-compose.prod.yml up -d
```

### 2.4 Setup SSL Certificate
```bash
# Install certbot for SSL
sudo yum install -y certbot python3-certbot-nginx

# Get SSL certificate
sudo certbot --nginx -d your-domain.com

# Auto-renew SSL
echo "0 12 * * * /usr/bin/certbot renew --quiet" | sudo crontab -
```

---

## 📱 Step 3: Build Flutter Mobile APK

### 3.1 Install Flutter
```bash
# Download Flutter SDK
wget https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.19.6-stable.tar.xz

# Extract Flutter
tar xf flutter_linux_3.19.6-stable.tar.xz

# Add to PATH
echo 'export PATH="$PATH:/path/to/flutter/bin"' >> ~/.bashrc
source ~/.bashrc

# Check Flutter installation
flutter doctor
```

### 3.2 Setup Android Development Environment
```bash
# Install Android Studio or Android SDK
# Accept licenses
flutter doctor --android-licenses

# Setup physical device or emulator
flutter devices
```

### 3.3 Build APK
```bash
cd apps/mobile

# Get dependencies
flutter pub get

# Clean previous builds
flutter clean

# Build release APK
flutter build apk --release

# Find APK file
find build/app/outputs/flutter-apk -name "*.apk"
```

### 3.4 Install and Test APK
```bash
# Install on connected device
adb install build/app/outputs/flutter-apk/app-release.apk

# Or copy APK to device and install manually
```

---

## 🔧 Step 4: Configure Production Environment

### 4.1 Update Mobile App Configuration
In `apps/mobile/lib/main.dart`, update:
```dart
await Supabase.initialize(
  url: 'https://your-project.supabase.co',
  anonKey: 'your-anon-key',
);
```

### 4.2 Update Admin Panel API URL
In Vercel environment variables:
```
NEXT_PUBLIC_API_URL=https://your-ec2-domain.com:4500
```

### 4.3 Update Backend Environment Variables
In EC2 `.env.production`:
```bash
NODE_ENV=production
PORT=4500
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_SERVICE_ROLE=your-service-role-key
ADMIN_TOKEN=your-secure-admin-token
TRUST_WALLET_ADDRESS=your-trust-wallet-address
TRUST_WALLET_SEND_LINK=your-trust-wallet-link
```

---

## 🧪 Step 5: Test Deployment

### 5.1 Test Backend API
```bash
curl https://your-ec2-domain.com:4500/health
```

### 5.2 Test Admin Panel
Visit: `https://your-vercel-app.vercel.app`

### 5.3 Test Mobile App
1. Install APK on Android device
2. Test all features:
   - Login/Registration
   - Transaction submission
   - Real-time updates
   - Push notifications
   - Customer support

---

## 📊 Step 6: Monitor and Maintain

### 6.1 Monitor EC2 Instance
```bash
# Check application logs
docker-compose -f docker-compose.prod.yml logs -f

# Monitor system resources
htop
docker stats
```

### 6.2 Monitor Vercel Deployment
- Check Vercel dashboard for build logs
- Monitor analytics and performance
- Set up alerts for errors

### 6.3 Database Monitoring
- Monitor Supabase dashboard
- Check query performance
- Set up backups

---

## 🚨 Troubleshooting

### Common Issues:

1. **Flutter not found**: Add Flutter to PATH or restart terminal
2. **Docker permission denied**: Add user to docker group and re-login
3. **Vercel build fails**: Check environment variables and dependencies
4. **API connection failed**: Check firewall rules and SSL certificates
5. **APK installation fails**: Enable unknown sources in Android settings

### Debug Commands:
```bash
# Flutter debugging
flutter doctor -v
flutter logs

# Docker debugging
docker-compose logs api
docker inspect container_name

# Network debugging
curl -I https://your-domain.com
ping your-ec2-ip-address
```

---

## 🎉 Deployment Complete!

Once all steps are completed, you'll have:
- ✅ Admin Panel running on Vercel
- ✅ Backend API running on AWS EC2
- ✅ Mobile APK ready for distribution

Your Paycrypt application is now fully deployed and ready for production use!

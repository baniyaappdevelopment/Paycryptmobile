#!/bin/bash

# AWS EC2 Deployment Script for Paycrypt Backend API

echo "🚀 Starting AWS EC2 Deployment for Paycrypt Backend..."

# Configuration
EC2_USER="ec2-user"
EC2_HOST="your-ec2-ip-address"
APP_NAME="paycrypt-api"
APP_DIR="/home/$EC2_USER/$APP_NAME"
REPO_URL="https://github.com/your-username/paycrypt-mobile-app.git"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}Step 1: Connecting to EC2 instance...${NC}"

# SSH into EC2 and setup
ssh $EC2_USER@$EC2_HOST << 'EOF'
    echo "📦 Updating system packages..."
    sudo yum update -y

    echo "🔧 Installing Node.js and npm..."
    curl -fsSL https://rpm.nodesource.com/setup_18.x | sudo bash -
    sudo yum install -y nodejs

    echo "🐳 Installing Docker..."
    sudo yum install -y docker
    sudo systemctl start docker
    sudo systemctl enable docker
    sudo usermod -a -G docker ec2-user

    echo "📥 Installing Git..."
    sudo yum install -y git

    echo "📁 Creating application directory..."
    mkdir -p $APP_NAME
    cd $APP_NAME

    echo "📥 Cloning repository..."
    git clone $REPO_URL .

    echo "📦 Installing dependencies..."
    cd services/api
    npm install

    echo "🔧 Building the application..."
    npm run build

    echo "🐳 Building Docker image..."
    docker build -t paycrypt-api .

    echo "🚀 Starting the application with Docker Compose..."
    docker-compose -f docker-compose.prod.yml up -d

    echo "✅ Deployment completed!"
    echo "🔍 Checking application status..."
    docker-compose -f docker-compose.prod.yml ps

    echo "📊 Viewing application logs..."
    docker-compose -f docker-compose.prod.yml logs -f
EOF

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ AWS EC2 Deployment completed successfully!${NC}"
    echo -e "${YELLOW}📝 Next steps:${NC}"
    echo "1. Configure environment variables on EC2 instance"
    echo "2. Set up SSL certificates for HTTPS"
    echo "3. Configure firewall rules for ports 80, 443, 4500"
    echo "4. Update DNS to point to EC2 instance"
    echo -e "${GREEN}🌐 Your API should be available at: http://$EC2_HOST:4500${NC}"
else
    echo -e "${RED}❌ Deployment failed! Please check the logs above.${NC}"
    exit 1
fi

#!/bin/bash

# AIezzy - Google Cloud Run Deployment Script
# This script helps you deploy your application to Google Cloud Run

set -e  # Exit on error

echo "🚀 AIezzy - Google Cloud Run Deployment"
echo "========================================"
echo ""

# Configuration
PROJECT_ID="aiezzy-prod"
SERVICE_NAME="aiezzy"
REGION="us-central1"

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Check if gcloud is installed
if ! command -v gcloud &> /dev/null; then
    echo -e "${RED}Error: gcloud CLI is not installed${NC}"
    echo "Please install it from: https://cloud.google.com/sdk/docs/install"
    exit 1
fi

echo -e "${GREEN}✓ gcloud CLI found${NC}"

# Check if env.yaml exists
if [ ! -f "env.yaml" ]; then
    echo -e "${YELLOW}⚠ Warning: env.yaml not found${NC}"
    echo "Creating template env.yaml file..."
    cat > env.yaml << EOF
GOOGLE_API_KEY: "your_google_api_key"
FAL_KEY: "your_fal_api_key"
TAVILY_API_KEY: "your_tavily_api_key"
DATABASE_URL: "your_database_url"
SECRET_KEY: "$(python -c 'import secrets; print(secrets.token_hex(32))' 2>/dev/null || echo 'generate_a_secure_secret_key')"
RAILWAY_ENVIRONMENT: "production"
EOF
    echo -e "${YELLOW}✓ Template env.yaml created. Please update it with your actual values.${NC}"
    echo "Press Enter to continue or Ctrl+C to exit and update env.yaml first..."
    read
fi

# Ask user for project ID
echo ""
echo "Current project: $PROJECT_ID"
read -p "Use this project ID? (y/n): " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    read -p "Enter your Google Cloud Project ID: " PROJECT_ID
fi

# Set project
echo ""
echo "Setting project to: $PROJECT_ID"
gcloud config set project $PROJECT_ID

# Enable required APIs
echo ""
echo "Enabling required Google Cloud APIs..."
gcloud services enable cloudbuild.googleapis.com
gcloud services enable run.googleapis.com
gcloud services enable containerregistry.googleapis.com
echo -e "${GREEN}✓ APIs enabled${NC}"

# Deploy
echo ""
echo "Deploying to Cloud Run..."
echo "Region: $REGION"
echo "Service: $SERVICE_NAME"
echo ""

gcloud run deploy $SERVICE_NAME \
  --source . \
  --region $REGION \
  --allow-unauthenticated \
  --memory 2Gi \
  --cpu 2 \
  --timeout 1800 \
  --max-instances 10 \
  --min-instances 0 \
  --env-vars-file env.yaml

# Get service URL
SERVICE_URL=$(gcloud run services describe $SERVICE_NAME --region $REGION --format="value(status.url)")

echo ""
echo -e "${GREEN}✅ Deployment successful!${NC}"
echo ""
echo "Your application is now live at:"
echo -e "${GREEN}$SERVICE_URL${NC}"
echo ""
echo "Next steps:"
echo "1. Test your application at the URL above"
echo "2. Set up custom domain (aiezzy.com) using:"
echo "   gcloud run domain-mappings create --service $SERVICE_NAME --domain aiezzy.com --region $REGION"
echo "3. View logs using:"
echo "   gcloud run services logs read $SERVICE_NAME --region $REGION --limit 50"
echo ""
echo "For more information, see DEPLOYMENT_GOOGLE_CLOUD.md"

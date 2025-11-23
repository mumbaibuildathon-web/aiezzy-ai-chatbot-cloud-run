@echo off
REM AIezzy - Google Cloud Run Deployment Script (Windows)
REM This script helps you deploy your application to Google Cloud Run

echo.
echo ================================
echo AIezzy - Google Cloud Deployment
echo ================================
echo.

REM Configuration
set PROJECT_ID=aiezzy-prod
set SERVICE_NAME=aiezzy
set REGION=us-central1

REM Check if gcloud is installed
where gcloud >nul 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo Error: gcloud CLI is not installed
    echo Please install it from: https://cloud.google.com/sdk/docs/install
    pause
    exit /b 1
)

echo [OK] gcloud CLI found
echo.

REM Check if env.yaml exists
if not exist "env.yaml" (
    echo [WARNING] env.yaml not found
    echo Creating template env.yaml file...
    (
        echo GOOGLE_API_KEY: "your_google_api_key"
        echo FAL_KEY: "your_fal_api_key"
        echo TAVILY_API_KEY: "your_tavily_api_key"
        echo DATABASE_URL: "your_database_url"
        echo SECRET_KEY: "generate_a_secure_secret_key"
        echo RAILWAY_ENVIRONMENT: "production"
    ) > env.yaml
    echo [OK] Template env.yaml created
    echo Please update env.yaml with your actual values before continuing.
    echo.
    pause
)

REM Ask user for project ID
echo Current project: %PROJECT_ID%
set /p USE_PROJECT="Use this project ID? (y/n): "
if /i not "%USE_PROJECT%"=="y" (
    set /p PROJECT_ID="Enter your Google Cloud Project ID: "
)

REM Set project
echo.
echo Setting project to: %PROJECT_ID%
gcloud config set project %PROJECT_ID%

REM Enable required APIs
echo.
echo Enabling required Google Cloud APIs...
gcloud services enable cloudbuild.googleapis.com
gcloud services enable run.googleapis.com
gcloud services enable containerregistry.googleapis.com
echo [OK] APIs enabled
echo.

REM Deploy
echo.
echo Deploying to Cloud Run...
echo Region: %REGION%
echo Service: %SERVICE_NAME%
echo.
echo This may take several minutes...
echo.

gcloud run deploy %SERVICE_NAME% ^
  --source . ^
  --region %REGION% ^
  --allow-unauthenticated ^
  --memory 2Gi ^
  --cpu 2 ^
  --timeout 1800 ^
  --max-instances 10 ^
  --min-instances 0 ^
  --env-vars-file env.yaml

if %ERRORLEVEL% NEQ 0 (
    echo.
    echo [ERROR] Deployment failed
    echo Check the error messages above for details
    pause
    exit /b 1
)

REM Get service URL
echo.
echo Getting service URL...
for /f "delims=" %%i in ('gcloud run services describe %SERVICE_NAME% --region %REGION% --format="value(status.url)"') do set SERVICE_URL=%%i

echo.
echo ========================================
echo [SUCCESS] Deployment successful!
echo ========================================
echo.
echo Your application is now live at:
echo %SERVICE_URL%
echo.
echo Next steps:
echo 1. Test your application at the URL above
echo 2. Set up custom domain (aiezzy.com):
echo    gcloud run domain-mappings create --service %SERVICE_NAME% --domain aiezzy.com --region %REGION%
echo 3. View logs:
echo    gcloud run services logs read %SERVICE_NAME% --region %REGION% --limit 50
echo.
echo For more information, see DEPLOYMENT_GOOGLE_CLOUD.md
echo.
pause

# AIezzy - Google Cloud Run Deployment Guide

This guide will help you migrate your AIezzy application from Railway to Google Cloud Run.

## Prerequisites

1. **Google Cloud Account**: Sign up at https://cloud.google.com
2. **Google Cloud SDK**: Install from https://cloud.google.com/sdk/docs/install
3. **Docker** (optional, for local testing): https://www.docker.com/get-started

## Step 1: Set Up Google Cloud Project

1. **Create a new Google Cloud Project**:
   ```bash
   gcloud projects create aiezzy-prod --name="AIezzy Production"
   gcloud config set project aiezzy-prod
   ```

2. **Enable required APIs**:
   ```bash
   gcloud services enable cloudbuild.googleapis.com
   gcloud services enable run.googleapis.com
   gcloud services enable containerregistry.googleapis.com
   gcloud services enable sqladmin.googleapis.com
   ```

3. **Set up billing** (required for Cloud Run):
   - Go to https://console.cloud.google.com/billing
   - Link your project to a billing account

## Step 2: Set Up PostgreSQL Database (Cloud SQL)

Your app uses PostgreSQL. You have two options:

### Option A: Use Existing Railway Database (Quick Migration)
Keep your Railway PostgreSQL database temporarily and update the connection string:

1. Get your Railway PostgreSQL connection string
2. Add it as an environment variable (see Step 4)

### Option B: Migrate to Cloud SQL (Recommended for Production)

1. **Create Cloud SQL PostgreSQL instance**:
   ```bash
   gcloud sql instances create aiezzy-db \
     --database-version=POSTGRES_15 \
     --tier=db-f1-micro \
     --region=us-central1 \
     --root-password=YOUR_SECURE_PASSWORD
   ```

2. **Create database**:
   ```bash
   gcloud sql databases create aiezzy --instance=aiezzy-db
   ```

3. **Create user**:
   ```bash
   gcloud sql users create aiezzy_user \
     --instance=aiezzy-db \
     --password=YOUR_SECURE_USER_PASSWORD
   ```

4. **Get connection name**:
   ```bash
   gcloud sql instances describe aiezzy-db --format="value(connectionName)"
   ```
   Save this connection name for later.

## Step 3: Set Up Persistent Storage (Cloud Storage)

Cloud Run is stateless, so we need Cloud Storage for persistent files:

1. **Create storage buckets**:
   ```bash
   gsutil mb -l us-central1 gs://aiezzy-uploads
   gsutil mb -l us-central1 gs://aiezzy-assets
   gsutil mb -l us-central1 gs://aiezzy-videos
   gsutil mb -l us-central1 gs://aiezzy-documents
   gsutil mb -l us-central1 gs://aiezzy-conversations
   ```

2. **Set up CORS for file serving** (create cors.json):
   ```json
   [
     {
       "origin": ["*"],
       "method": ["GET", "HEAD"],
       "maxAgeSeconds": 3600
     }
   ]
   ```

3. **Apply CORS settings**:
   ```bash
   gsutil cors set cors.json gs://aiezzy-uploads
   gsutil cors set cors.json gs://aiezzy-assets
   gsutil cors set cors.json gs://aiezzy-videos
   gsutil cors set cors.json gs://aiezzy-documents
   ```

4. **Make buckets publicly readable** (for serving media):
   ```bash
   gsutil iam ch allUsers:objectViewer gs://aiezzy-uploads
   gsutil iam ch allUsers:objectViewer gs://aiezzy-assets
   gsutil iam ch allUsers:objectViewer gs://aiezzy-videos
   gsutil iam ch allUsers:objectViewer gs://aiezzy-documents
   ```

## Step 4: Configure Environment Variables

Create a file called `env.yaml` with your environment variables:

```yaml
GOOGLE_API_KEY: "your_google_api_key"
FAL_KEY: "your_fal_api_key"
TAVILY_API_KEY: "your_tavily_api_key"
DATABASE_URL: "postgresql://user:password@/cloudsql/PROJECT_ID:REGION:INSTANCE_NAME/aiezzy"
SECRET_KEY: "your_flask_secret_key_generate_new_one"
RAILWAY_ENVIRONMENT: "production"
```

**Important Notes**:
- For Cloud SQL, use the special connection format shown above
- Generate a new SECRET_KEY: `python -c "import secrets; print(secrets.token_hex(32))"`
- Keep this file secure and add it to `.gitignore`

## Step 5: Deploy to Cloud Run

### Method A: Manual Deployment (Quick Start)

1. **Build and deploy in one command**:
   ```bash
   gcloud run deploy aiezzy \
     --source . \
     --region us-central1 \
     --allow-unauthenticated \
     --memory 2Gi \
     --cpu 2 \
     --timeout 1800 \
     --max-instances 10 \
     --min-instances 0 \
     --env-vars-file env.yaml
   ```

2. **If using Cloud SQL, add Cloud SQL connection**:
   ```bash
   gcloud run services update aiezzy \
     --region us-central1 \
     --add-cloudsql-instances PROJECT_ID:REGION:INSTANCE_NAME
   ```

### Method B: Using Cloud Build (Automated)

This uses the `cloudbuild.yaml` file for CI/CD:

1. **Connect to GitHub** (optional, for auto-deploy):
   - Go to https://console.cloud.google.com/cloud-build/triggers
   - Click "Connect Repository"
   - Follow instructions to connect your GitHub repo
   - Create trigger on push to main branch

2. **Manual build and deploy**:
   ```bash
   gcloud builds submit --config cloudbuild.yaml
   ```

## Step 6: Custom Domain Setup (aiezzy.com)

1. **Map your custom domain**:
   ```bash
   gcloud run domain-mappings create \
     --service aiezzy \
     --domain aiezzy.com \
     --region us-central1
   ```

2. **Update DNS records**:
   - The command above will show DNS records to add
   - Go to your domain registrar (GoDaddy)
   - Add the provided DNS records (usually CNAME or A records)
   - Wait for DNS propagation (can take up to 48 hours)

3. **Verify SSL certificate**:
   ```bash
   gcloud run domain-mappings describe \
     --domain aiezzy.com \
     --region us-central1
   ```

## Step 7: Update Application Code for Cloud Storage (Optional)

If you want to use Cloud Storage instead of local file system, you'll need to update `web_app.py` to use Google Cloud Storage SDK. This is optional for now.

## Step 8: Test Your Deployment

1. **Get your Cloud Run URL**:
   ```bash
   gcloud run services describe aiezzy --region us-central1 --format="value(status.url)"
   ```

2. **Visit the URL** and test all functionality:
   - Image upload and analysis
   - Image generation
   - Video generation
   - Multi-image fusion
   - Conversation management

## Step 9: Monitoring and Logs

1. **View logs**:
   ```bash
   gcloud run services logs read aiezzy --region us-central1 --limit 50
   ```

2. **View real-time logs**:
   ```bash
   gcloud run services logs tail aiezzy --region us-central1
   ```

3. **Set up monitoring** (optional):
   - Go to https://console.cloud.google.com/monitoring
   - Create alerts for errors, latency, and resource usage

## Cost Optimization Tips

1. **Use free tier**: Cloud Run offers 2 million requests/month free
2. **Set min-instances to 0**: Scales to zero when not in use
3. **Adjust memory/CPU**: Start with 2Gi/2CPU, reduce if not needed
4. **Monitor usage**: Check billing dashboard regularly
5. **Use Cloud Storage lifecycle policies**: Auto-delete old files

## Comparison: Railway vs Google Cloud Run

| Feature | Railway | Google Cloud Run |
|---------|---------|------------------|
| Free Tier | $5 credit/month | 2M requests/month free |
| Scaling | Limited | Unlimited (up to max-instances) |
| Cold Starts | Rare | Common (with min-instances=0) |
| Database | Included | Cloud SQL (separate service) |
| Storage | Persistent volumes | Cloud Storage (separate) |
| Price (estimated) | $5-20/month | $0-30/month (depends on usage) |
| Deployment | Git push | gcloud CLI or Cloud Build |

## Troubleshooting

### Build Fails
- Check `gcloud builds log --region=us-central1` for errors
- Ensure all dependencies in `requirements.txt` are compatible
- Check system dependencies in Dockerfile

### Database Connection Issues
- Verify Cloud SQL instance is running
- Check connection string format
- Ensure Cloud SQL connector is added to service

### File Upload Issues
- Verify storage buckets exist and are accessible
- Check CORS settings
- Verify IAM permissions

### Timeout Issues
- Increase timeout: `--timeout 1800` (max 1 hour)
- Check worker configuration in gunicorn command

## Rollback to Railway

If you need to rollback to Railway:
1. Keep Railway deployment running during migration
2. Update DNS back to Railway if needed
3. Your Railway database will still have all data

## Support Resources

- **Cloud Run Documentation**: https://cloud.google.com/run/docs
- **Cloud SQL Documentation**: https://cloud.google.com/sql/docs
- **Cloud Storage Documentation**: https://cloud.google.com/storage/docs
- **Google Cloud Support**: https://cloud.google.com/support

## Next Steps

1. ✅ Deploy to Cloud Run using Method A
2. ✅ Test all functionality
3. ✅ Set up custom domain
4. ✅ Migrate database to Cloud SQL (if not using Railway DB)
5. ✅ Set up automated deployments with Cloud Build
6. ✅ Configure monitoring and alerts
7. ✅ Optimize costs based on usage

---

**Need Help?** Check the troubleshooting section or refer to Google Cloud documentation.

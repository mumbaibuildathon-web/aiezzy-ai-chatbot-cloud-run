# AIezzy - Google Cloud Run Quick Reference

## Quick Deployment (5 Minutes)

```bash
# 1. Install Google Cloud SDK (if not installed)
# Download from: https://cloud.google.com/sdk/docs/install

# 2. Login and set project
gcloud auth login
gcloud config set project YOUR_PROJECT_ID

# 3. Create env.yaml with your API keys
# See DEPLOYMENT_GOOGLE_CLOUD.md for template

# 4. Deploy (automated script)
./deploy-gcloud.sh        # Linux/Mac
deploy-gcloud.bat         # Windows

# OR deploy manually
gcloud run deploy aiezzy \
  --source . \
  --region us-central1 \
  --allow-unauthenticated \
  --memory 2Gi \
  --cpu 2 \
  --timeout 1800 \
  --env-vars-file env.yaml
```

## Essential Commands

### Deployment
```bash
# Deploy from source
gcloud run deploy aiezzy --source . --region us-central1

# Deploy from pre-built image
gcloud run deploy aiezzy --image gcr.io/PROJECT_ID/aiezzy:latest --region us-central1

# Update environment variables only
gcloud run services update aiezzy --env-vars-file env.yaml --region us-central1

# Update single environment variable
gcloud run services update aiezzy --set-env-vars="KEY=VALUE" --region us-central1
```

### Logs & Monitoring
```bash
# View recent logs
gcloud run services logs read aiezzy --region us-central1 --limit 50

# Live tail logs
gcloud run services logs tail aiezzy --region us-central1

# View specific time range
gcloud run services logs read aiezzy --region us-central1 --start-time="2024-01-01T00:00:00Z"
```

### Service Management
```bash
# Get service URL
gcloud run services describe aiezzy --region us-central1 --format="value(status.url)"

# Get full service details
gcloud run services describe aiezzy --region us-central1

# List all services
gcloud run services list --region us-central1

# Delete service
gcloud run services delete aiezzy --region us-central1
```

### Scaling & Performance
```bash
# Update memory/CPU
gcloud run services update aiezzy --memory 4Gi --cpu 4 --region us-central1

# Update scaling settings
gcloud run services update aiezzy \
  --min-instances 1 \
  --max-instances 20 \
  --region us-central1

# Update timeout
gcloud run services update aiezzy --timeout 3600 --region us-central1
```

### Custom Domain
```bash
# Map domain
gcloud run domain-mappings create \
  --service aiezzy \
  --domain aiezzy.com \
  --region us-central1

# Check domain status
gcloud run domain-mappings describe --domain aiezzy.com --region us-central1

# List all domain mappings
gcloud run domain-mappings list --region us-central1

# Delete domain mapping
gcloud run domain-mappings delete --domain aiezzy.com --region us-central1
```

### Database (Cloud SQL)
```bash
# Create PostgreSQL instance
gcloud sql instances create aiezzy-db \
  --database-version=POSTGRES_15 \
  --tier=db-f1-micro \
  --region=us-central1

# Create database
gcloud sql databases create aiezzy --instance=aiezzy-db

# Connect Cloud SQL to Cloud Run
gcloud run services update aiezzy \
  --add-cloudsql-instances PROJECT_ID:REGION:INSTANCE_NAME \
  --region us-central1

# Connect to database (local)
gcloud sql connect aiezzy-db --user=postgres
```

### Storage Buckets
```bash
# Create bucket
gsutil mb -l us-central1 gs://aiezzy-uploads

# List buckets
gsutil ls

# Set bucket permissions
gsutil iam ch allUsers:objectViewer gs://aiezzy-uploads

# Copy files to bucket
gsutil -m cp -r ./uploads/* gs://aiezzy-uploads/

# Sync local to bucket
gsutil -m rsync -r ./uploads gs://aiezzy-uploads
```

### Troubleshooting
```bash
# Check service status
gcloud run services describe aiezzy --region us-central1 --format="value(status.conditions)"

# View recent revisions
gcloud run revisions list --service aiezzy --region us-central1

# Rollback to previous revision
gcloud run services update-traffic aiezzy --to-revisions REVISION_NAME=100 --region us-central1

# View build logs
gcloud builds list --limit 10
gcloud builds log BUILD_ID
```

### Cost Management
```bash
# View current quotas
gcloud run services describe aiezzy --region us-central1 --format="yaml(spec)"

# Set budget alerts (via Cloud Console)
# Go to: https://console.cloud.google.com/billing/budgets

# View estimated costs
gcloud billing accounts list
```

## Environment Variables Template

Create `env.yaml`:
```yaml
GOOGLE_API_KEY: "your_google_api_key_here"
FAL_KEY: "your_fal_api_key_here"
TAVILY_API_KEY: "your_tavily_api_key_here"
DATABASE_URL: "postgresql://user:password@host/database"
SECRET_KEY: "generate_secure_random_string"
RAILWAY_ENVIRONMENT: "production"
```

Generate SECRET_KEY:
```bash
python -c "import secrets; print(secrets.token_hex(32))"
```

## Common Issues & Solutions

### Build Fails
```bash
# Check build logs
gcloud builds log --region=us-central1

# Test build locally with Docker
docker build -t aiezzy-test .
docker run -p 8080:8080 --env-file .env aiezzy-test
```

### Database Connection Issues
```bash
# Test Cloud SQL connection
gcloud sql connect aiezzy-db --user=postgres

# Check Cloud SQL status
gcloud sql instances describe aiezzy-db

# View connection name
gcloud sql instances describe aiezzy-db --format="value(connectionName)"
```

### Cold Start Issues
```bash
# Set minimum instances (costs more but faster)
gcloud run services update aiezzy --min-instances 1 --region us-central1

# Monitor cold starts
gcloud run services logs read aiezzy --region us-central1 | grep "cold start"
```

### Out of Memory
```bash
# Increase memory
gcloud run services update aiezzy --memory 4Gi --region us-central1

# Check current limits
gcloud run services describe aiezzy --region us-central1 --format="value(spec.template.spec.containers[0].resources.limits.memory)"
```

## Monitoring URLs

- **Cloud Console**: https://console.cloud.google.com/run
- **Logs Explorer**: https://console.cloud.google.com/logs
- **Monitoring**: https://console.cloud.google.com/monitoring
- **Billing**: https://console.cloud.google.com/billing
- **Cloud SQL**: https://console.cloud.google.com/sql
- **Storage**: https://console.cloud.google.com/storage

## Support & Documentation

- **Cloud Run Docs**: https://cloud.google.com/run/docs
- **Pricing Calculator**: https://cloud.google.com/products/calculator
- **Community Support**: https://stackoverflow.com/questions/tagged/google-cloud-run
- **Issue Tracker**: https://issuetracker.google.com/issues?q=componentid:190802

## Cost Estimates (Monthly)

Based on moderate usage:
- **Cloud Run**: $0-10 (2M requests free, then $0.40/million)
- **Cloud SQL** (db-f1-micro): $7-10
- **Cloud Storage**: $1-5 (depends on storage and bandwidth)
- **Cloud Build**: Free (120 build minutes/day)

**Total**: ~$10-25/month

To reduce costs:
- Set `--min-instances 0` (but slower cold starts)
- Use `--memory 1Gi --cpu 1` if sufficient
- Clean up old revisions and images
- Use Cloud Storage lifecycle policies

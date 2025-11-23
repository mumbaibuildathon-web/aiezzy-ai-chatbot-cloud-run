# Use official Python 3.11 slim image
FROM python:3.11-slim

# Set working directory
WORKDIR /app

# Install system dependencies required for PDF processing and other libraries
RUN apt-get update && apt-get install -y \
    # WeasyPrint dependencies
    libpango-1.0-0 \
    libpangoft2-1.0-0 \
    libharfbuzz0b \
    libffi-dev \
    libjpeg-dev \
    libopenjp2-7-dev \
    # Pillow dependencies
    libtiff5-dev \
    libwebp-dev \
    zlib1g-dev \
    # PostgreSQL client
    libpq-dev \
    gcc \
    # PDF processing dependencies
    poppler-utils \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements file
COPY requirements.txt .

# Install Python dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY . .

# Create necessary directories for persistent storage
RUN mkdir -p /app/data/uploads /app/data/assets /app/data/videos /app/data/documents /app/data/conversations

# Set environment variables
ENV PYTHONUNBUFFERED=1
ENV PORT=8080

# Expose port (Cloud Run will set this automatically)
EXPOSE 8080

# Run the application with gunicorn
# Cloud Run sets PORT environment variable automatically
CMD exec gunicorn web_app:web_app \
    --bind 0.0.0.0:$PORT \
    --workers 1 \
    --worker-class sync \
    --timeout 1800 \
    --log-level info \
    --access-logfile - \
    --error-logfile -

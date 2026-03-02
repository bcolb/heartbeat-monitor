#!/bin/bash
# Deploy web dashboard to S3

set -e

# Configuration
BUCKET_NAME="${S3_BUCKET_NAME}"
REGION="${AWS_REGION:-us-east-1}"

if [ -z "$BUCKET_NAME" ]; then
    echo "Error: S3_BUCKET_NAME environment variable not set"
    echo "Usage: S3_BUCKET_NAME=your-bucket-name ./scripts/deploy-web.sh"
    exit 1
fi

echo "Deploying web dashboard to s3://${BUCKET_NAME}..."

# Sync files to S3
aws s3 sync web/ s3://$BUCKET_NAME/ \
    --region $REGION \
    --delete \
    --exclude ".DS_Store" \
    --exclude "*.md"

# Set correct content types
aws s3 cp s3://$BUCKET_NAME/index.html s3://$BUCKET_NAME/index.html \
    --content-type "text/html" \
    --metadata-directive REPLACE \
    --region $REGION

aws s3 cp s3://$BUCKET_NAME/css/styles.css s3://$BUCKET_NAME/css/styles.css \
    --content-type "text/css" \
    --metadata-directive REPLACE \
    --region $REGION

aws s3 cp s3://$BUCKET_NAME/js/app.js s3://$BUCKET_NAME/js/app.js \
    --content-type "application/javascript" \
    --metadata-directive REPLACE \
    --region $REGION

echo ""
echo "Dashboard deployed successfully!"
echo "URL: http://$BUCKET_NAME.s3-website-$REGION.amazonaws.com"

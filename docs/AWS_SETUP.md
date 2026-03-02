# AWS Infrastructure Setup Guide

Complete guide to setting up the Heartbeat Monitor infrastructure on AWS.

## Prerequisites

- AWS Account
- AWS CLI installed and configured (`aws configure`)
- Sufficient IAM permissions to create:
  - S3 buckets
  - Lambda functions
  - DynamoDB tables
  - API Gateway APIs
  - IAM roles and policies

## Architecture
```
Client Device
    ↓ (heartbeat.json)
S3 Bucket (device-heartbeats)
    ↓ (S3 Event → Lambda trigger)
Lambda (ProcessHeartbeat)
    ↓ (store data)
DynamoDB (DeviceHeartbeats)
    ↓ (query data)
Lambda (HeartbeatAPI) + API Gateway
    ↓ (serve data)
S3 Static Website (Dashboard)
    ↓ (display)
Browser
```

## Step-by-Step Setup

### 1. Create S3 Bucket for Heartbeats
```bash
# Set your bucket name (must be globally unique)
export S3_BUCKET_NAME="device-heartbeats-$(whoami)-$(date +%s)"

# Create bucket (Note: can choose region other than us-east-1, but be consistent)
aws s3 mb s3://$S3_BUCKET_NAME --region us-east-1

# Enable versioning (optional - potentially incurs higher cost)
aws s3api put-bucket-versioning \
    --bucket $S3_BUCKET_NAME \
    --versioning-configuration Status=Enabled
```

**Important:** Save your bucket name! You'll need it for the client configuration.

### 2. Create DynamoDB Table
```bash
aws dynamodb create-table \
    --table-name DeviceHeartbeats \
    --attribute-definitions \
        AttributeName=device_id,AttributeType=S \
        AttributeName=timestamp,AttributeType=N \
    --key-schema \
        AttributeName=device_id,KeyType=HASH \
        AttributeName=timestamp,KeyType=RANGE \
    --billing-mode PAY_PER_REQUEST \
    --region us-east-1
```

**Schema:**
- **Partition key:** `device_id` (String) - Device identifier
- **Sort key:** `timestamp` (Number) - Unix timestamp
- **Billing:** On-demand (free tier: 25 GB storage, 25 WCU, 25 RCU)

### 3. Create ProcessHeartbeat Lambda Function
```bash
# Package the function
cd lambda/process-heartbeat
zip function.zip lambda_function.py

# Create Lambda function
aws lambda create-function \
    --function-name ProcessHeartbeat \
    --runtime python3.12 \
    --role arn:aws:iam::YOUR-ACCOUNT-ID:role/lambda-execution-role \
    --handler lambda_function.lambda_handler \
    --zip-file fileb://function.zip \
    --timeout 30 \
    --memory-size 256 \
    --region us-east-1

rm function.zip
cd ../..
```

**Note:** You need to create the IAM role first. See "Create IAM Roles" section below.

### 4. Create HeartbeatAPI Lambda Function
```bash
# Package the function
cd lambda/heartbeat-api
zip function.zip lambda_function.py

# Create Lambda function
aws lambda create-function \
    --function-name HeartbeatAPI \
    --runtime python3.12 \
    --role arn:aws:iam::YOUR-ACCOUNT-ID:role/lambda-execution-role \
    --handler lambda_function.lambda_handler \
    --zip-file fileb://function.zip \
    --timeout 30 \
    --memory-size 256 \
    --region us-east-1

rm function.zip
cd ../..
```

### 5. Configure S3 to Trigger Lambda
```bash
# Add Lambda permission for S3 to invoke it
aws lambda add-permission \
    --function-name ProcessHeartbeat \
    --statement-id S3InvokeFunction \
    --action lambda:InvokeFunction \
    --principal s3.amazonaws.com \
    --source-arn arn:aws:s3:::$S3_BUCKET_NAME \
    --region us-east-1

# Create S3 event notification configuration
cat > /tmp/s3-notification.json << 'NOTIF'
{
  "LambdaFunctionConfigurations": [
    {
      "LambdaFunctionArn": "arn:aws:lambda:us-east-1:YOUR-ACCOUNT-ID:function:ProcessHeartbeat",
      "Events": ["s3:ObjectCreated:*"],
      "Filter": {
        "Key": {
          "FilterRules": [
            {
              "Name": "prefix",
              "Value": "heartbeats/"
            }
          ]
        }
      }
    }
  ]
}
NOTIF

# Apply notification configuration
aws s3api put-bucket-notification-configuration \
    --bucket $S3_BUCKET_NAME \
    --notification-configuration file:///tmp/s3-notification.json

rm /tmp/s3-notification.json
```

### 6. Create API Gateway

**Via AWS Console (Recommended for first-time setup):**
```
1. Go to API Gateway console
2. Create API → REST API → Build
3. API name: "HeartbeatAPI"
4. Endpoint Type: Regional
5. Create API

6. Create Resource:
   - Actions → Create Resource
   - Resource Name: "devices"
   - Create Resource

7. Create GET Method:
   - Select /devices → Actions → Create Method
   - Choose: GET
   - Integration type: Lambda Function
   - Use Lambda Proxy integration
   - Lambda Function: HeartbeatAPI
   - Save
   - Add Permission to Lambda → OK

8. Enable CORS:
   - Select /devices → Actions → Enable CORS
   - Enable CORS and replace existing CORS headers
   - Yes, replace

9. Deploy API:
   - Actions → Deploy API
   - Deployment stage: [New Stage]
   - Stage name: "prod"
   - Deploy

10. Note your API URL:
    - Stages → prod → /devices → GET
    - Copy "Invoke URL"
    - Format: https://abc123.execute-api.us-east-1.amazonaws.com/prod/devices
```

**Save this URL!** You'll need it for the dashboard configuration.

### 7. Setup Lambda Permissions
```bash
# Run the permissions setup script
export S3_BUCKET_NAME="your-bucket-name"
export DYNAMODB_TABLE="DeviceHeartbeats"
./scripts/setup-permissions.sh
```

This grants:
- **ProcessHeartbeat:** S3 read + DynamoDB write
- **HeartbeatAPI:** DynamoDB read

### 8. Create S3 Bucket for Dashboard
```bash
# Set dashboard bucket name - (Can choose custom name)
export DASHBOARD_BUCKET="heartbeat-dashboard-$(whoami)"

# Create bucket
aws s3 mb s3://$DASHBOARD_BUCKET --region us-east-1

# Enable static website hosting
aws s3 website s3://$DASHBOARD_BUCKET \
    --index-document index.html \
    --error-document error.html

# Make bucket public (for static website)
aws s3api put-bucket-policy \
    --bucket $DASHBOARD_BUCKET \
    --policy "{
      \"Version\": \"2012-10-17\",
      \"Statement\": [{
        \"Sid\": \"PublicReadGetObject\",
        \"Effect\": \"Allow\",
        \"Principal\": \"*\",
        \"Action\": \"s3:GetObject\",
        \"Resource\": \"arn:aws:s3:::$DASHBOARD_BUCKET/*\"
      }]
    }"

# Disable block public access (required for website)
aws s3api put-public-access-block \
    --bucket $DASHBOARD_BUCKET \
    --public-access-block-configuration \
    "BlockPublicAcls=false,IgnorePublicAcls=false,BlockPublicPolicy=false,RestrictPublicBuckets=false"
```

### 9. Update Dashboard with API URL
```bash
# Update the API URL in the dashboard JavaScript
API_URL="https://YOUR-API-ID.execute-api.us-east-1.amazonaws.com/prod/devices"

# macOS:
sed -i '' "s|REPLACE_WITH_YOUR_API_URL|$API_URL|" web/js/app.js

# Linux:
sed -i "s|REPLACE_WITH_YOUR_API_URL|$API_URL|" web/js/app.js
```

### 10. Deploy Dashboard
```bash
# Deploy to S3
S3_BUCKET_NAME=$DASHBOARD_BUCKET ./scripts/deploy-web.sh

# Get dashboard URL
echo "Dashboard URL: http://$DASHBOARD_BUCKET.s3-website-us-east-1.amazonaws.com"
```

## Create IAM Roles

### Lambda Execution Role
```bash
# Create trust policy
cat > /tmp/lambda-trust-policy.json << 'POLICY'
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "lambda.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
POLICY

# Create role
aws iam create-role \
    --role-name lambda-heartbeat-execution-role \
    --assume-role-policy-document file:///tmp/lambda-trust-policy.json

# Attach basic execution policy
aws iam attach-role-policy \
    --role-name lambda-heartbeat-execution-role \
    --policy-arn arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole

rm /tmp/lambda-trust-policy.json
```

## Verification

### Test the Complete Flow
```bash
# 1. Send a test heartbeat (from client)
python3 heartbeat.py --test

# 2. Check S3 bucket
aws s3 ls s3://$S3_BUCKET_NAME/heartbeats/ --recursive

# 3. Check DynamoDB
aws dynamodb scan --table-name DeviceHeartbeats --region us-east-1

# 4. Test API
curl https://YOUR-API-URL/prod/devices

# 5. Open dashboard in browser
open http://$DASHBOARD_BUCKET.s3-website-us-east-1.amazonaws.com
```

## Configuration Summary

After setup, save these values:
```bash
# For client configuration:
S3_BUCKET_NAME="device-heartbeats-yourname"
AWS_REGION="us-east-1"

# For reference:
DASHBOARD_URL="http://heartbeat-dashboard-yourname.s3-website-us-east-1.amazonaws.com"
API_URL="https://abc123.execute-api.us-east-1.amazonaws.com/prod/devices"
```

## Cost Estimate

**Monthly cost on AWS Free Tier: $0**

- **S3:** ~500 MB/month (FREE - under 5 GB)
- **Lambda:** ~45,000 invocations/month (FREE - under 1M)
- **DynamoDB:** ~43,000 writes/month (FREE - under 25 WCU)
- **API Gateway:** ~1,000 requests/month (FREE - under 1M)

After free tier expires (12 months for most services):
- **Estimated cost:** $1-3/month for typical usage

## Troubleshooting

See [TROUBLESHOOTING.md](TROUBLESHOOTING.md) for common issues and solutions.

## Cleanup

To delete all resources:
```bash
./scripts/cleanup.sh
```

## Next Steps

- [Security hardening](SECURITY.md)
- [Monitoring and alerts](MONITORING.md)
- [Scaling considerations](SCALING.md)

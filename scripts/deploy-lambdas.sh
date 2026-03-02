#!/bin/bash
# Deploy Lambda functions to AWS

set -e

REGION="${AWS_REGION:-us-east-1}"

echo "Deploying Lambda functions to ${REGION}..."

# Deploy ProcessHeartbeat
echo ""
echo "Packaging ProcessHeartbeat..."
cd lambda/process-heartbeat
zip -r function.zip lambda_function.py

echo "Uploading ProcessHeartbeat..."
aws lambda update-function-code \
    --function-name ProcessHeartbeat \
    --zip-file fileb://function.zip \
    --region $REGION

rm function.zip
cd ../..

# Deploy HeartbeatAPI
echo ""
echo "Packaging HeartbeatAPI..."
cd lambda/heartbeat-api
zip -r function.zip lambda_function.py

echo "Uploading HeartbeatAPI..."
aws lambda update-function-code \
    --function-name HeartbeatAPI \
    --zip-file fileb://function.zip \
    --region $REGION

rm function.zip
cd ../..

echo ""
echo "Lambda functions deployed successfully!"

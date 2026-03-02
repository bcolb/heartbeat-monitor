# Troubleshooting Guide

Common issues and solutions for the Heartbeat Monitor system.

## Lambda Errors

### "AccessDenied" when calling GetObject

**Error:**
```
ClientError: An error occurred (AccessDenied) when calling the GetObject operation
```

**Solution:**
```bash
# Add S3 read permissions to ProcessHeartbeat Lambda
./scripts/setup-permissions.sh
```

### "ValidationException" - Type mismatch for timestamp

**Error:**
```
Type mismatch for key timestamp expected: S actual: N
```

**Solution:**
DynamoDB table created with wrong schema. Timestamp must be Number (N), not String (S).
```bash
# Delete table
aws dynamodb delete-table --table-name DeviceHeartbeats --region us-east-1

# Recreate with correct schema (timestamp as Number)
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

## CORS Errors

### "No 'Access-Control-Allow-Origin' header"

**Error:**
```
Access to fetch at 'https://...' has been blocked by CORS policy
```

**Solutions:**

1. **Enable Lambda Proxy Integration:**
   - API Gateway → Resources → /devices → GET → Integration Request
   - Check "Use Lambda Proxy integration"
   - Deploy API

2. **Enable CORS in API Gateway:**
   - Resources → /devices → Actions → Enable CORS
   - Enable and replace existing headers
   - Deploy API to prod stage

3. **Verify Lambda returns headers:**
```bash
   curl -i https://YOUR-API-URL/prod/devices
   # Look for: Access-Control-Allow-Origin: *
```

## Dashboard Issues

### "Error loading devices"

**Check:**

1. API URL is correct in `web/js/app.js`
2. API is accessible: `curl https://YOUR-API-URL/prod/devices`
3. Browser console for specific error
4. CORS is enabled (see above)

### Dashboard shows no devices

**Check:**

1. Client is sending heartbeats: `python3 heartbeat.py --test`
2. Data in S3: `aws s3 ls s3://$S3_BUCKET_NAME/heartbeats/ --recursive`
3. Data in DynamoDB: `aws dynamodb scan --table-name DeviceHeartbeats`
4. Lambda has DynamoDB scan permission

## Client Issues

### "Config not found"

Run setup:
```bash
python3 heartbeat.py --setup
```

### Permission errors installing packages

**macOS:**
```bash
pip3 install boto3 psutil --break-system-packages
```

**Linux:**
```bash
pip3 install boto3 psutil --user
```

### AWS credentials not found
```bash
aws configure
# Enter Access Key, Secret Key, Region
```

## Useful Commands
```bash
# Check Lambda logs
aws logs tail /aws/lambda/ProcessHeartbeat --follow --region us-east-1
aws logs tail /aws/lambda/HeartbeatAPI --follow --region us-east-1

# Test Lambda directly
aws lambda invoke \
    --function-name HeartbeatAPI \
    --payload '{"httpMethod":"GET"}' \
    response.json

# Check DynamoDB items
aws dynamodb scan --table-name DeviceHeartbeats --region us-east-1

# Test S3 event notification
aws s3 cp test.json s3://$S3_BUCKET_NAME/heartbeats/test/$(date +%s).json
```

## Getting Help

If none of these solutions work:

1. Check CloudWatch Logs for detailed error messages
2. Verify all IAM permissions are correctly set
3. Ensure all resources are in the same region (us-east-1)
4. Review AWS_SETUP.md step-by-step

Still stuck? Open an issue on GitHub with:
- Error message
- CloudWatch logs
- Steps to reproduce

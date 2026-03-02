#!/bin/bash
# Setup IAM permissions for Lambda functions

set -e

REGION="${AWS_REGION:-us-east-1}"
TABLE_NAME="${DYNAMODB_TABLE:-DeviceHeartbeats}"
BUCKET_NAME="${S3_BUCKET_NAME}"

if [ -z "$BUCKET_NAME" ]; then
    echo "Error: S3_BUCKET_NAME environment variable not set"
    exit 1
fi

echo "Setting up Lambda permissions..."

# ProcessHeartbeat permissions
echo ""
echo "Adding permissions to ProcessHeartbeat..."
ROLE_ARN=$(aws lambda get-function --function-name ProcessHeartbeat \
    --query 'Configuration.Role' --output text --region $REGION)
ROLE_NAME=$(echo $ROLE_ARN | cut -d'/' -f2)

cat > /tmp/process-heartbeat-policy.json << POLICY
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Sid": "S3ReadAccess",
            "Effect": "Allow",
            "Action": [
                "s3:GetObject",
                "s3:ListBucket"
            ],
            "Resource": [
                "arn:aws:s3:::${BUCKET_NAME}/*",
                "arn:aws:s3:::${BUCKET_NAME}"
            ]
        },
        {
            "Sid": "DynamoDBWriteAccess",
            "Effect": "Allow",
            "Action": [
                "dynamodb:PutItem",
                "dynamodb:GetItem"
            ],
            "Resource": "arn:aws:dynamodb:${REGION}:*:table/${TABLE_NAME}"
        }
    ]
}
POLICY

aws iam put-role-policy \
    --role-name $ROLE_NAME \
    --policy-name ProcessHeartbeatPermissions \
    --policy-document file:///tmp/process-heartbeat-policy.json \
    --region $REGION

echo "ProcessHeartbeat permissions added"

# HeartbeatAPI permissions
echo ""
echo "Adding permissions to HeartbeatAPI..."
ROLE_ARN=$(aws lambda get-function --function-name HeartbeatAPI \
    --query 'Configuration.Role' --output text --region $REGION)
ROLE_NAME=$(echo $ROLE_ARN | cut -d'/' -f2)

cat > /tmp/heartbeat-api-policy.json << POLICY
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Sid": "DynamoDBReadAccess",
            "Effect": "Allow",
            "Action": [
                "dynamodb:Scan",
                "dynamodb:Query",
                "dynamodb:GetItem"
            ],
            "Resource": "arn:aws:dynamodb:${REGION}:*:table/${TABLE_NAME}"
        }
    ]
}
POLICY

aws iam put-role-policy \
    --role-name $ROLE_NAME \
    --policy-name HeartbeatAPIPermissions \
    --policy-document file:///tmp/heartbeat-api-policy.json \
    --region $REGION

echo "HeartbeatAPI permissions added"

# Cleanup
rm -f /tmp/process-heartbeat-policy.json /tmp/heartbeat-api-policy.json

echo ""
echo "All permissions configured!"

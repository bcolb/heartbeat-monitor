# Heartbeat Monitor - Infrastructure

AWS serverless infrastructure for the Device Heartbeat Monitoring system.

## Overview

This repository contains all the infrastructure code for running a serverless device monitoring system on AWS:

- **Lambda Functions** - Process heartbeats and serve API
- **Web Dashboard** - Real-time device status viewer
- **Deployment Scripts** - Automated infrastructure management
- **Documentation** - Complete setup and troubleshooting guides

## Architecture
```
Client (heartbeat.py)
    ↓ heartbeat.json every 60s
S3 Bucket (device-heartbeats)
    ↓ S3 Event Notification
Lambda (ProcessHeartbeat)
    ↓ Store metrics
DynamoDB (DeviceHeartbeats)
    ↓ Query data
Lambda (HeartbeatAPI) + API Gateway
    ↓ JSON response
S3 Static Website (Dashboard)
    ↓ Display
Browser
```

## Quick Start

### Prerequisites

- AWS Account
- AWS CLI configured (`aws configure`)
- Client repository: [heartbeat-client](https://github.com/yourusername/heartbeat-client)

### 1. Clone This Repository
```bash
git clone https://github.com/yourusername/heartbeat-monitor-infra.git
cd heartbeat-monitor-infra
```

### 2. Set Up AWS Infrastructure

Follow the complete guide: **[docs/AWS_SETUP.md](docs/AWS_SETUP.md)**

**Quick version:**
```bash
# Create S3 bucket for heartbeats
export S3_BUCKET_NAME="device-heartbeats-$(whoami)"
aws s3 mb s3://$S3_BUCKET_NAME --region us-east-1

# Create DynamoDB table
aws dynamodb create-table \
    --table-name DeviceHeartbeats \
    --attribute-definitions AttributeName=device_id,AttributeType=S AttributeName=timestamp,AttributeType=N \
    --key-schema AttributeName=device_id,KeyType=HASH AttributeName=timestamp,KeyType=RANGE \
    --billing-mode PAY_PER_REQUEST \
    --region us-east-1

# Create Lambda functions (see docs/AWS_SETUP.md for details)
# Create API Gateway (see docs/AWS_SETUP.md for details)

# Setup permissions
./scripts/setup-permissions.sh

# Deploy Lambda code
./scripts/deploy-lambdas.sh

# Deploy dashboard
export DASHBOARD_BUCKET="heartbeat-dashboard-$(whoami)"
S3_BUCKET_NAME=$DASHBOARD_BUCKET ./scripts/deploy-web.sh
```

### 3. Configure Client

On your devices, install the client:
```bash
git clone https://github.com/yourusername/heartbeat-client.git
cd heartbeat-client
python3 heartbeat.py --setup
# Enter S3 bucket name from step 2
./scripts/install.sh
```

### 4. View Dashboard
```
http://heartbeat-dashboard-yourname.s3-website-us-east-1.amazonaws.com
```

## Repository Structure
```
heartbeat-monitor-infra/
├── lambda/
│   ├── process-heartbeat/      # S3 event processor
│   └── heartbeat-api/           # REST API
├── web/
│   ├── index.html               # Dashboard
│   ├── css/styles.css
│   └── js/app.js
├── scripts/
│   ├── deploy-lambdas.sh        # Deploy Lambda functions
│   ├── deploy-web.sh            # Deploy dashboard
│   └── setup-permissions.sh     # Configure IAM
├── docs/
│   ├── AWS_SETUP.md             # Complete setup guide
│   ├── TROUBLESHOOTING.md       # Common issues
│   └── ARCHITECTURE.md          # System design
└── README.md
```

## Deployment

### Deploy Lambda Functions
```bash
./scripts/deploy-lambdas.sh
```

### Deploy Web Dashboard
```bash
# Update API URL in web/js/app.js first!
S3_BUCKET_NAME=your-dashboard-bucket ./scripts/deploy-web.sh
```

### Setup/Update Permissions
```bash
export S3_BUCKET_NAME="device-heartbeats-yourname"
./scripts/setup-permissions.sh
```

## AWS Resources Created

- **S3 Buckets:** 2 (heartbeats storage + dashboard hosting)
- **Lambda Functions:** 2 (ProcessHeartbeat + HeartbeatAPI)
- **DynamoDB Table:** 1 (DeviceHeartbeats)
- **API Gateway:** 1 REST API
- **IAM Roles:** 1-2 (Lambda execution roles)

## Cost Estimate

**Free Tier (first 12 months): $0/month**

After free tier expires:
- S3: ~$0.50/month (1 GB storage + requests)
- Lambda: ~$0.20/month (50K invocations)
- DynamoDB: ~$0.25/month (on-demand, low traffic)
- API Gateway: ~$3.50/month (1M requests)

**Total: ~$1-3/month** for typical usage (2-3 devices)

## Monitoring

View Lambda execution logs:
```bash
# ProcessHeartbeat logs
aws logs tail /aws/lambda/ProcessHeartbeat --follow

# HeartbeatAPI logs
aws logs tail /aws/lambda/HeartbeatAPI --follow
```

## Troubleshooting

See [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)

Common issues:
- [Lambda permission errors](docs/TROUBLESHOOTING.md#lambda-errors)
- [CORS issues](docs/TROUBLESHOOTING.md#cors-errors)
- [Dashboard not loading](docs/TROUBLESHOOTING.md#dashboard-issues)

## Security

**Note:** The dashboard is publicly accessible by default.

For production use:
- [ ] Add CloudFront with Lambda@Edge authentication
- [ ] Use Cognito for user management
- [ ] Enable HTTPS
- [ ] Add IP whitelisting

See [docs/SECURITY.md](docs/SECURITY.md) for hardening guide.

## Related Repositories

- **Client:** [heartbeat-client](https://github.com/yourusername/heartbeat-client) - Device agent
- **Infrastructure:** This repository - AWS backend

## Contributing

Contributions welcome! Please open an issue or PR.

## License

MIT

## Author

Your Name - [@yourhandle](https://twitter.com/yourhandle)

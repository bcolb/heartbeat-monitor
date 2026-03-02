"""
ProcessHeartbeat Lambda Function
Triggered by S3 uploads, processes heartbeat data and stores in DynamoDB
"""
import json
import boto3
from datetime import datetime
from decimal import Decimal

dynamodb = boto3.resource('dynamodb')
table = dynamodb.Table('DeviceHeartbeats')

def lambda_handler(event, context):
    """
    Process S3 event and store heartbeat in DynamoDB
    
    Args:
        event: S3 event notification
        context: Lambda context
    
    Returns:
        dict: Response with statusCode and body
    """
    try:
        # Extract S3 event details
        bucket = event['Records'][0]['s3']['bucket']['name']
        key = event['Records'][0]['s3']['object']['key']
        
        print(f"Processing: s3://{bucket}/{key}")
        
        # Parse device_id from key format: heartbeats/{device_id}/{timestamp}.json
        parts = key.split('/')
        device_id = parts[1] if len(parts) > 1 else 'unknown'
        
        # Get object from S3
        s3 = boto3.client('s3')
        response = s3.get_object(Bucket=bucket, Key=key)
        data = json.loads(response['Body'].read().decode('utf-8'))
        
        # Store in DynamoDB
        timestamp = int(data.get('timestamp', datetime.now().timestamp()))
        
        table.put_item(
            Item={
                'device_id': device_id,
                'timestamp': timestamp,
                'cpu_percent': Decimal(str(data.get('cpu_percent', 0))),
                'memory_percent': Decimal(str(data.get('memory_percent', 0))),
                'disk_percent': Decimal(str(data.get('disk_percent', 0))),
                'battery_percent': Decimal(str(data.get('battery_percent', 100))),
                'hostname': data.get('hostname', 'unknown'),
                'plugged_in': data.get('plugged_in', True)
            }
        )
        
        print(f"✓ Stored heartbeat for {device_id} at timestamp {timestamp}")
        
        return {
            'statusCode': 200,
            'body': json.dumps(f'Processed heartbeat for {device_id}')
        }
        
    except Exception as e:
        print(f"✗ Error: {str(e)}")
        raise

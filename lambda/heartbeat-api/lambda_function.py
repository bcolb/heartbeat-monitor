"""
HeartbeatAPI Lambda Function
Provides REST API for querying device heartbeat data
"""
import json
import boto3
from datetime import datetime
from decimal import Decimal

dynamodb = boto3.resource('dynamodb')
table = dynamodb.Table('DeviceHeartbeats')

def decimal_default(obj):
    """JSON serializer for Decimal objects"""
    if isinstance(obj, Decimal):
        return float(obj)
    raise TypeError

def lambda_handler(event, context):
    """
    Query DynamoDB and return device status
    
    Args:
        event: API Gateway event
        context: Lambda context
    
    Returns:
        dict: API Gateway response with CORS headers
    """
    # CORS headers - required for browser access
    headers = {
        'Content-Type': 'application/json',
        'Access-Control-Allow-Origin': '*',
        'Access-Control-Allow-Headers': 'Content-Type,X-Amz-Date,Authorization,X-Api-Key,X-Amz-Security-Token',
        'Access-Control-Allow-Methods': 'GET,OPTIONS'
    }
    
    # Handle OPTIONS preflight request
    if event.get('httpMethod') == 'OPTIONS':
        return {
            'statusCode': 200,
            'headers': headers,
            'body': ''
        }
    
    try:
        # Get all devices from DynamoDB
        response = table.scan()
        items = response['Items']
        
        # Group heartbeats by device
        devices = {}
        now = int(datetime.now().timestamp())
        week_ago = now - (7 * 24 * 60 * 60)
        
        for item in items:
            device_id = item['device_id']
            timestamp = int(item['timestamp'])
            
            if device_id not in devices:
                devices[device_id] = {
                    'device_id': device_id,
                    'hostname': item.get('hostname', 'unknown'),
                    'last_seen': 0,
                    'last_stats': {},
                    'heartbeats_last_week': 0,
                    'total_heartbeats': 0
                }
            
            devices[device_id]['total_heartbeats'] += 1
            
            # Count heartbeats in last week
            if timestamp >= week_ago:
                devices[device_id]['heartbeats_last_week'] += 1
            
            # Track latest heartbeat
            if timestamp > devices[device_id]['last_seen']:
                devices[device_id]['last_seen'] = timestamp
                devices[device_id]['last_stats'] = {
                    'cpu_percent': item.get('cpu_percent', 0),
                    'memory_percent': item.get('memory_percent', 0),
                    'disk_percent': item.get('disk_percent', 0),
                    'battery_percent': item.get('battery_percent', 100),
                }
        
        # Calculate uptime percentage and online status
        for device in devices.values():
            # Expected heartbeats in a week: 7 days * 24 hours * 60 minutes
            expected_heartbeats = 10080
            device['uptime_percentage'] = round(
                (device['heartbeats_last_week'] / expected_heartbeats) * 100, 2
            ) if expected_heartbeats > 0 else 0
            
            # Device is online if seen in last 2 minutes
            device['is_online'] = (now - device['last_seen']) < 120
            
            # Human-readable timestamp
            device['last_seen_human'] = datetime.fromtimestamp(
                device['last_seen']
            ).strftime('%Y-%m-%d %H:%M:%S') if device['last_seen'] > 0 else 'Never'
        
        return {
            'statusCode': 200,
            'headers': headers,
            'body': json.dumps({
                'devices': list(devices.values()),
                'timestamp': now
            }, default=decimal_default)
        }
        
    except Exception as e:
        print(f"Error: {str(e)}")
        return {
            'statusCode': 500,
            'headers': headers,
            'body': json.dumps({
                'error': str(e)
            })
        }

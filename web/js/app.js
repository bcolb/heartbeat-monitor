// Configuration
const API_URL = 'REPLACE_WITH_YOUR_API_URL';

// Format timestamp for display
function formatTimestamp(timestamp) {
    const date = new Date(timestamp * 1000);
    const now = new Date();
    const diff = Math.floor((now - date) / 1000);
    
    if (diff < 60) return `${diff}s ago`;
    if (diff < 3600) return `${Math.floor(diff / 60)}m ago`;
    if (diff < 86400) return `${Math.floor(diff / 3600)}h ago`;
    return date.toLocaleDateString() + ' ' + date.toLocaleTimeString();
}

// Render devices to the page
function renderDevices(data) {
    const container = document.getElementById('devices');
    
    if (!data.devices || data.devices.length === 0) {
        container.innerHTML = '<div class="loading">No devices found</div>';
        return;
    }
    
    container.innerHTML = data.devices.map(device => `
        <div class="device-card">
            <div class="device-header">
                <div class="device-name">${device.hostname}</div>
                <div class="status-badge ${device.is_online ? 'online' : 'offline'}">
                    ${device.is_online ? '● Online' : '○ Offline'}
                </div>
            </div>
            
            <div class="stat-row">
                <span class="stat-label">Last Seen</span>
                <span class="stat-value">${formatTimestamp(device.last_seen)}</span>
            </div>
            
            <div class="stat-row">
                <span class="stat-label">Weekly Uptime</span>
                <span class="stat-value">${device.uptime_percentage}%</span>
            </div>
            <div class="uptime-bar">
                <div class="uptime-fill" style="width: ${device.uptime_percentage}%"></div>
            </div>
            
            <div class="stat-row">
                <span class="stat-label">Heartbeats (7d)</span>
                <span class="stat-value">${device.heartbeats_last_week.toLocaleString()} / 10,080</span>
            </div>
            
            <div class="stat-row">
                <span class="stat-label">CPU</span>
                <span class="stat-value">${device.last_stats.cpu_percent}%</span>
            </div>
            
            <div class="stat-row">
                <span class="stat-label">Memory</span>
                <span class="stat-value">${device.last_stats.memory_percent}%</span>
            </div>
            
            <div class="stat-row">
                <span class="stat-label">Disk</span>
                <span class="stat-value">${device.last_stats.disk_percent}%</span>
            </div>
            
            <div class="stat-row">
                <span class="stat-label">Battery</span>
                <span class="stat-value">${device.last_stats.battery_percent}%</span>
            </div>
        </div>
    `).join('');
}

// Load devices from API
async function loadDevices() {
    try {
        const response = await fetch(API_URL);
        
        if (!response.ok) {
            throw new Error(`HTTP ${response.status}: ${response.statusText}`);
        }
        
        const data = await response.json();
        renderDevices(data);
    } catch (error) {
        console.error('Error loading devices:', error);
        document.getElementById('devices').innerHTML = 
            `<div class="error">
                <strong>Error loading devices</strong><br>
                ${error.message}<br><br>
                Check browser console for details.
            </div>`;
    }
}

// Load on page load
loadDevices();

// Auto-refresh every 30 seconds
setInterval(loadDevices, 30000);

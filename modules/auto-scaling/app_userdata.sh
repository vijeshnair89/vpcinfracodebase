#!/bin/bash

# Application Server User Data Script
# This script sets up the application server with security hardening

# Update the system
yum update -y

# Install necessary packages
yum install -y aws-cli awslogs docker httpd

# Start and enable Docker
systemctl start docker
systemctl enable docker

# Add ec2-user to docker group
usermod -a -G docker ec2-user

# Start and enable Apache
systemctl start httpd
systemctl enable httpd

# Configure automatic security updates
yum install -y yum-cron
systemctl enable yum-cron
systemctl start yum-cron

# Create a simple health check endpoint
cat > /var/www/html/health << 'EOF'
OK
EOF

# Create a simple index page
cat > /var/www/html/index.html << 'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>${project_name} - ${environment}</title>
</head>
<body>
    <h1>Welcome to ${project_name}</h1>
    <p>Environment: ${environment}</p>
    <p>Server: $(hostname)</p>
    <p>Timestamp: $(date)</p>
</body>
</html>
EOF

# Configure CloudWatch Logs agent
cat > /etc/awslogs/awslogs.conf << 'EOF'
[general]
state_file = /var/lib/awslogs/agent-state

[/var/log/httpd/access_log]
file = /var/log/httpd/access_log
log_group_name = /aws/ec2/app-servers
log_stream_name = {instance_id}/httpd/access_log
datetime_format = %d/%b/%Y:%H:%M:%S %z

[/var/log/httpd/error_log]
file = /var/log/httpd/error_log
log_group_name = /aws/ec2/app-servers
log_stream_name = {instance_id}/httpd/error_log
datetime_format = %a %b %d %H:%M:%S %Y

[/var/log/messages]
file = /var/log/messages
log_group_name = /aws/ec2/app-servers
log_stream_name = {instance_id}/messages
datetime_format = %b %d %H:%M:%S
EOF

# Set region for CloudWatch Logs
REGION=$(curl -s http://169.254.169.254/latest/meta-data/placement/availability-zone | sed 's/.$//')
sed -i "s/region = us-east-1/region = $REGION/" /etc/awslogs/awscli.conf

# Start CloudWatch Logs agent
systemctl enable awslogsd
systemctl start awslogsd

# Install and configure CloudWatch agent for custom metrics
wget https://s3.amazonaws.com/amazoncloudwatch-agent/amazon_linux/amd64/latest/amazon-cloudwatch-agent.rpm
rpm -U ./amazon-cloudwatch-agent.rpm

# Configure CloudWatch agent
cat > /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json << 'EOF'
{
    "metrics": {
        "namespace": "${project_name}/ApplicationServers",
        "metrics_collected": {
            "cpu": {
                "measurement": [
                    "cpu_usage_idle",
                    "cpu_usage_iowait",
                    "cpu_usage_user",
                    "cpu_usage_system"
                ],
                "metrics_collection_interval": 60
            },
            "disk": {
                "measurement": [
                    "used_percent"
                ],
                "metrics_collection_interval": 60,
                "resources": [
                    "*"
                ]
            },
            "diskio": {
                "measurement": [
                    "io_time"
                ],
                "metrics_collection_interval": 60,
                "resources": [
                    "*"
                ]
            },
            "mem": {
                "measurement": [
                    "mem_used_percent"
                ],
                "metrics_collection_interval": 60
            }
        }
    }
}
EOF

# Start CloudWatch agent
/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl -a fetch-config -m ec2 -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json -s

# Install Session Manager agent for secure access
yum install -y https://s3.amazonaws.com/ec2-downloads-windows/SSMAgent/latest/linux_amd64/amazon-ssm-agent.rpm
systemctl enable amazon-ssm-agent
systemctl start amazon-ssm-agent

# Configure log rotation
cat > /etc/logrotate.d/app-logs << 'EOF'
/var/log/httpd/*log {
    daily
    rotate 52
    compress
    delaycompress
    missingok
    notifempty
    create 644 apache apache
    postrotate
        /bin/systemctl reload httpd.service > /dev/null 2>/dev/null || true
    endscript
}
EOF

# Set timezone
timedatectl set-timezone UTC

# Configure firewall (allow only necessary ports)
systemctl enable firewalld
systemctl start firewalld
firewall-cmd --permanent --add-port=80/tcp
firewall-cmd --permanent --add-port=8080/tcp
firewall-cmd --permanent --add-port=22/tcp
firewall-cmd --reload

# Create application directory
mkdir -p /opt/app
chown ec2-user:ec2-user /opt/app

# Create a log entry
echo "Application server setup completed at $(date)" >> /var/log/app-setup.log

# Create a simple application service (example)
cat > /opt/app/simple-app.py << 'EOF'
#!/usr/bin/env python3
import http.server
import socketserver
import json
from datetime import datetime

class HealthCheckHandler(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        if self.path == '/health':
            self.send_response(200)
            self.send_header('Content-type', 'application/json')
            self.end_headers()
            response = {
                'status': 'healthy',
                'timestamp': datetime.now().isoformat(),
                'service': '${project_name}-app'
            }
            self.wfile.write(json.dumps(response).encode())
        elif self.path == '/':
            self.send_response(200)
            self.send_header('Content-type', 'text/html')
            self.end_headers()
            html = f"""
            <html>
                <body>
                    <h1>${project_name} Application</h1>
                    <p>Environment: ${environment}</p>
                    <p>Timestamp: {datetime.now()}</p>
                </body>
            </html>
            """
            self.wfile.write(html.encode())
        else:
            super().do_GET()

PORT = 8080
Handler = HealthCheckHandler

with socketserver.TCPServer(("", PORT), Handler) as httpd:
    print(f"Server running on port {PORT}")
    httpd.serve_forever()
EOF

chmod +x /opt/app/simple-app.py

# Create systemd service for the application
cat > /etc/systemd/system/simple-app.service << 'EOF'
[Unit]
Description=Simple Application Service
After=network.target

[Service]
Type=simple
User=ec2-user
WorkingDirectory=/opt/app
ExecStart=/usr/bin/python3 /opt/app/simple-app.py
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

# Enable and start the application service
systemctl daemon-reload
systemctl enable simple-app
systemctl start simple-app
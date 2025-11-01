#!/bin/bash

# Bastion Host User Data Script
# This script hardens the bastion host and sets up logging

# Update the system
yum update -y

# Install necessary packages
yum install -y aws-cli awslogs fail2ban

# Configure automatic security updates
yum install -y yum-cron
systemctl enable yum-cron
systemctl start yum-cron

# Configure SSH hardening
sed -i 's/#PermitRootLogin yes/PermitRootLogin no/' /etc/ssh/sshd_config
sed -i 's/#PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config
sed -i 's/#MaxAuthTries 6/MaxAuthTries 3/' /etc/ssh/sshd_config
sed -i 's/#ClientAliveInterval 0/ClientAliveInterval 300/' /etc/ssh/sshd_config
sed -i 's/#ClientAliveCountMax 3/ClientAliveCountMax 2/' /etc/ssh/sshd_config

# Restart SSH service
systemctl restart sshd

# Configure fail2ban for SSH protection
cat > /etc/fail2ban/jail.local << 'EOF'
[DEFAULT]
bantime = 3600
findtime = 600
maxretry = 3

[sshd]
enabled = true
port = ssh
logpath = /var/log/secure
maxretry = 3
bantime = 3600
EOF

systemctl enable fail2ban
systemctl start fail2ban

# Configure CloudWatch Logs agent
cat > /etc/awslogs/awslogs.conf << 'EOF'
[general]
state_file = /var/lib/awslogs/agent-state

[/var/log/secure]
file = /var/log/secure
log_group_name = /aws/ec2/bastion
log_stream_name = {instance_id}/secure
datetime_format = %b %d %H:%M:%S

[/var/log/messages]
file = /var/log/messages
log_group_name = /aws/ec2/bastion
log_stream_name = {instance_id}/messages
datetime_format = %b %d %H:%M:%S
EOF

# Set region for CloudWatch Logs
REGION=$(curl -s http://169.254.169.254/latest/meta-data/placement/availability-zone | sed 's/.$//')
sed -i "s/region = us-east-1/region = $REGION/" /etc/awslogs/awscli.conf

# Start CloudWatch Logs agent
systemctl enable awslogsd
systemctl start awslogsd

# Configure system logging
cat >> /etc/rsyslog.conf << 'EOF'
# Log SSH connections
auth,authpriv.*                  /var/log/secure
EOF

systemctl restart rsyslog

# Set timezone
timedatectl set-timezone UTC

# Create banner
cat > /etc/ssh/banner << 'EOF'
***************************************************************************
                            NOTICE TO USERS

This computer system is the private property of the organization.
It is for authorized use only. Users (authorized or unauthorized) have no
explicit or implicit expectation of privacy. Any or all uses of this system
and all files on this system may be intercepted, monitored, recorded,
copied, audited, inspected, and disclosed to authorized personnel and law
enforcement. By using this system, the user consents to such interception,
monitoring, recording, copying, auditing, inspection, and disclosure at the
discretion of authorized personnel.
***************************************************************************
EOF

# Add banner to SSH config
echo "Banner /etc/ssh/banner" >> /etc/ssh/sshd_config
systemctl restart sshd

# Create a log entry
echo "Bastion host setup completed at $(date)" >> /var/log/bastion-setup.log

# Install Session Manager agent for additional secure access
yum install -y https://s3.amazonaws.com/ec2-downloads-windows/SSMAgent/latest/linux_amd64/amazon-ssm-agent.rpm
systemctl enable amazon-ssm-agent
systemctl start amazon-ssm-agent
#!/bin/bash

# NAT Instance User Data Script
# This script configures the instance to act as a NAT

# Update the system
yum update -y

# Install necessary packages
yum install -y aws-cli

# Enable IP forwarding
echo 'net.ipv4.ip_forward = 1' >> /etc/sysctl.conf
sysctl -p /etc/sysctl.conf

# Configure iptables for NAT
/sbin/iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE
/sbin/iptables -F FORWARD

# Allow forwarding for VPC CIDR
/sbin/iptables -A FORWARD -i eth0 -o eth0 -m state --state RELATED,ESTABLISHED -j ACCEPT
/sbin/iptables -A FORWARD -s ${vpc_cidr} -o eth0 -j ACCEPT

# Save iptables rules
/sbin/service iptables save

# Ensure iptables starts on boot
/sbin/chkconfig iptables on

# Install CloudWatch agent for monitoring
wget https://s3.amazonaws.com/amazoncloudwatch-agent/amazon_linux/amd64/latest/amazon-cloudwatch-agent.rpm
rpm -U ./amazon-cloudwatch-agent.rpm

# Configure automatic security updates
yum install -y yum-cron
systemctl enable yum-cron
systemctl start yum-cron

# Set timezone
timedatectl set-timezone UTC

# Create a log entry
echo "NAT instance setup completed at $(date)" >> /var/log/nat-setup.log
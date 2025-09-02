#!/bin/bash

# Simple Desktop Environment Deployment
# Just works - no complex menus, no failures

set -e

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${BLUE}🚀 Desktop Environment Deployment${NC}"
echo "=================================="
echo

# Get target info
read -p "Target host IP: " TARGET_HOST
read -p "SSH username [abd]: " SSH_USER
SSH_USER=${SSH_USER:-abd}
read -s -p "SSH password: " SSH_PASSWORD
echo
echo

# Validate inputs
if [[ -z "$TARGET_HOST" || -z "$SSH_PASSWORD" ]]; then
    echo -e "${RED}❌ Target host and password are required${NC}"
    exit 1
fi

# Choose deployment type
echo "Choose deployment type:"
echo "  1) Single-user (one person at a time)"
echo "  2) Multi-user (multiple people simultaneously)"
read -p "Enter choice (1 or 2) [2]: " DEPLOY_CHOICE
DEPLOY_CHOICE=${DEPLOY_CHOICE:-2}

if [[ "$DEPLOY_CHOICE" == "1" ]]; then
    DEPLOYMENT_TYPE="single-user"
    echo -e "${BLUE}ℹ️  Selected: Single-user environment${NC}"
else
    DEPLOYMENT_TYPE="multi-user"
    echo -e "${BLUE}ℹ️  Selected: Multi-user environment${NC}"
fi

echo -e "${BLUE}ℹ️  Configuration:${NC}"
echo "  Target: $TARGET_HOST"
echo "  User: $SSH_USER"
echo "  Type: $DEPLOYMENT_TYPE"
echo

# Check sshpass
if ! command -v sshpass >/dev/null 2>&1; then
    echo -e "${RED}❌ sshpass not found${NC}"
    echo "Please install it first:"
    echo "  sudo apt install sshpass"
    exit 1
fi

# Test connection
echo -e "${BLUE}ℹ️  Testing connection...${NC}"
if sshpass -p "$SSH_PASSWORD" ssh -o ConnectTimeout=10 -o StrictHostKeyChecking=no "$SSH_USER@$TARGET_HOST" "echo 'OK'" >/dev/null 2>&1; then
    echo -e "${GREEN}✅ Connection successful${NC}"
else
    echo -e "${RED}❌ Connection failed${NC}"
    echo "Please check:"
    echo "  - Target host IP: $TARGET_HOST"
    echo "  - SSH username: $SSH_USER"
    echo "  - SSH password"
    echo "  - SSH service running on target"
    exit 1
fi

# Create inventory
echo -e "${BLUE}ℹ️  Creating deployment configuration...${NC}"
cat > /tmp/deploy-inventory.yml << EOF
---
all:
  children:
    desktop_environments:
      hosts:
        target-host:
          ansible_host: $TARGET_HOST
          ansible_user: $SSH_USER
          ansible_ssh_pass: $SSH_PASSWORD
          ansible_ssh_common_args: '-o StrictHostKeyChecking=no'
      vars:
        deployment_type: "$DEPLOYMENT_TYPE"
        enable_docker: false
        enable_active_directory: false
        enable_nfs_client: false
        enable_xrdp: true
        enable_session_manager: false
        enable_load_detector: false
        system_locale: "en_US.UTF-8"
        system_timezone: "Etc/UTC"
        desktop_environment: "gnome"
        display_manager: "gdm3"
        xrdp_port: 3389
        xrdp_listen_address: "0.0.0.0"
EOF

echo -e "${GREEN}✅ Configuration ready${NC}"

# Deploy
echo
echo -e "${YELLOW}⚠️  Starting deployment (this takes 10-20 minutes)...${NC}"
echo

if ANSIBLE_CONFIG=config/ansible.cfg ansible-playbook -i /tmp/deploy-inventory.yml deployment/site.yml --tags "base,desktop,xrdp" -v --extra-vars "ansible_become_pass=$SSH_PASSWORD"; then
    echo
    echo -e "${GREEN}🎉 DEPLOYMENT SUCCESSFUL!${NC}"
    echo
    echo "Your desktop environment is ready:"
    echo "  🖥️  RDP Address: $TARGET_HOST:3389"
    echo "  👤 Username: $SSH_USER (or any user on target system)"
    echo "  🔑 Password: User's password"
    echo
    echo "Connect using:"
    echo "  • Windows: Remote Desktop Connection"
    echo "  • Linux: remmina"
    echo "  • macOS: Microsoft Remote Desktop"
    echo
else
    echo -e "${RED}❌ Deployment failed!${NC}"
    echo "Check the error messages above"
    exit 1
fi

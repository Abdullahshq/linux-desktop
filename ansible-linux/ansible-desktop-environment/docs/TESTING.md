# Testing Guide for Ansible Desktop Environment

This guide provides comprehensive instructions for testing the Ansible desktop environment deployment in virtual machines.

## Prerequisites

### Host System Requirements

- **Operating System**: Linux (Ubuntu 20.04+ recommended) or macOS
- **Memory**: At least 8GB RAM (16GB recommended for multiple VMs)
- **Storage**: 50GB+ free space
- **Virtualization**: VirtualBox, VMware, or KVM/QEMU
- **Network**: Internet access for package downloads

### Software Requirements

```bash
# Install Ansible
sudo apt update
sudo apt install ansible python3-pip

# Install additional Python packages
pip3 install ansible-core jinja2 pyyaml

# Verify installation
ansible --version
```

## VM Setup

### 1. Create Test Virtual Machines

**VM Specifications (per VM):**
- **OS**: Ubuntu 22.04 LTS Server
- **Memory**: 4GB RAM minimum (8GB recommended)
- **Storage**: 20GB disk space
- **Network**: Bridged or NAT with port forwarding
- **CPU**: 2 cores minimum

**Network Configuration:**
```bash
# Configure static IP (example for VM1)
sudo nano /etc/netplan/00-installer-config.yaml

network:
  version: 2
  ethernets:
    enp0s3:
      dhcp4: false
      addresses:
        - 192.168.1.100/24
      gateway4: 192.168.1.1
      nameservers:
        addresses: [8.8.8.8, 8.8.4.4]

sudo netplan apply
```

### 2. Prepare VMs for Ansible

```bash
# On each VM, enable SSH and create ansible user
sudo apt update
sudo apt install openssh-server python3 python3-pip

# Enable root SSH (for testing only)
sudo sed -i 's/#PermitRootLogin prohibit-password/PermitRootLogin yes/' /etc/ssh/sshd_config
sudo systemctl restart ssh

# Set root password
sudo passwd root

# Or create ansible user with sudo privileges
sudo useradd -m -s /bin/bash ansible
sudo usermod -aG sudo ansible
sudo passwd ansible

# Configure SSH key authentication
ssh-copy-id root@192.168.1.100
ssh-copy-id root@192.168.1.101
```

## Environment Setup

### 1. Clone and Configure Project

```bash
# Navigate to the project directory
cd ansible-desktop-environment

# Copy and edit inventory
cp inventory/hosts.yml inventory/hosts.yml.backup
nano inventory/hosts.yml
```

### 2. Configure Test Environment

**Edit `inventory/hosts.yml`:**
```yaml
all:
  children:
    desktop_environments:
      hosts:
        test-desktop-01:
          ansible_host: 192.168.1.100
          ansible_user: root
        test-desktop-02:
          ansible_host: 192.168.1.101
          ansible_user: root
      vars:
        # Test environment settings
        krb_realm: "TESTDOMAIN.LOCAL"
        workgroup: "TESTDOMAIN"
        local_admin_username: "testadmin"
        
        # Disable AD for initial testing
        enable_ad_join: false
        
        # Test credentials (use vault in production)
        ad_machine_join_acct:
          user: "testjoin"
          pass: "TestPassword123"
```

**Create test variables file:**
```bash
cat > inventory/group_vars/test.yml << EOF
---
# Test environment overrides
system_idle_time: 7200  # 2 hours for testing
enable_docker: true
enable_session_manager: true
enable_load_detector: true

# Disable AD integration for initial tests
krb_realm: ""
nfs_server: ""
EOF
```

## Testing Procedures

### 1. Connectivity Test

```bash
# Test Ansible connectivity
ansible all -m ping

# Test sudo access
ansible all -m shell -a "whoami" --become

# Gather system facts
ansible all -m setup | grep ansible_distribution
```

### 2. Dry Run Deployment

```bash
# Run in check mode (dry run)
ansible-playbook site.yml --check --diff

# Run specific roles in check mode
ansible-playbook site.yml --check --tags "base,desktop"

# Test specific hosts
ansible-playbook site.yml --check --limit "test-desktop-01"
```

### 3. Staged Deployment

```bash
# Deploy base system only
ansible-playbook site.yml --tags "base"

# Deploy desktop environment
ansible-playbook site.yml --tags "desktop"

# Deploy XRDP server
ansible-playbook site.yml --tags "xrdp"

# Deploy session management
ansible-playbook site.yml --tags "session,load"

# Deploy Docker (if enabled)
ansible-playbook site.yml --tags "docker"
```

### 4. Full Deployment Test

```bash
# Deploy complete environment
ansible-playbook site.yml

# Deploy with verbose output
ansible-playbook site.yml -vv

# Deploy to specific host
ansible-playbook site.yml --limit "test-desktop-01"
```

## Verification Tests

### 1. Service Status Verification

```bash
# Check all services
ansible all -m shell -a "systemctl status xrdp apporto-session-manager apporto-load-detector" --become

# Check listening ports
ansible all -m shell -a "netstat -tlnp | grep -E ':(3389|5000|3332)'"

# Check process status
ansible all -m shell -a "ps aux | grep -E '(xrdp|gunicorn|python3.*load-detector)'"
```

### 2. Application Testing

```bash
# Test session manager API
ansible all -m uri -a "url=http://localhost:5000/current-sessions"

# Test load detector API
ansible all -m uri -a "url=http://localhost:3332/"

# Test HAProxy check agent
ansible all -m shell -a "python3 /usr/local/apporto/scripts/haproxy-check-agent.py"
```

### 3. Desktop Environment Testing

**From your host machine:**
```bash
# Test RDP connection (install rdesktop or use GUI RDP client)
sudo apt install rdesktop
rdesktop -u testuser -p testpass 192.168.1.100:3389

# Or use xfreerdp
sudo apt install freerdp2-x11
xfreerdp /u:testuser /p:testpass /v:192.168.1.100:3389
```

### 4. Docker Testing (if enabled)

```bash
# Test Docker functionality
ansible all -m shell -a "docker --version" --become

# Test user Docker instances
ansible all -m shell -a "systemctl status docker@testuser" --become

# Test Docker Compose
ansible all -m shell -a "docker-compose --version"
```

## Automated Testing Scripts

### 1. Create Test Script

```bash
cat > test-deployment.sh << 'EOF'
#!/bin/bash

set -e

echo "=== Ansible Desktop Environment Test Suite ==="

# Test 1: Connectivity
echo "Testing connectivity..."
ansible all -m ping

# Test 2: Dry run
echo "Running dry run..."
ansible-playbook site.yml --check

# Test 3: Deploy base system
echo "Deploying base system..."
ansible-playbook site.yml --tags "base"

# Test 4: Deploy desktop
echo "Deploying desktop environment..."
ansible-playbook site.yml --tags "desktop,xrdp"

# Test 5: Deploy services
echo "Deploying services..."
ansible-playbook site.yml --tags "session,load,hooks"

# Test 6: Verify services
echo "Verifying services..."
ansible all -m shell -a "systemctl is-active xrdp apporto-session-manager"

# Test 7: Test APIs
echo "Testing APIs..."
sleep 10  # Wait for services to start
ansible all -m uri -a "url=http://localhost:5000/current-sessions" || echo "Session manager not ready"
ansible all -m uri -a "url=http://localhost:3332/" || echo "Load detector not ready"

echo "=== Test Suite Complete ==="
EOF

chmod +x test-deployment.sh
```

### 2. Run Automated Tests

```bash
# Run full test suite
./test-deployment.sh

# Run with logging
./test-deployment.sh 2>&1 | tee test-results.log
```

## Performance Testing

### 1. Load Testing

```bash
# Test multiple concurrent RDP sessions
for i in {1..5}; do
    xfreerdp /u:testuser$i /p:testpass /v:192.168.1.100:3389 &
done

# Monitor system resources
ansible all -m shell -a "top -bn1 | head -20"
ansible all -m shell -a "free -h"
ansible all -m shell -a "df -h"
```

### 2. Session Management Testing

```bash
# Test session timeout
curl http://192.168.1.100:5000/current-sessions

# Test forced logout
curl -X POST http://192.168.1.100:5000/logoff-session/testuser
```

## Troubleshooting

### Common Issues and Solutions

1. **Ansible Connection Failed**
   ```bash
   # Check SSH connectivity
   ssh root@192.168.1.100
   
   # Verify SSH key
   ssh-add -l
   ```

2. **Package Installation Failed**
   ```bash
   # Update package cache manually
   ansible all -m apt -a "update_cache=yes" --become
   ```

3. **Service Start Failed**
   ```bash
   # Check service logs
   ansible all -m shell -a "journalctl -u xrdp -n 50" --become
   ```

4. **RDP Connection Failed**
   ```bash
   # Check firewall
   ansible all -m shell -a "ufw status" --become
   
   # Check XRDP status
   ansible all -m shell -a "systemctl status xrdp" --become
   ```

### Log Collection

```bash
# Collect all relevant logs
ansible all -m shell -a "tar -czf /tmp/logs.tar.gz /var/log/xrdp* /var/log/syslog" --become
ansible all -m fetch -a "src=/tmp/logs.tar.gz dest=./logs/"
```

## Cleanup

### 1. Reset Test Environment

```bash
# Stop all services
ansible all -m systemd -a "name=xrdp state=stopped" --become
ansible all -m systemd -a "name=apporto-session-manager state=stopped" --become

# Remove installed packages (optional)
ansible all -m apt -a "name=xrdp,ubuntu-desktop state=absent autoremove=yes" --become

# Clean up files
ansible all -m file -a "path=/usr/local/apporto state=absent" --become
```

### 2. VM Snapshot Management

```bash
# Create snapshot before testing
VBoxManage snapshot "test-desktop-01" take "pre-ansible-test"

# Restore snapshot after testing
VBoxManage snapshot "test-desktop-01" restore "pre-ansible-test"
```

## Continuous Integration

For automated testing in CI/CD pipelines:

```yaml
# .github/workflows/test.yml example
name: Test Ansible Desktop Environment
on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v2
      - name: Setup Ansible
        run: pip install ansible
      - name: Syntax Check
        run: ansible-playbook site.yml --syntax-check
      - name: Lint Check
        run: ansible-lint site.yml
```

This comprehensive testing guide ensures reliable deployment and validation of your Ansible desktop environment.

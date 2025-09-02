# Ansible Desktop Environment - One-Command Deployment

Deploy complete Linux desktop environments with a single command! This project provides automated deployment of GNOME desktop environments with optional features like Docker, Active Directory, and remote access.

## 🚀 Single-Command Deployment Options

### **⚡ Quick Deploy (Recommended)**
```bash
# Multi-user environment (default)
make quick-deploy TARGET=192.168.1.100

# Single-user environment
make quick-single TARGET=192.168.1.100

# Multi-user with Docker
make quick-deploy TARGET=192.168.1.100 DOCKER=true

# Full-featured deployment (everything enabled)
make deploy-full TARGET=192.168.1.100
```

### **🎯 Direct Script Usage**
```bash
# Quick multi-user deployment
./quick-deploy.sh -t 192.168.1.100 --quick

# Single-user with Docker
./quick-deploy.sh -t 192.168.1.100 -s -d --quick

# Multi-user with all features
./quick-deploy.sh -t 192.168.1.100 -m -d -a -n --auto-install

# Show all options
./quick-deploy.sh --help
```

## 📋 What Gets Deployed

### **🖥️ Multi-User Environment (Default)**
- **GNOME Desktop Environment** - Full Ubuntu desktop
- **XRDP Server** - Remote desktop access (port 3389)
- **Session Manager** - User session management (port 5000)
- **Load Detector** - System monitoring (port 3332)
- **Auto-shutdown** - Idle session cleanup
- **HAProxy Integration** - Load balancing support

### **🏠 Single-User Environment**
- **GNOME Desktop Environment** - Local desktop only
- **No remote access services** - Lighter footprint
- **Optional Docker support**
- **Optimized for single user**

### **🐳 Optional Features**
- **Docker** - User-namespaced containers
- **Active Directory** - Domain authentication
- **NFS Client** - Network file system support

## 🎛️ Command Options

### **Make Commands**
| Command | Description | Example |
|---------|-------------|---------|
| `quick-deploy` | Quick deployment with options | `make quick-deploy TARGET=192.168.1.100 DOCKER=true` |
| `auto-deploy` | Auto-install dependencies | `make auto-deploy TARGET=192.168.1.100` |
| `quick-single` | Single-user environment | `make quick-single TARGET=192.168.1.100` |
| `quick-multi` | Multi-user environment | `make quick-multi TARGET=192.168.1.100` |
| `deploy-full` | All features enabled | `make deploy-full TARGET=192.168.1.100` |

### **Script Options**
| Option | Description | Example |
|--------|-------------|---------|
| `-t, --target` | Target host IP (required) | `-t 192.168.1.100` |
| `-s, --single-user` | Single-user environment | `-s` |
| `-m, --multi-user` | Multi-user environment | `-m` |
| `-d, --docker` | Enable Docker | `-d` |
| `-a, --active-directory` | Enable AD integration | `-a` |
| `-n, --nfs` | Enable NFS client | `-n` |
| `--quick` | Minimal prompts | `--quick` |
| `--auto-install` | Auto-install dependencies | `--auto-install` |

## 🔧 Prerequisites

### **Control Machine (Your Computer)**
- Linux, macOS, or WSL2
- Python 3.6+
- SSH client

### **Target Machine (Where Desktop Will Be Installed)**
- Ubuntu 22.04 LTS (recommended)
- SSH server running
- Root access or sudo user
- Internet connection
- Minimum 4GB RAM, 20GB disk

## ⚡ Quick Start Examples

### **Example 1: Basic Multi-User Desktop**
```bash
# Deploy multi-user desktop environment
make quick-deploy TARGET=192.168.1.100

# Connect via RDP
# Use any RDP client to connect to 192.168.1.100:3389
```

### **Example 2: Single-User with Docker**
```bash
# Deploy single-user desktop with Docker
make quick-single TARGET=192.168.1.100 DOCKER=true

# Log in locally to the target machine
# Docker will be available for the user
```

### **Example 3: Full Enterprise Setup**
```bash
# Deploy with all enterprise features
make deploy-full TARGET=192.168.1.100

# This includes:
# - Multi-user desktop
# - Docker support
# - Active Directory integration
# - NFS client
# - All monitoring and management services
```

### **Example 4: Custom Configuration**
```bash
# Use the script directly for maximum control
./quick-deploy.sh \
  --target 192.168.1.100 \
  --multi-user \
  --docker \
  --active-directory \
  --auto-install \
  --quick
```

## 🎯 Deployment Process

When you run any deployment command, here's what happens:

1. **🔍 Dependency Check** - Installs Ansible and required packages
2. **📝 Inventory Creation** - Generates configuration for your target
3. **🔗 Connectivity Test** - Verifies SSH access to target host
4. **🚀 Deployment** - Runs the full Ansible playbook (15-30 minutes)
5. **✅ Completion** - Shows connection details and next steps

## 🛠️ Troubleshooting

### **Common Issues**

**SSH Connection Failed:**
```bash
# Test SSH manually
ssh root@192.168.1.100

# Check if SSH key is loaded
ssh-add -l

# Generate SSH key if needed
ssh-keygen -t rsa -b 4096
ssh-copy-id root@192.168.1.100
```

**Target Host Not Reachable:**
```bash
# Test network connectivity
ping 192.168.1.100

# Check if SSH service is running on target
nmap -p 22 192.168.1.100
```

**Permission Denied:**
```bash
# Ensure user has sudo access
ssh root@192.168.1.100 "sudo whoami"

# Or use a sudo user instead of root
./quick-deploy.sh -t 192.168.1.100 -u ubuntu --quick
```

## 📚 Advanced Usage

### **Custom SSH Configuration**
```bash
# Use custom SSH user and key
./quick-deploy.sh \
  --target 192.168.1.100 \
  --user ubuntu \
  --key ~/.ssh/my-custom-key \
  --quick
```

### **Skip Tests (Faster Deployment)**
```bash
# Skip connectivity tests
./quick-deploy.sh -t 192.168.1.100 --skip-tests --quick
```

### **Manual Dependency Installation**
```bash
# Install dependencies manually first
sudo apt update
sudo apt install -y ansible python3-pip
pip3 install --user jinja2 pyyaml

# Then deploy without auto-install
./quick-deploy.sh -t 192.168.1.100 --quick
```

## 🎉 Success! What's Next?

After successful deployment:

### **Multi-User Environment:**
1. **Connect via RDP**: Use any RDP client to connect to `TARGET_IP:3389`
2. **Monitor Sessions**: Visit `http://TARGET_IP:5000` for session management
3. **Check System Load**: Visit `http://TARGET_IP:3332` for load monitoring

### **Single-User Environment:**
1. **Log in locally** to the target machine
2. **Enjoy GNOME desktop** - fully configured and ready to use
3. **Use Docker** (if enabled) - `docker run hello-world`

## 🔄 Project Structure

This organized project includes:
- **`config/`** - All configuration files
- **`deployment/`** - Playbooks and deployment scripts
- **`roles/`** - Ansible roles for each component
- **`tools/`** - Testing and maintenance utilities
- **`docs/`** - Comprehensive documentation
- **`examples/`** - Example configurations

---

**🚀 Ready to deploy? Just run:**
```bash
make quick-deploy TARGET=YOUR_TARGET_IP
```

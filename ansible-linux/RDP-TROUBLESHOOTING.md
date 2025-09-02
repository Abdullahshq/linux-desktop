# RDP Connection Troubleshooting Guide

## 🚨 **Current Issue: Cannot RDP to Deployed System**

Based on your test results, the deployment succeeded but RDP connection is failing. Here's how to diagnose and fix it.

## 🔍 **Step 1: Check Target Host Status**

### **Is the target host reachable?**
```bash
# Test basic connectivity
ping 192.168.122.246

# Test SSH connectivity
ssh root@192.168.122.246 "echo 'SSH works'"
```

**If SSH fails with "Connection refused":**
- Target host may be down
- SSH service not running
- Firewall blocking port 22

## 🔍 **Step 2: Check SSH Access First**

SSH must work before RDP can work. Fix SSH first:

### **On the target host (if you have console access):**
```bash
# Check SSH service
sudo systemctl status ssh
sudo systemctl start ssh
sudo systemctl enable ssh

# Check firewall
sudo ufw status
sudo ufw allow ssh
sudo ufw allow 3389/tcp  # For RDP
```

### **If you can't access the target host:**
- Use VM console (VirtualBox, VMware, etc.)
- Use physical console access
- Check if VM is running

## 🔍 **Step 3: Check XRDP Service (once SSH works)**

```bash
# SSH into target host
ssh root@192.168.122.246

# Check XRDP service status
systemctl status xrdp

# If not running, start it
systemctl start xrdp
systemctl enable xrdp

# Check if XRDP is listening on port 3389
netstat -tlnp | grep 3389
# or
ss -tlnp | grep 3389
```

## 🔍 **Step 4: Check Firewall Settings**

```bash
# On target host, check firewall
ufw status

# Allow RDP port
ufw allow 3389/tcp

# Or disable firewall temporarily for testing
ufw disable
```

## 🔍 **Step 5: Check Desktop Environment**

```bash
# Check if desktop environment is installed
dpkg -l | grep -E "(gnome|xfce|kde)"

# Check if display manager is running
systemctl status gdm3
# or
systemctl status lightdm
```

## 🔍 **Step 6: Test RDP Connection**

### **From Windows:**
```
mstsc
# Enter: 192.168.122.246:3389
```

### **From Linux:**
```bash
# Install RDP client
sudo apt install remmina
# or
sudo apt install freerdp2-x11

# Connect
xfreerdp /v:192.168.122.246:3389 /u:username
```

### **From macOS:**
- Install Microsoft Remote Desktop from App Store
- Connect to 192.168.122.246:3389

## 🛠️ **Quick Fix Commands**

Run these on the target host to fix common issues:

```bash
# Fix SSH and RDP services
sudo systemctl start ssh
sudo systemctl enable ssh
sudo systemctl start xrdp
sudo systemctl enable xrdp

# Fix firewall
sudo ufw allow ssh
sudo ufw allow 3389/tcp

# Fix desktop environment (if missing)
sudo apt update
sudo apt install ubuntu-desktop-minimal
sudo systemctl start gdm3
sudo systemctl enable gdm3

# Restart XRDP after desktop install
sudo systemctl restart xrdp
```

## 🔧 **Re-run Deployment with Fixes**

If the deployment didn't complete properly, you can re-run it:

```bash
# Clean up and re-deploy
make clean
make deploy

# Or just run the Ansible playbook directly
ansible-playbook -i /tmp/simple-deploy-inventory.yml deployment/site.yml -v
```

## 📋 **Diagnostic Commands**

Run these to gather information for troubleshooting:

```bash
# On target host:
echo "=== System Status ==="
systemctl status ssh xrdp gdm3

echo "=== Network Status ==="
netstat -tlnp | grep -E "(22|3389)"

echo "=== Firewall Status ==="
ufw status

echo "=== Desktop Packages ==="
dpkg -l | grep -E "(gnome|xrdp|ubuntu-desktop)"

echo "=== XRDP Logs ==="
tail -20 /var/log/xrdp.log
tail -20 /var/log/xrdp-sesman.log
```

## 🎯 **Most Common Issues & Solutions**

### **1. SSH Connection Refused**
**Cause:** SSH service not running or firewall blocking
**Fix:** 
```bash
sudo systemctl start ssh
sudo ufw allow ssh
```

### **2. RDP Port Not Open**
**Cause:** XRDP not running or firewall blocking port 3389
**Fix:**
```bash
sudo systemctl start xrdp
sudo ufw allow 3389/tcp
```

### **3. No Desktop Environment**
**Cause:** Desktop packages not installed
**Fix:**
```bash
sudo apt install ubuntu-desktop-minimal
sudo systemctl start gdm3
```

### **4. XRDP Authentication Failed**
**Cause:** User account issues
**Fix:**
```bash
# Create/fix user account
sudo adduser testuser
sudo usermod -aG sudo testuser
```

### **5. Black Screen on RDP**
**Cause:** Desktop session issues
**Fix:**
```bash
# Restart display manager
sudo systemctl restart gdm3
sudo systemctl restart xrdp
```

## 🚀 **Quick Test Sequence**

1. **Test connectivity:** `ping 192.168.122.246`
2. **Test SSH:** `ssh root@192.168.122.246`
3. **Check XRDP:** `ssh root@192.168.122.246 "systemctl status xrdp"`
4. **Test RDP:** Use RDP client to connect to `192.168.122.246:3389`

## 📞 **If Still Not Working**

1. **Check deployment logs:** `make logs`
2. **Re-run deployment:** `make deploy`
3. **Check Ansible inventory:** `cat /tmp/simple-deploy-inventory.yml`
4. **Verify target host is correct VM/server**

---

**🎯 Most likely issue: SSH service not running on target host. Fix SSH first, then RDP will work.**

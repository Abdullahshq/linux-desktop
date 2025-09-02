# Group Variables Configuration Guide

This directory contains the organized configuration files for the Ansible Desktop Environment project. The configuration has been restructured for better maintainability and easier management.

## 📁 File Structure

```
group_vars/
├── README.md                    # This file - configuration guide
├── all.yml                     # Core system settings and defaults
├── packages.yml                # All package definitions by category
├── directories.yml             # Directory structures and paths
├── services.yml                # Service configurations and settings
└── desktop_environments.yml    # Desktop-specific group settings
```

## 🎯 Configuration Philosophy

### **Separation of Concerns**
Each file has a specific purpose:
- **`all.yml`**: Global defaults and core system settings
- **`packages.yml`**: Package lists organized by functionality
- **`directories.yml`**: Directory structures with permissions
- **`services.yml`**: Service definitions and configurations
- **`desktop_environments.yml`**: Desktop group-specific overrides

### **Hierarchical Configuration**
Configuration follows Ansible's variable precedence:
1. **Global defaults** (`all.yml`)
2. **Group settings** (`desktop_environments.yml`)
3. **Host-specific** (`host_vars/hostname.yml`)

## 📋 Configuration Files Explained

### **all.yml - Global Configuration**
Contains system-wide defaults that apply to all hosts:
```yaml
# System defaults
system_locale: "en_US.UTF-8"
desktop_environment: "gnome"

# Feature flags (global defaults)
enable_docker: false
enable_session_manager: false
```

### **packages.yml - Package Management**
Organized package lists by category:
```yaml
# Core system packages
base_packages: [...]

# Desktop environment packages  
desktop_packages: [...]

# Service-specific packages
session_manager_packages: [...]
```

### **directories.yml - Directory Structure**
Directory definitions with permissions:
```yaml
# Application directories
apporto_base_directories:
  - path: /etc/apporto
    owner: root
    group: root
    mode: '0755'
```

### **services.yml - Service Configuration**
Service definitions and settings:
```yaml
# Service configurations
session_manager_service:
  name: apporto-session-manager
  port: 5000
  enabled: true
```

### **desktop_environments.yml - Group Settings**
Desktop-specific configuration overrides:
```yaml
# Group-specific settings
deployment_type: "multi-user"
enable_xrdp: true
max_concurrent_users: 10
```

## 🔧 How to Customize

### **Adding New Packages**
Edit `packages.yml`:
```yaml
# Add to existing category
desktop_packages:
  - firefox
  - your-new-package    # Add here

# Or create new category
custom_packages:
  - custom-app-1
  - custom-app-2
```

### **Modifying Service Settings**
Edit `services.yml`:
```yaml
# Modify existing service
session_manager_service:
  port: 5001  # Change port
  enabled: false  # Disable service
```

### **Changing Global Defaults**
Edit `all.yml`:
```yaml
# Change system defaults
desktop_session_timeout: 3600  # 1 hour instead of 30 minutes
enable_docker: true  # Enable Docker by default
```

### **Group-Specific Overrides**
Edit `desktop_environments.yml`:
```yaml
# Override for desktop group
max_concurrent_users: 20  # Increase limit
enable_active_directory: true  # Enable AD for this group
```

### **Host-Specific Settings**
Create/edit `host_vars/hostname.yml`:
```yaml
# Override for specific host
enable_docker: true
max_concurrent_users: 5
deployment_type: "single-user"
```

## 🎛️ Configuration Examples

### **Single-User Desktop Setup**
```yaml
# In host_vars/desktop-single.yml
deployment_type: "single-user"
enable_xrdp: false
enable_session_manager: false
enable_docker: true
```

### **Multi-User Environment**
```yaml
# In host_vars/desktop-multi.yml
deployment_type: "multi-user"
enable_xrdp: true
enable_session_manager: true
max_concurrent_users: 15
```

### **Docker-Enabled Desktop**
```yaml
# In host_vars/docker-desktop.yml
enable_docker: true
docker_network_cidr: "192.168.100.1/24"
docker_user_namespaced: true
```

### **Active Directory Integration**
```yaml
# In host_vars/ad-desktop.yml
enable_active_directory: true
krb_realm: "COMPANY.COM"
workgroup: "COMPANY"
```

## 🔍 Variable Lookup Order

Ansible resolves variables in this order (last wins):
1. `group_vars/all.yml` (lowest priority)
2. `group_vars/packages.yml`
3. `group_vars/directories.yml`
4. `group_vars/services.yml`
5. `group_vars/desktop_environments.yml`
6. `host_vars/hostname.yml` (highest priority)

## 🛠️ Validation

### **Check Configuration**
```bash
# View resolved variables for a host
ansible-inventory --host desktop-vm-01 --yaml

# Test configuration syntax
ansible-playbook site.yml --syntax-check

# Dry run to see what would change
ansible-playbook site.yml --check --diff
```

### **Debug Variables**
```bash
# Show specific variable values
ansible desktop_environments -m debug -a "var=base_packages"
ansible desktop_environments -m debug -a "var=deployment_type"
```

## 🚨 Important Notes

### **Backward Compatibility**
- All original Salt variables are preserved
- Existing configurations continue to work
- No changes required to existing host_vars

### **Best Practices**
- Modify group_vars for group-wide changes
- Use host_vars for host-specific overrides
- Keep packages.yml organized by functionality
- Document custom configurations

### **Common Pitfalls**
- Don't modify `all.yml` for host-specific settings
- Remember variable precedence order
- Test changes with `--check` first
- Keep related configurations together

## 📚 Quick Reference

### **Enable Docker on All Desktops**
```yaml
# In group_vars/desktop_environments.yml
enable_docker: true
```

### **Change Session Timeout**
```yaml
# In group_vars/desktop_environments.yml
desktop_session_timeout: 3600  # 1 hour
```

### **Add Custom Package**
```yaml
# In group_vars/packages.yml
base_packages:
  - existing-package
  - your-custom-package
```

### **Disable Service**
```yaml
# In group_vars/services.yml
session_manager_service:
  enabled: false
```

This organized structure makes the configuration much easier to understand, maintain, and customize while preserving all existing functionality.

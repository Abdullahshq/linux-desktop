# Ansible Desktop Environment

This project provides an Ansible-based deployment system for custom Linux desktop environments, migrated from the original Salt-based implementation. The system creates secure, managed desktop environments with XRDP remote access, Active Directory integration, and custom session management.

## Features

- **GNOME Desktop Environment** (no XFCE/LXDE/Lubuntu dependencies)
- **Dual Deployment Modes**: Single-user and Multi-user environments
- **XRDP Remote Desktop Access** via RDP protocol (multi-user mode)
- **Active Directory Integration** with Kerberos authentication
- **Session Management** with custom Flask-based web service
- **Load Detection and Monitoring** for HAProxy integration
- **User-Namespaced Docker Support** (optional)
- **NFS Home Directory Mounting**
- **Automated Session Timeout and Cleanup**
- **System Health Monitoring**
- **GUI and CLI Deployment Wizards**

## Deployment Types

### **🖥️ Multi-User Environment**
- **Purpose**: Remote desktop access for multiple concurrent users
- **Features**: XRDP server, session management, load balancing, auto-shutdown
- **Use Case**: Shared desktop environments, remote work, training labs
- **Access**: RDP clients (port 3389)

### **🏠 Single-User Environment**
- **Purpose**: Local desktop environment for single user
- **Features**: GNOME desktop, optional Docker, no remote access services
- **Use Case**: Personal workstations, development machines, local desktops
- **Access**: Local login only

## Project Structure

```
ansible-desktop-environment/
├── ansible.cfg                 # Ansible configuration
├── site.yml                   # Main deployment playbook
├── inventory/                  # Inventory and variables
│   ├── hosts.yml              # Host definitions
│   ├── group_vars/            # Group variables
│   └── host_vars/             # Host-specific variables
├── roles/                     # Ansible roles
│   ├── base-system/           # Base system configuration
│   ├── desktop-environment/   # Desktop packages and config
│   ├── xrdp-server/          # XRDP remote desktop
│   ├── active-directory/     # AD integration
│   ├── nfs-client/           # NFS client setup
│   ├── session-manager/      # Session management service
│   ├── load-detector/        # Load monitoring service
│   ├── docker-user-namespaced/ # Docker user namespacing
│   └── system-hooks/         # System startup/shutdown hooks
└── playbooks/                # Additional playbooks
    ├── desktop-only.yml      # Desktop without Docker
    └── docker-desktop.yml    # Desktop with Docker
```

## Quick Start

### **🎯 Option 1: GUI Wizard (Recommended)**
```bash
# Launch the GUI deployment wizard
make wizard
# Or directly: python3 scripts/gui-deployment-wizard.py
```

### **🎯 Option 2: Command-Line Wizard**
```bash
# Launch the interactive command-line wizard
make wizard-cli
# Or directly: ./scripts/deployment-wizard.sh
```

### **🎯 Option 3: Manual Configuration**
1. **Install Dependencies**: Install required Ansible collections
2. **Configure Inventory**: Edit `inventory/hosts.yml` with your target hosts
3. **Set Variables**: Update `inventory/group_vars/all.yml` with your environment settings
4. **Deploy**: Run the main playbook

```bash
# Install required collections
ansible-galaxy collection install -r requirements.yml
# Or use make
make install

# Deploy full desktop environment (multi-user)
ansible-playbook site.yml

# Deploy single-user desktop environment
ansible-playbook playbooks/single-user-desktop.yml

# Deploy desktop only (no Docker)
ansible-playbook playbooks/desktop-only.yml

# Deploy with Docker support
ansible-playbook playbooks/docker-desktop.yml
```

## Requirements

- **Target Systems**: Ubuntu 20.04+ or Debian 11+
- **Ansible**: Version 2.9+
- **Python**: 3.6+ on target systems
- **Network Access**: Internet access for package downloads
- **Privileges**: Root access on target systems

## Configuration

The configuration is organized into logical, manageable files for easier maintenance:

### **📁 Configuration Structure**
```
inventory/group_vars/
├── all.yml                     # Core system settings & defaults
├── packages.yml                # Package definitions by category
├── directories.yml             # Directory structures & permissions
├── services.yml                # Service configurations & ports
├── desktop_environments.yml    # Desktop group-specific settings
└── README.md                   # Detailed configuration guide
```

### **🎯 Quick Configuration**

**Basic System Settings** (`inventory/group_vars/all.yml`):
```yaml
# System defaults
system_locale: "en_US.UTF-8"
desktop_environment: "gnome"
enable_docker: false  # Global default
```

**Desktop Group Settings** (`inventory/group_vars/desktop_environments.yml`):
```yaml
# Deployment type and features
deployment_type: "multi-user"  # or "single-user"
max_concurrent_users: 10
enable_xrdp: true
```

**Host-Specific Settings** (`inventory/host_vars/hostname.yml`):
```yaml
# Per-host overrides
ansible_host: 192.168.1.100
enable_docker: true
deployment_type: "single-user"
```

**Active Directory Configuration** (`inventory/hosts.yml`):
```yaml
# AD integration settings
krb_realm: "YOURDOMAIN.COM"
workgroup: "YOURDOMAIN"
dc_server_id: "dc01"
ad_machine_join_acct:
  user: "join-account"
  pass: "{{ vault_ad_join_password }}"
```

### **📋 Configuration Benefits**

- **🎯 Organized**: Related settings grouped logically
- **🔧 Maintainable**: Easy to find and modify specific configurations
- **📚 Documented**: Each file has clear explanations
- **🔄 Flexible**: Override settings at group or host level
- **✅ Validated**: Syntax checking and variable validation

## Services

After deployment, the following services will be available:

- **XRDP Server**: Port 3389 (RDP access)
- **Session Manager**: Port 5000 (HTTP API)
- **Load Detector**: Port 3332 (HTTP API)

## Testing

See `TESTING.md` for comprehensive testing instructions.

## Migration from Salt

This project replaces the original Salt-based deployment with the following key changes:

- **Desktop Environment**: Switched from XFCE to GNOME
- **Configuration Management**: Salt states converted to Ansible roles
- **Template System**: Jinja2 templates adapted for Ansible
- **Service Management**: Systemd services managed via Ansible
- **Package Management**: APT packages managed declaratively

## Security Considerations

- All services run with appropriate user privileges
- Active Directory integration uses secure authentication
- Docker instances are user-namespaced for isolation
- Session timeouts prevent resource abuse
- System monitoring detects anomalies

## Troubleshooting

### Common Issues

1. **XRDP Connection Failed**: Check firewall and service status
2. **AD Join Failed**: Verify credentials and network connectivity
3. **Session Manager Not Starting**: Check Python dependencies
4. **Docker Issues**: Verify user namespacing setup

### Logs

- System logs: `/var/log/syslog`
- XRDP logs: `/var/log/xrdp.log`
- Session Manager: `journalctl -u apporto-session-manager`
- Load Detector: `journalctl -u apporto-load-detector`

## Contributing

1. Test changes in a virtual environment
2. Follow Ansible best practices
3. Update documentation for any new features
4. Ensure backward compatibility where possible

## License

This project maintains the same licensing as the original Salt implementation.

# Ansible Desktop Environment

A comprehensive, well-organized Ansible project for deploying custom Linux desktop environments with both single-user and multi-user support.

## 🏗️ Project Structure

```
ansible-desktop-environment/
├── 📁 config/                    # Configuration files
│   ├── ansible.cfg               # Ansible configuration
│   ├── requirements.yml          # Collection requirements
│   └── inventory/                # Host inventories and variables
├── 📁 deployment/                # Deployment components
│   ├── site.yml                  # Main deployment playbook
│   ├── playbooks/                # Specialized playbooks
│   └── wizards/                  # GUI and CLI deployment wizards
├── 📁 roles/                     # Ansible roles
│   ├── base-system/              # Core system setup
│   ├── desktop-environment/      # GNOME desktop setup
│   ├── xrdp-server/             # Remote desktop server
│   ├── active-directory/        # AD integration
│   ├── session-manager/         # Session management service
│   ├── load-detector/           # Load monitoring service
│   ├── docker-user-namespaced/  # User-isolated Docker
│   ├── nfs-client/              # NFS client setup
│   └── system-hooks/            # System startup/shutdown hooks
├── 📁 resources/                 # Static resources
│   ├── files/                   # Static files and patches
│   ├── patches/                 # System patches
│   └── templates/               # Configuration templates
├── 📁 tools/                     # Utilities and tools
│   ├── testing/                 # Testing scripts and utilities
│   ├── validation/              # Deployment validation tools
│   └── maintenance/             # Maintenance and cleanup scripts
├── 📁 docs/                      # Documentation
│   ├── guides/                  # User guides and tutorials
│   └── reference/               # Technical reference documentation
├── 📁 examples/                  # Example configurations
│   ├── single-user/             # Single-user setup examples
│   ├── multi-user/              # Multi-user setup examples
│   └── advanced/                # Advanced configuration examples
├── Makefile                     # Convenient command shortcuts
└── .gitignore                   # Git ignore rules
```

## 🚀 Quick Start

### **Option 1: GUI Wizard (Recommended)**
```bash
# Launch the graphical deployment wizard
make wizard
```

### **Option 2: Command-Line Wizard**
```bash
# Launch the interactive CLI wizard
make wizard-cli
```

### **Option 3: Manual Deployment**
```bash
# Install dependencies
make install

# Deploy multi-user environment
make deploy

# Deploy single-user environment
make deploy-single
```

## 🎯 Deployment Types

### **🖥️ Multi-User Environment**
- Remote desktop access via XRDP (port 3389)
- Session management and monitoring
- Load balancing and auto-shutdown
- Support for multiple concurrent users

### **🏠 Single-User Environment**
- Local GNOME desktop environment
- No remote access services (lighter)
- Optimized for single local user
- Optional Docker support

## 📋 Features

- **GNOME Desktop Environment** (no XFCE/LXDE/Lubuntu)
- **Dual Deployment Modes** with GUI/CLI wizards
- **Active Directory Integration** with Kerberos
- **User-Namespaced Docker Support** (optional)
- **Session Management** with Flask-based web service
- **Load Detection and Monitoring** for HAProxy
- **NFS Home Directory Mounting**
- **Automated Session Timeout and Cleanup**
- **Comprehensive Testing and Validation Tools**

## 🔧 Configuration

Configuration is organized into logical, manageable files:

- **`config/inventory/group_vars/all.yml`** - Global system defaults
- **`config/inventory/group_vars/packages.yml`** - Package definitions
- **`config/inventory/group_vars/services.yml`** - Service configurations
- **`config/inventory/group_vars/desktop_environments.yml`** - Desktop group settings
- **`config/inventory/host_vars/`** - Host-specific overrides

See `docs/guides/configuration.md` for detailed configuration instructions.

## 🧪 Testing

```bash
# Quick connectivity test
make test

# Full deployment test
make full-test

# Validate deployment
make validate
```

## 📚 Documentation

- **`docs/README.md`** - Main documentation index
- **`docs/guides/`** - Step-by-step guides
- **`docs/reference/`** - Technical reference
- **`config/inventory/group_vars/README.md`** - Configuration guide

## 🛠️ Tools

- **`tools/testing/`** - Testing utilities and scripts
- **`tools/validation/`** - Deployment validation tools
- **`tools/maintenance/`** - System maintenance scripts

## 📦 Examples

- **`examples/single-user/`** - Single-user configuration examples
- **`examples/multi-user/`** - Multi-user configuration examples
- **`examples/advanced/`** - Advanced setup examples

## 🔄 Migration from Salt

This project provides complete one-to-one compatibility with the original Salt implementation. See `docs/SALT_COMPATIBILITY.md` for details.

## 🎉 Benefits of This Organization

### **🎯 Clear Separation of Concerns**
- Configuration files separated from deployment logic
- Tools organized by purpose
- Documentation centralized and structured

### **🔧 Easy Maintenance**
- Find files quickly with logical organization
- Modify configurations without hunting through directories
- Clear separation between code, config, and documentation

### **📚 Better Documentation**
- All documentation in one place
- Examples separated by use case
- Configuration guides with the actual config files

### **🛠️ Improved Tooling**
- Testing tools grouped together
- Validation scripts easily accessible
- Maintenance utilities organized

### **🚀 Simplified Deployment**
- Wizards in dedicated directory
- Playbooks organized by purpose
- Clear entry points for different scenarios

## 🏃‍♂️ Getting Started

1. **Clone/Navigate to the project**
2. **Run the setup**: `make install`
3. **Use the wizard**: `make wizard` or `make wizard-cli`
4. **Or deploy manually**: `make deploy`

For detailed instructions, see `docs/guides/getting-started.md`.

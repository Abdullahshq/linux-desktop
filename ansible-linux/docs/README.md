# Documentation Index

Welcome to the Ansible Desktop Environment documentation. This directory contains comprehensive guides and reference materials for deploying and managing custom Linux desktop environments.

## 📚 Documentation Structure

### **📖 User Guides** (`guides/`)
Step-by-step instructions for common tasks:
- **Getting Started** - Initial setup and first deployment
- **Configuration Guide** - Detailed configuration instructions
- **Deployment Guide** - Different deployment scenarios
- **Troubleshooting Guide** - Common issues and solutions

### **📋 Reference Documentation** (`reference/`)
Technical reference materials:
- **Salt Compatibility** - Migration from Salt to Ansible
- **Testing Guide** - Comprehensive testing procedures
- **Migration Notes** - Detailed migration documentation

### **🔧 Configuration Documentation**
- **Configuration Guide** - Located in `config/inventory/group_vars/README.md`

## 🚀 Quick Links

### **For New Users**
1. [Getting Started Guide](guides/getting-started.md)
2. [Configuration Guide](../config/inventory/group_vars/README.md)
3. [Deployment Guide](guides/deployment.md)

### **For Migration from Salt**
1. [Salt Compatibility Guide](SALT_COMPATIBILITY.md)
2. [Migration Notes](MIGRATION_NOTES.md)

### **For Testing and Validation**
1. [Testing Guide](TESTING.md)
2. [Troubleshooting Guide](guides/troubleshooting.md)

## 📁 File Locations

| Document | Location | Purpose |
|----------|----------|---------|
| Main README | `../README.md` | Project overview and quick start |
| Configuration Guide | `../config/inventory/group_vars/README.md` | Variable configuration |
| Salt Compatibility | `SALT_COMPATIBILITY.md` | Migration compatibility info |
| Testing Guide | `TESTING.md` | Comprehensive testing procedures |
| Migration Notes | `MIGRATION_NOTES.md` | Detailed migration documentation |

## 🎯 Documentation by Use Case

### **🏠 Single-User Desktop Setup**
- [Getting Started](guides/getting-started.md#single-user-setup)
- [Single-User Examples](../examples/single-user/)

### **🖥️ Multi-User Environment**
- [Getting Started](guides/getting-started.md#multi-user-setup)
- [Multi-User Examples](../examples/multi-user/)

### **🐳 Docker Integration**
- [Docker Configuration](guides/docker-setup.md)
- [Docker Examples](../examples/advanced/docker/)

### **🔐 Active Directory Integration**
- [AD Setup Guide](guides/active-directory.md)
- [AD Examples](../examples/advanced/active-directory/)

## 🛠️ Tools and Utilities

### **Testing Tools**
- [Testing Scripts](../tools/testing/) - Automated testing utilities
- [Validation Tools](../tools/validation/) - Deployment validation scripts

### **Maintenance Tools**
- [Maintenance Scripts](../tools/maintenance/) - System maintenance utilities

## 🔄 Project Organization

This documentation follows the new organized project structure:

```
ansible-desktop-environment/
├── 📁 config/           # Configuration files
├── 📁 deployment/       # Deployment components  
├── 📁 roles/           # Ansible roles
├── 📁 resources/       # Static resources
├── 📁 tools/           # Utilities and tools
├── 📁 docs/            # Documentation (you are here)
└── 📁 examples/        # Example configurations
```

## 🤝 Contributing to Documentation

When adding new documentation:
1. Place user guides in `guides/`
2. Place technical reference in `reference/`
3. Update this index with links to new documents
4. Follow the existing documentation style and structure

## 📞 Getting Help

If you can't find what you're looking for:
1. Check the [Troubleshooting Guide](guides/troubleshooting.md)
2. Review the [Configuration Guide](../config/inventory/group_vars/README.md)
3. Look at relevant [Examples](../examples/)
4. Check the project's main [README](../README.md)

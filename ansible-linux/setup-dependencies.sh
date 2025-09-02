#!/bin/bash

# =============================================================================
# ANSIBLE DESKTOP ENVIRONMENT - SIMPLIFIED DEPENDENCY SETUP
# =============================================================================
# This script installs only the essential dependencies needed for deployment
# Usage: ./setup-dependencies.sh

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_header() {
    echo -e "${PURPLE}================================${NC}"
    echo -e "${PURPLE}$1${NC}"
    echo -e "${PURPLE}================================${NC}"
}

# Check if running as root
check_root() {
    if [[ $EUID -eq 0 ]]; then
        print_error "This script should not be run as root. Please run as a regular user."
        print_error "The script will use sudo when needed."
        exit 1
    fi
}

# Detect OS
detect_os() {
    if [[ -f /etc/os-release ]]; then
        . /etc/os-release
        OS=$NAME
        VER=$VERSION_ID
    else
        print_error "Cannot detect OS. This script supports Ubuntu/Debian and RHEL/CentOS."
        exit 1
    fi
    print_status "Detected OS: $OS $VER"
}

# Update package manager
update_packages() {
    print_header "UPDATING PACKAGE MANAGER"
    
    if command -v apt-get >/dev/null 2>&1; then
        print_status "Updating apt package lists..."
        sudo apt-get update
    elif command -v yum >/dev/null 2>&1; then
        print_status "Updating yum package lists..."
        sudo yum update -y
    elif command -v dnf >/dev/null 2>&1; then
        print_status "Updating dnf package lists..."
        sudo dnf update -y
    else
        print_error "No supported package manager found (apt, yum, or dnf)"
        exit 1
    fi
    
    print_success "Package manager updated"
}

# Install minimal system dependencies
install_system_deps() {
    print_header "INSTALLING MINIMAL SYSTEM DEPENDENCIES"

    if command -v apt-get >/dev/null 2>&1; then
        print_status "Installing core dependencies with apt..."
        sudo apt-get update
        sudo apt-get install -y \
            ansible \
            openssh-client \
            sshpass \
            dialog

    elif command -v yum >/dev/null 2>&1; then
        print_status "Installing core dependencies with yum..."
        sudo yum install -y \
            ansible \
            openssh-clients \
            sshpass \
            dialog

    elif command -v dnf >/dev/null 2>&1; then
        print_status "Installing core dependencies with dnf..."
        sudo dnf install -y \
            ansible \
            openssh-clients \
            sshpass \
            dialog
    else
        print_error "No supported package manager found (apt, yum, or dnf)"
        exit 1
    fi

    print_success "Core dependencies installed"
}

# Check Python dependencies (no installation needed)
check_python_deps() {
    print_header "CHECKING PYTHON DEPENDENCIES"

    # Check if Python packages are available (they should be with Ansible)
    print_status "Checking if required Python packages are available..."

    if python3 -c "import jinja2, yaml" >/dev/null 2>&1; then
        print_success "Python packages (jinja2, yaml) are available"
    else
        print_warning "Python packages not available via import, but Ansible should provide them"
    fi
}

# Install essential Ansible collections
install_ansible_collections() {
    print_header "INSTALLING ANSIBLE COLLECTIONS"

    print_status "Installing essential collections..."

    # Install from requirements file if it exists
    if [[ -f "requirements.yml" ]]; then
        print_status "Installing collections from requirements.yml..."
        ansible-galaxy collection install -r requirements.yml --force
    elif [[ -f "config/requirements.yml" ]]; then
        print_status "Installing collections from config/requirements.yml..."
        ansible-galaxy collection install -r config/requirements.yml --force
    else
        # Fallback to manual installation
        print_status "Installing community.general collection..."
        ansible-galaxy collection install community.general --force

        print_status "Installing ansible.posix collection..."
        ansible-galaxy collection install ansible.posix --force
    fi

    print_success "Ansible collections installed"
}

# Verify minimal installation
verify_installation() {
    print_header "VERIFYING INSTALLATION"

    # Check Ansible
    if command -v ansible >/dev/null 2>&1; then
        ANSIBLE_VERSION=$(ansible --version | head -n1)
        print_success "Ansible: $ANSIBLE_VERSION"
    else
        print_error "Ansible not found"
        return 1
    fi

    # Check SSH client
    if command -v ssh >/dev/null 2>&1; then
        print_success "SSH client: Available"
    else
        print_warning "SSH client: Not found"
    fi

    # Check sshpass
    if command -v sshpass >/dev/null 2>&1; then
        print_success "sshpass: Available"
    else
        print_warning "sshpass: Not found (password authentication may not work)"
    fi

    # Check dialog
    if command -v dialog >/dev/null 2>&1; then
        print_success "dialog: Available (GUI menus will work)"
    else
        print_warning "dialog: Not found (will use basic prompts)"
    fi

    # Check collections
    if ansible-galaxy collection list | grep -q "community.general" >/dev/null 2>&1; then
        print_success "community.general collection: Installed"
    else
        print_warning "community.general collection: Not found"
    fi

    if ansible-galaxy collection list | grep -q "ansible.posix" >/dev/null 2>&1; then
        print_success "ansible.posix collection: Installed"
    else
        print_warning "ansible.posix collection: Not found"
    fi
}

# Main execution
main() {
    print_header "ANSIBLE DESKTOP ENVIRONMENT - SIMPLIFIED SETUP"
    print_status "Installing minimal dependencies for deployment..."

    check_root
    detect_os
    update_packages
    install_system_deps
    check_python_deps
    install_ansible_collections
    verify_installation

    print_header "SETUP COMPLETE"
    print_success "Minimal dependencies installed successfully!"
    print_status "You can now run:"
    echo -e "  ${CYAN}make setup${NC}       - Run this setup (already done)"
    echo -e "  ${CYAN}make deploy${NC}      - Launch deployment wizard"
    echo -e "  ${CYAN}make test${NC}        - Test the installation"
    echo ""
    print_status "Next step: Run 'make deploy' to start deployment"
}

# Run main function
main "$@"

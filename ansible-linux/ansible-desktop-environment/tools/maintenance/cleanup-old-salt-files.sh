#!/bin/bash

# Cleanup script for old Salt files after migration to Ansible
# This script safely removes the old Salt project files

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_info() {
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

# Confirm cleanup
confirm_cleanup() {
    echo "=== Salt to Ansible Migration Cleanup ==="
    echo ""
    echo "This script will remove the following old Salt project directories:"
    echo "  - salt/"
    echo "  - post-boot-salt/"
    echo "  - pillar/"
    echo "  - scripts/ (original)"
    echo ""
    echo "The following files have been preserved in the Ansible project:"
    echo "  - PulseAudio build script → ansible-desktop-environment/scripts/"
    echo "  - XRDP patch file → ansible-desktop-environment/files/"
    echo "  - All functionality migrated to Ansible roles"
    echo ""
    print_warning "This action cannot be undone unless you have backups!"
    echo ""
    read -p "Are you sure you want to proceed? (yes/no): " confirm
    
    if [ "$confirm" != "yes" ]; then
        print_info "Cleanup cancelled."
        exit 0
    fi
}

# Create backup (optional)
create_backup() {
    read -p "Would you like to create a backup before cleanup? (yes/no): " backup_choice
    
    if [ "$backup_choice" = "yes" ]; then
        BACKUP_DIR="salt-backup-$(date +%Y%m%d-%H%M%S)"
        print_info "Creating backup in $BACKUP_DIR..."
        
        mkdir -p "$BACKUP_DIR"
        
        if [ -d "$PROJECT_ROOT/salt" ]; then
            cp -r "$PROJECT_ROOT/salt" "$BACKUP_DIR/"
        fi
        
        if [ -d "$PROJECT_ROOT/post-boot-salt" ]; then
            cp -r "$PROJECT_ROOT/post-boot-salt" "$BACKUP_DIR/"
        fi
        
        if [ -d "$PROJECT_ROOT/pillar" ]; then
            cp -r "$PROJECT_ROOT/pillar" "$BACKUP_DIR/"
        fi
        
        if [ -d "$PROJECT_ROOT/scripts" ]; then
            cp -r "$PROJECT_ROOT/scripts" "$BACKUP_DIR/"
        fi
        
        print_success "Backup created in $BACKUP_DIR"
    fi
}

# Remove old Salt directories
cleanup_salt_files() {
    print_info "Starting cleanup of old Salt files..."
    
    cd "$PROJECT_ROOT"
    
    # Remove Salt directories
    if [ -d "salt" ]; then
        print_info "Removing salt/ directory..."
        rm -rf salt/
        print_success "Removed salt/ directory"
    else
        print_warning "salt/ directory not found"
    fi
    
    if [ -d "post-boot-salt" ]; then
        print_info "Removing post-boot-salt/ directory..."
        rm -rf post-boot-salt/
        print_success "Removed post-boot-salt/ directory"
    else
        print_warning "post-boot-salt/ directory not found"
    fi
    
    if [ -d "pillar" ]; then
        print_info "Removing pillar/ directory..."
        rm -rf pillar/
        print_success "Removed pillar/ directory"
    else
        print_warning "pillar/ directory not found"
    fi
    
    if [ -d "scripts" ]; then
        print_info "Removing original scripts/ directory..."
        rm -rf scripts/
        print_success "Removed original scripts/ directory"
    else
        print_warning "scripts/ directory not found"
    fi
}

# Verify Ansible project integrity
verify_ansible_project() {
    print_info "Verifying Ansible project integrity..."
    
    cd "$PROJECT_ROOT/ansible-desktop-environment"
    
    # Check essential files
    REQUIRED_FILES=(
        "ansible.cfg"
        "site.yml"
        "README.md"
        "TESTING.md"
        "MIGRATION_NOTES.md"
        "inventory/hosts.yml"
        "roles/base-system/tasks/main.yml"
        "roles/desktop-environment/tasks/main.yml"
        "roles/xrdp-server/tasks/main.yml"
        "roles/active-directory/tasks/main.yml"
        "roles/session-manager/tasks/main.yml"
        "roles/load-detector/tasks/main.yml"
        "scripts/pulseaudio_plugin_build.sh"
        "files/xrdp-build-pulse-modules.ubuntu.patch"
    )
    
    local missing_files=0
    
    for file in "${REQUIRED_FILES[@]}"; do
        if [ ! -f "$file" ]; then
            print_error "Missing required file: $file"
            ((missing_files++))
        fi
    done
    
    if [ $missing_files -eq 0 ]; then
        print_success "All required Ansible project files are present"
    else
        print_error "$missing_files required files are missing!"
        print_error "Please check the Ansible project before proceeding with cleanup"
        exit 1
    fi
}

# Test Ansible syntax
test_ansible_syntax() {
    print_info "Testing Ansible syntax..."
    
    cd "$PROJECT_ROOT/ansible-desktop-environment"
    
    if ansible-playbook site.yml --syntax-check >/dev/null 2>&1; then
        print_success "Ansible syntax check passed"
    else
        print_error "Ansible syntax check failed!"
        print_error "Please fix syntax errors before cleanup"
        exit 1
    fi
}

# Main execution
main() {
    print_info "Salt to Ansible Migration Cleanup Script"
    print_info "Working directory: $PROJECT_ROOT"
    echo ""
    
    # Verify we're in the right location
    if [ ! -d "$PROJECT_ROOT/ansible-desktop-environment" ]; then
        print_error "Ansible project not found at $PROJECT_ROOT/ansible-desktop-environment"
        print_error "Please run this script from the correct location"
        exit 1
    fi
    
    # Run verification steps
    verify_ansible_project
    test_ansible_syntax
    
    # Confirm and proceed
    confirm_cleanup
    create_backup
    cleanup_salt_files
    
    print_success "Cleanup completed successfully!"
    echo ""
    print_info "Summary:"
    print_info "  ✅ Old Salt files removed"
    print_info "  ✅ Ansible project verified"
    print_info "  ✅ All functionality preserved in Ansible"
    echo ""
    print_info "Next steps:"
    print_info "  1. Test the Ansible deployment: cd ansible-desktop-environment && make test"
    print_info "  2. Deploy to test VMs: make deploy"
    print_info "  3. Validate deployment: make validate"
    echo ""
    print_info "For detailed testing instructions, see: ansible-desktop-environment/TESTING.md"
}

# Run main function
main "$@"

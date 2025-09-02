#!/bin/bash

# Setup script for Ansible Desktop Environment testing
# This script prepares the testing environment and validates prerequisites

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "=== Ansible Desktop Environment - Test Environment Setup ==="
echo "Project directory: $PROJECT_DIR"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check prerequisites
check_prerequisites() {
    print_status "Checking prerequisites..."
    
    # Check if Ansible is installed
    if ! command -v ansible &> /dev/null; then
        print_error "Ansible is not installed. Please install Ansible first."
        echo "Ubuntu/Debian: sudo apt install ansible"
        echo "CentOS/RHEL: sudo yum install ansible"
        echo "macOS: brew install ansible"
        exit 1
    fi
    
    # Check Ansible version
    ANSIBLE_VERSION=$(ansible --version | head -n1 | cut -d' ' -f2)
    print_status "Ansible version: $ANSIBLE_VERSION"
    
    # Check Python
    if ! command -v python3 &> /dev/null; then
        print_error "Python 3 is not installed."
        exit 1
    fi
    
    PYTHON_VERSION=$(python3 --version)
    print_status "Python version: $PYTHON_VERSION"
    
    # Check SSH
    if ! command -v ssh &> /dev/null; then
        print_error "SSH client is not installed."
        exit 1
    fi
    
    print_status "Prerequisites check completed successfully."
}

# Setup SSH keys
setup_ssh_keys() {
    print_status "Setting up SSH keys..."
    
    if [ ! -f ~/.ssh/id_rsa ]; then
        print_warning "SSH key not found. Generating new SSH key..."
        ssh-keygen -t rsa -b 4096 -f ~/.ssh/id_rsa -N ""
        print_status "SSH key generated: ~/.ssh/id_rsa"
    else
        print_status "SSH key already exists: ~/.ssh/id_rsa"
    fi
    
    # Start SSH agent if not running
    if [ -z "$SSH_AUTH_SOCK" ]; then
        eval "$(ssh-agent -s)"
    fi
    
    # Add key to agent
    ssh-add ~/.ssh/id_rsa 2>/dev/null || true
}

# Create test inventory
create_test_inventory() {
    print_status "Creating test inventory..."
    
    INVENTORY_FILE="$PROJECT_DIR/inventory/test-hosts.yml"
    
    cat > "$INVENTORY_FILE" << 'EOF'
---
all:
  children:
    desktop_environments:
      hosts:
        test-desktop-01:
          ansible_host: 192.168.1.100
          ansible_user: root
          ansible_ssh_private_key_file: ~/.ssh/id_rsa
        test-desktop-02:
          ansible_host: 192.168.1.101
          ansible_user: root
          ansible_ssh_private_key_file: ~/.ssh/id_rsa
      vars:
        # Test Configuration
        hostname_base: "test-desktop"
        krb_realm: "TESTDOMAIN.LOCAL"
        workgroup: "TESTDOMAIN"
        local_admin_username: "testadmin"
        system_idle_time: 7200
        
        # Disable AD integration for testing
        enable_ad_join: false
        
        # Test services
        apporto:
          linux_session_manager_port: 5000
          load_detector_port: 3332
        
        # Test credentials (use vault in production)
        ad_machine_join_acct:
          user: "testjoin"
          pass: "TestPassword123"
        
        # Feature flags for testing
        enable_docker: true
        enable_session_manager: true
        enable_load_detector: true
EOF
    
    print_status "Test inventory created: $INVENTORY_FILE"
}

# Create test configuration
create_test_config() {
    print_status "Creating test configuration..."
    
    # Create test group vars
    TEST_GROUP_VARS="$PROJECT_DIR/inventory/group_vars/test.yml"
    mkdir -p "$(dirname "$TEST_GROUP_VARS")"
    
    cat > "$TEST_GROUP_VARS" << 'EOF'
---
# Test environment overrides

# Extended timeouts for testing
system_idle_time: 7200  # 2 hours
desktop_session_timeout: 3600  # 1 hour
desktop_warning_timeout: 3300   # 55 minutes

# Test resource limits
max_concurrent_users: 5
load_detector_max_users: 10

# Disable production features for testing
disable_auto_updates: true
enable_firewall: false
enable_prtg_monitoring: false

# Test logging
log_level: "DEBUG"
log_retention_days: 1

# Test packages (minimal set)
desktop_packages:
  - firefox
  - gnome-terminal
  - gedit
  - gnome-calculator
  - ubuntu-desktop-minimal

# Skip heavy packages for faster testing
skip_packages:
  - libreoffice
  - thunderbird
  - ubuntu-restricted-extras
EOF
    
    print_status "Test configuration created: $TEST_GROUP_VARS"
}

# Create test scripts
create_test_scripts() {
    print_status "Creating test scripts..."
    
    # Quick test script
    cat > "$PROJECT_DIR/scripts/quick-test.sh" << 'EOF'
#!/bin/bash
# Quick connectivity and basic deployment test

set -e

echo "=== Quick Test Suite ==="

# Test connectivity
echo "Testing connectivity..."
ansible all -i inventory/test-hosts.yml -m ping

# Test privilege escalation
echo "Testing sudo access..."
ansible all -i inventory/test-hosts.yml -m shell -a "whoami" --become

# Dry run deployment
echo "Running deployment dry run..."
ansible-playbook -i inventory/test-hosts.yml site.yml --check --diff

echo "=== Quick test completed successfully ==="
EOF
    
    # Full test script
    cat > "$PROJECT_DIR/scripts/full-test.sh" << 'EOF'
#!/bin/bash
# Full deployment and verification test

set -e

INVENTORY="inventory/test-hosts.yml"

echo "=== Full Test Suite ==="

# Test 1: Connectivity
echo "Step 1: Testing connectivity..."
ansible all -i $INVENTORY -m ping

# Test 2: System preparation
echo "Step 2: Preparing systems..."
ansible all -i $INVENTORY -m apt -a "update_cache=yes" --become

# Test 3: Base system deployment
echo "Step 3: Deploying base system..."
ansible-playbook -i $INVENTORY site.yml --tags "base" -v

# Test 4: Desktop environment
echo "Step 4: Deploying desktop environment..."
ansible-playbook -i $INVENTORY site.yml --tags "desktop" -v

# Test 5: XRDP server
echo "Step 5: Deploying XRDP server..."
ansible-playbook -i $INVENTORY site.yml --tags "xrdp" -v

# Test 6: Services
echo "Step 6: Deploying services..."
ansible-playbook -i $INVENTORY site.yml --tags "session,load,hooks" -v

# Test 7: Verification
echo "Step 7: Verifying deployment..."
sleep 30  # Wait for services to start

# Check services
ansible all -i $INVENTORY -m shell -a "systemctl is-active xrdp" --become
ansible all -i $INVENTORY -m shell -a "systemctl is-active apporto-session-manager" --become || echo "Session manager may not be ready"

# Check ports
ansible all -i $INVENTORY -m shell -a "netstat -tlnp | grep -E ':(3389|5000|3332)'" || echo "Some services may not be listening yet"

echo "=== Full test completed ==="
EOF
    
    # Make scripts executable
    chmod +x "$PROJECT_DIR/scripts/quick-test.sh"
    chmod +x "$PROJECT_DIR/scripts/full-test.sh"
    
    print_status "Test scripts created in scripts/ directory"
}

# Validate project structure
validate_project_structure() {
    print_status "Validating project structure..."
    
    REQUIRED_FILES=(
        "ansible.cfg"
        "site.yml"
        "inventory/hosts.yml"
        "roles/base-system/tasks/main.yml"
        "roles/desktop-environment/tasks/main.yml"
        "roles/xrdp-server/tasks/main.yml"
    )
    
    for file in "${REQUIRED_FILES[@]}"; do
        if [ ! -f "$PROJECT_DIR/$file" ]; then
            print_error "Required file missing: $file"
            exit 1
        fi
    done
    
    print_status "Project structure validation completed."
}

# Test Ansible syntax
test_ansible_syntax() {
    print_status "Testing Ansible syntax..."
    
    cd "$PROJECT_DIR"
    
    # Test main playbook syntax
    ansible-playbook site.yml --syntax-check
    
    # Test additional playbooks
    if [ -d "playbooks" ]; then
        for playbook in playbooks/*.yml; do
            if [ -f "$playbook" ]; then
                ansible-playbook "$playbook" --syntax-check
            fi
        done
    fi
    
    print_status "Ansible syntax check completed successfully."
}

# Main execution
main() {
    echo "Starting test environment setup..."
    
    check_prerequisites
    setup_ssh_keys
    validate_project_structure
    create_test_inventory
    create_test_config
    create_test_scripts
    test_ansible_syntax
    
    print_status "Test environment setup completed successfully!"
    echo ""
    echo "Next steps:"
    echo "1. Configure your test VMs with IPs 192.168.1.100 and 192.168.1.101"
    echo "2. Copy SSH keys to VMs: ssh-copy-id root@192.168.1.100"
    echo "3. Run quick test: ./scripts/quick-test.sh"
    echo "4. Run full test: ./scripts/full-test.sh"
    echo ""
    echo "Test inventory file: inventory/test-hosts.yml"
    echo "Test configuration: inventory/group_vars/test.yml"
}

# Run main function
main "$@"

#!/bin/bash

# =============================================================================
# ANSIBLE DESKTOP ENVIRONMENT - ONE-COMMAND DEPLOYMENT
# =============================================================================
# This script provides a complete single-command deployment solution
# Usage: ./quick-deploy.sh [OPTIONS]

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Default values
DEPLOYMENT_TYPE="multi-user"
TARGET_HOST=""
SSH_USER="root"
SSH_KEY="~/.ssh/id_rsa"
ENABLE_DOCKER=false
ENABLE_AD=false
ENABLE_NFS=false
AUTO_INSTALL=false
SKIP_TESTS=false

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

# Function to show usage
show_usage() {
    cat << EOF
${CYAN}Ansible Desktop Environment - One-Command Deployment${NC}

${YELLOW}USAGE:${NC}
    ./quick-deploy.sh [OPTIONS]

${YELLOW}OPTIONS:${NC}
    -h, --help              Show this help message
    -t, --target HOST       Target host IP address (required)
    -u, --user USER         SSH user (default: root)
    -k, --key PATH          SSH private key path (default: ~/.ssh/id_rsa)
    -s, --single-user       Deploy single-user environment (default: multi-user)
    -m, --multi-user        Deploy multi-user environment (default)
    -d, --docker            Enable Docker support
    -a, --active-directory  Enable Active Directory integration
    -n, --nfs               Enable NFS client
    --auto-install          Auto-install dependencies without prompting
    --skip-tests            Skip connectivity tests
    --quick                 Quick deployment with minimal prompts

${YELLOW}EXAMPLES:${NC}
    # Quick multi-user deployment
    ./quick-deploy.sh -t 192.168.1.100 --quick

    # Single-user with Docker
    ./quick-deploy.sh -t 192.168.1.100 -s -d

    # Multi-user with all features
    ./quick-deploy.sh -t 192.168.1.100 -m -d -a -n

    # Auto-install everything
    ./quick-deploy.sh -t 192.168.1.100 --auto-install --quick

EOF
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            show_usage
            exit 0
            ;;
        -t|--target)
            TARGET_HOST="$2"
            shift 2
            ;;
        -u|--user)
            SSH_USER="$2"
            shift 2
            ;;
        -k|--key)
            SSH_KEY="$2"
            shift 2
            ;;
        -s|--single-user)
            DEPLOYMENT_TYPE="single-user"
            shift
            ;;
        -m|--multi-user)
            DEPLOYMENT_TYPE="multi-user"
            shift
            ;;
        -d|--docker)
            ENABLE_DOCKER=true
            shift
            ;;
        -a|--active-directory)
            ENABLE_AD=true
            shift
            ;;
        -n|--nfs)
            ENABLE_NFS=true
            shift
            ;;
        --auto-install)
            AUTO_INSTALL=true
            shift
            ;;
        --skip-tests)
            SKIP_TESTS=true
            shift
            ;;
        --quick)
            AUTO_INSTALL=true
            SKIP_TESTS=false
            shift
            ;;
        *)
            print_error "Unknown option: $1"
            show_usage
            exit 1
            ;;
    esac
done

# Validate required parameters
if [[ -z "$TARGET_HOST" ]]; then
    print_error "Target host is required. Use -t or --target option."
    show_usage
    exit 1
fi

# Main deployment function
main() {
    print_header "ANSIBLE DESKTOP ENVIRONMENT DEPLOYMENT"
    
    print_status "Configuration:"
    echo "  Target Host: $TARGET_HOST"
    echo "  SSH User: $SSH_USER"
    echo "  Deployment Type: $DEPLOYMENT_TYPE"
    echo "  Docker: $ENABLE_DOCKER"
    echo "  Active Directory: $ENABLE_AD"
    echo "  NFS: $ENABLE_NFS"
    echo ""

    # Step 1: Install dependencies
    if [[ "$AUTO_INSTALL" == "true" ]]; then
        install_dependencies
    else
        read -p "Install dependencies? (y/n): " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            install_dependencies
        fi
    fi

    # Step 2: Create inventory
    create_inventory

    # Step 3: Test connectivity
    if [[ "$SKIP_TESTS" == "false" ]]; then
        test_connectivity
    fi

    # Step 4: Deploy
    deploy_environment

    print_success "Deployment completed successfully!"
}

# Function to install dependencies
install_dependencies() {
    print_header "INSTALLING DEPENDENCIES"
    
    print_status "Installing Ansible and Python dependencies..."
    if command -v apt-get >/dev/null 2>&1; then
        sudo apt-get update
        sudo apt-get install -y ansible python3-pip sshpass
    elif command -v yum >/dev/null 2>&1; then
        sudo yum install -y ansible python3-pip sshpass
    elif command -v brew >/dev/null 2>&1; then
        brew install ansible
    else
        print_error "Please install Ansible manually for your system"
        exit 1
    fi

    print_status "Installing Python packages..."
    pip3 install --user jinja2 pyyaml

    print_status "Installing Ansible collections..."
    if [[ -f "config/requirements.yml" ]]; then
        ansible-galaxy collection install -r config/requirements.yml
    fi

    print_success "Dependencies installed successfully!"
}

# Function to create inventory
create_inventory() {
    print_header "CREATING INVENTORY"
    
    mkdir -p config/inventory/host_vars
    
    # Create temporary inventory
    cat > /tmp/quick-deploy-inventory.yml << EOF
---
all:
  children:
    desktop_environments:
      hosts:
        target-host:
          ansible_host: $TARGET_HOST
          ansible_user: $SSH_USER
          ansible_ssh_private_key_file: $SSH_KEY
      vars:
        deployment_type: "$DEPLOYMENT_TYPE"
        enable_docker: $ENABLE_DOCKER
        enable_active_directory: $ENABLE_AD
        enable_nfs_client: $ENABLE_NFS
        enable_xrdp: $([ "$DEPLOYMENT_TYPE" == "multi-user" ] && echo "true" || echo "false")
        enable_session_manager: $([ "$DEPLOYMENT_TYPE" == "multi-user" ] && echo "true" || echo "false")
        enable_load_detector: $([ "$DEPLOYMENT_TYPE" == "multi-user" ] && echo "true" || echo "false")
EOF

    print_success "Inventory created at /tmp/quick-deploy-inventory.yml"
}

# Function to test connectivity
test_connectivity() {
    print_header "TESTING CONNECTIVITY"
    
    print_status "Testing SSH connection to $TARGET_HOST..."
    if ansible all -i /tmp/quick-deploy-inventory.yml -m ping; then
        print_success "Connectivity test passed!"
    else
        print_error "Connectivity test failed!"
        print_warning "Please check:"
        echo "  1. Target host is reachable: ping $TARGET_HOST"
        echo "  2. SSH service is running on target host"
        echo "  3. SSH key is correct: $SSH_KEY"
        echo "  4. User has sudo access: $SSH_USER"
        exit 1
    fi
}

# Function to deploy environment
deploy_environment() {
    print_header "DEPLOYING DESKTOP ENVIRONMENT"
    
    print_status "Starting deployment..."
    print_status "This may take 15-30 minutes depending on your internet connection..."
    
    if ansible-playbook -i /tmp/quick-deploy-inventory.yml site.yml -v; then
        print_success "Deployment completed successfully!"
        show_completion_info
    else
        print_error "Deployment failed!"
        print_warning "Check the output above for error details."
        exit 1
    fi
}

# Function to show completion information
show_completion_info() {
    print_header "DEPLOYMENT COMPLETE"
    
    echo -e "${GREEN}✅ Desktop environment deployed successfully!${NC}"
    echo ""
    echo -e "${CYAN}Deployment Details:${NC}"
    echo "  Type: $DEPLOYMENT_TYPE"
    echo "  Host: $TARGET_HOST"
    echo ""
    
    if [[ "$DEPLOYMENT_TYPE" == "multi-user" ]]; then
        echo -e "${CYAN}🖥️  Multi-User Environment:${NC}"
        echo "  RDP Access: $TARGET_HOST:3389"
        echo "  Session Manager: http://$TARGET_HOST:5000"
        echo "  Load Detector: http://$TARGET_HOST:3332"
        echo ""
        echo -e "${YELLOW}Next Steps:${NC}"
        echo "  1. Connect using RDP client to $TARGET_HOST:3389"
        echo "  2. Monitor sessions at http://$TARGET_HOST:5000"
    else
        echo -e "${CYAN}🏠 Single-User Environment:${NC}"
        echo "  Local desktop environment configured"
        echo ""
        echo -e "${YELLOW}Next Steps:${NC}"
        echo "  1. Log in locally to the desktop"
        echo "  2. Enjoy your GNOME desktop environment!"
    fi
    
    if [[ "$ENABLE_DOCKER" == "true" ]]; then
        echo "  🐳 Docker is enabled with user namespaces"
    fi
    
    if [[ "$ENABLE_AD" == "true" ]]; then
        echo "  🔐 Active Directory integration is configured"
    fi
    
    echo ""
    echo -e "${GREEN}Deployment completed in $(date)${NC}"
}

# Run main function
main "$@"

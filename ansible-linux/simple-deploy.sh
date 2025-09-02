#!/bin/bash

# =============================================================================
# ANSIBLE DESKTOP ENVIRONMENT - SIMPLE DEPLOYMENT WIZARD
# =============================================================================
# This script provides a simple GUI deployment wizard using dialog
# Usage: ./simple-deploy.sh

set -e

# Logging setup
LOG_DIR="logs"
LOG_FILE="$LOG_DIR/deployment-$(date +%Y%m%d-%H%M%S).log"
mkdir -p "$LOG_DIR"

# Function to log messages
log_message() {
    local level="$1"
    local message="$2"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$timestamp] [$level] $message" | tee -a "$LOG_FILE"
}

# Redirect all output to log file while still showing on screen
exec > >(tee -a "$LOG_FILE")
exec 2> >(tee -a "$LOG_FILE" >&2)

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
ENABLE_XRDP=true

# Function to print colored output with logging
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
    log_message "INFO" "$1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
    log_message "SUCCESS" "$1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
    log_message "WARNING" "$1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
    log_message "ERROR" "$1"
}

print_header() {
    echo -e "${PURPLE}================================${NC}"
    echo -e "${PURPLE}$1${NC}"
    echo -e "${PURPLE}================================${NC}"
    log_message "HEADER" "$1"
}

# Function to show main menu (simplified)
show_main_menu() {
    show_text_menu
}



# Simple menu with working navigation
show_text_menu() {
    while true; do
        clear
        print_header "ANSIBLE DESKTOP ENVIRONMENT DEPLOYMENT"
        echo ""
        echo "Choose deployment type:"
        echo ""
        echo "1) Multi-User Environment (with XRDP remote access)"
        echo "2) Single-User Environment (local desktop)"
        echo "3) Configure Advanced Options (Docker, AD, NFS)"
        echo "4) Exit"
        echo ""
        echo "Current settings:"
        echo "  Type: $DEPLOYMENT_TYPE"
        echo "  Docker: $ENABLE_DOCKER"
        echo "  Active Directory: $ENABLE_AD"
        echo "  NFS: $ENABLE_NFS"
        echo "  XRDP: $ENABLE_XRDP"
        echo ""
        echo -n "Enter choice (1-4): "

        read choice

        case $choice in
            1)
                DEPLOYMENT_TYPE="multi-user"
                ENABLE_XRDP=true
                configure_deployment
                ;;
            2)
                DEPLOYMENT_TYPE="single-user"
                configure_deployment
                ;;
            3)
                configure_advanced_options
                ;;
            4)
                exit 0
                ;;
            *)
                echo "Invalid choice. Please enter 1, 2, 3, or 4."
                sleep 2
                ;;
        esac
    done
}

# Configure deployment settings (simplified)
configure_deployment() {
    configure_deployment_text
}



# Simple deployment configuration
configure_deployment_text() {
    clear
    print_header "DEPLOYMENT CONFIGURATION"
    echo ""

    # Get target host with validation
    while [[ -z "$TARGET_HOST" ]]; do
        echo -n "Enter target host IP address: "
        read TARGET_HOST
        if [[ -z "$TARGET_HOST" ]]; then
            print_error "Target host is required!"
        else
            # Test basic connectivity
            echo "Testing connectivity to $TARGET_HOST..."
            if ping -c 1 -W 3 "$TARGET_HOST" >/dev/null 2>&1; then
                print_success "Host $TARGET_HOST is reachable"
                break
            else
                print_error "Host $TARGET_HOST is not reachable. Please check:"
                echo "  1. Is the host running?"
                echo "  2. Is the IP address correct?"
                echo "  3. Is there network connectivity?"
                echo ""
                TARGET_HOST=""
            fi
        fi
    done

    # Get SSH user
    echo -n "Enter SSH username [$SSH_USER]: "
    read input
    SSH_USER=${input:-$SSH_USER}

    # Get SSH password
    while [[ -z "$SSH_PASSWORD" ]]; do
        echo -n "Enter SSH password: "
        read -s SSH_PASSWORD
        echo
        if [[ -z "$SSH_PASSWORD" ]]; then
            print_error "Password is required!"
        fi
    done

    # Show summary and confirm
    clear
    print_header "DEPLOYMENT SUMMARY"
    echo "Type: $DEPLOYMENT_TYPE"
    echo "Host: $TARGET_HOST"
    echo "User: $SSH_USER"
    echo "XRDP (Remote Desktop): $ENABLE_XRDP"
    echo "Docker: $ENABLE_DOCKER"
    echo "Active Directory: $ENABLE_AD"
    echo "NFS: $ENABLE_NFS"
    echo ""

    echo -n "Proceed with deployment? (y/n): "
    read REPLY
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        start_deployment
        # Exit after deployment (successful or failed)
        exit $?
    else
        echo "Deployment cancelled. Returning to main menu..."
        sleep 2
    fi
}

# Configure advanced options (simplified)
configure_advanced_options() {
    configure_advanced_text
}



# Simple advanced configuration
configure_advanced_text() {
    clear
    print_header "ADVANCED OPTIONS"
    echo ""
    echo "Configure optional features for your deployment:"
    echo ""

    # XRDP
    current_xrdp=$([ "$ENABLE_XRDP" = true ] && echo "y" || echo "n")
    echo -n "Enable XRDP (remote desktop access)? (y/n) [$current_xrdp]: "
    read REPLY
    case $REPLY in
        [Yy]*) ENABLE_XRDP=true ;;
        [Nn]*) ENABLE_XRDP=false ;;
        "") ;; # Keep current
    esac

    # Docker
    current_docker=$([ "$ENABLE_DOCKER" = true ] && echo "y" || echo "n")
    echo -n "Enable Docker support? (y/n) [$current_docker]: "
    read REPLY
    case $REPLY in
        [Yy]*) ENABLE_DOCKER=true ;;
        [Nn]*) ENABLE_DOCKER=false ;;
        "") ;; # Keep current
    esac

    # Active Directory
    current_ad=$([ "$ENABLE_AD" = true ] && echo "y" || echo "n")
    echo -n "Enable Active Directory integration? (y/n) [$current_ad]: "
    read REPLY
    case $REPLY in
        [Yy]*) ENABLE_AD=true ;;
        [Nn]*) ENABLE_AD=false ;;
        "") ;; # Keep current
    esac

    # NFS
    current_nfs=$([ "$ENABLE_NFS" = true ] && echo "y" || echo "n")
    echo -n "Enable NFS home directories? (y/n) [$current_nfs]: "
    read REPLY
    case $REPLY in
        [Yy]*) ENABLE_NFS=true ;;
        [Nn]*) ENABLE_NFS=false ;;
        "") ;; # Keep current
    esac

    echo ""
    print_success "Advanced options configured!"
    echo ""
    echo "Current settings:"
    echo "  XRDP: $ENABLE_XRDP"
    echo "  Docker: $ENABLE_DOCKER"
    echo "  Active Directory: $ENABLE_AD"
    echo "  NFS: $ENABLE_NFS"
    echo ""
    echo "Press Enter to return to main menu..."
    read
    # Return to main menu (don't exit)
}

# Start deployment
start_deployment() {
    clear
    print_header "STARTING DEPLOYMENT"
    log_message "INFO" "Starting deployment with configuration: Type=$DEPLOYMENT_TYPE, Host=$TARGET_HOST, User=$SSH_USER, Docker=$ENABLE_DOCKER, AD=$ENABLE_AD, NFS=$ENABLE_NFS"

    # Create inventory
    create_inventory

    # Test connectivity
    test_connectivity

    # Deploy
    deploy_environment
}

# Create inventory file
create_inventory() {
    print_status "Creating inventory configuration..."

    mkdir -p /tmp

    cat > /tmp/simple-deploy-inventory.yml << EOF
---
all:
  children:
    desktop_environments:
      hosts:
        target-host:
          ansible_host: $TARGET_HOST
          ansible_user: $SSH_USER
          ansible_ssh_pass: $SSH_PASSWORD
          ansible_ssh_common_args: '-o StrictHostKeyChecking=no'
      vars:
        deployment_type: "$DEPLOYMENT_TYPE"
        enable_docker: $ENABLE_DOCKER
        enable_active_directory: $ENABLE_AD
        enable_nfs_client: $ENABLE_NFS
        enable_xrdp: $ENABLE_XRDP
        enable_session_manager: $([ "$ENABLE_XRDP" == "true" ] && echo "true" || echo "false")
        enable_load_detector: $([ "$ENABLE_XRDP" == "true" ] && echo "true" || echo "false")
EOF

    print_success "Inventory created"
    log_message "INFO" "Inventory created with XRDP=$ENABLE_XRDP, Docker=$ENABLE_DOCKER, AD=$ENABLE_AD, NFS=$ENABLE_NFS"
}

# Test connectivity
test_connectivity() {
    print_status "Testing and fixing connectivity to $TARGET_HOST..."
    log_message "INFO" "Auto-testing connectivity to $TARGET_HOST"

    # Install sshpass if needed
    if ! command -v sshpass >/dev/null 2>&1; then
        print_status "Installing sshpass for password authentication..."
        if command -v apt >/dev/null 2>&1; then
            sudo apt update >/dev/null 2>&1 && sudo apt install -y sshpass >/dev/null 2>&1
        elif command -v yum >/dev/null 2>&1; then
            sudo yum install -y sshpass >/dev/null 2>&1
        elif command -v dnf >/dev/null 2>&1; then
            sudo dnf install -y sshpass >/dev/null 2>&1
        fi

        # Check if installation was successful
        if ! command -v sshpass >/dev/null 2>&1; then
            print_error "Failed to install sshpass. Please install it manually:"
            echo "  Ubuntu/Debian: sudo apt install sshpass"
            echo "  CentOS/RHEL: sudo yum install sshpass"
            echo "  Fedora: sudo dnf install sshpass"
            exit 1
        fi
    fi

    # Test SSH with password
    print_status "Testing SSH connection with password..."
    if sshpass -p "$SSH_PASSWORD" ssh -o ConnectTimeout=10 -o StrictHostKeyChecking=no "$SSH_USER@$TARGET_HOST" "echo 'SSH test successful'" >/dev/null 2>&1; then
        print_success "SSH connection works!"
        log_message "SUCCESS" "SSH connectivity confirmed"

        # Test sudo access
        print_status "Testing sudo access..."
        if sshpass -p "$SSH_PASSWORD" ssh -o ConnectTimeout=10 -o StrictHostKeyChecking=no "$SSH_USER@$TARGET_HOST" "echo '$SSH_PASSWORD' | sudo -S echo 'Sudo OK'" >/dev/null 2>&1; then
            print_success "Sudo access confirmed!"
            log_message "SUCCESS" "Sudo access confirmed"
        else
            print_error "User $SSH_USER does not have sudo access!"
            log_message "ERROR" "Sudo access failed"
            exit 1
        fi

    else
        print_error "SSH connection failed!"
        log_message "ERROR" "SSH connectivity failed"
        print_warning "Please verify:"
        echo "  1. Target host IP: $TARGET_HOST"
        echo "  2. Username: $SSH_USER"
        echo "  3. Password is correct"
        echo "  4. SSH service running on target"
        exit 1
    fi
}

# Deploy environment
deploy_environment() {
    local start_time=$(date +%s)
    print_status "Starting deployment to $TARGET_HOST..."
    print_status "This may take 15-30 minutes..."
    log_message "INFO" "Starting Ansible deployment at $(date)"

    # Change to ansible-desktop-environment directory if it exists
    if [[ -d "ansible-desktop-environment" ]]; then
        cd ansible-desktop-environment
        log_message "INFO" "Changed to ansible-desktop-environment directory"
    fi

    # Run deployment with password authentication
    log_message "INFO" "Executing: ANSIBLE_CONFIG=config/ansible.cfg ansible-playbook -i /tmp/simple-deploy-inventory.yml deployment/site.yml --ask-pass"
    if ANSIBLE_CONFIG=config/ansible.cfg sshpass -p "$SSH_PASSWORD" ansible-playbook -i /tmp/simple-deploy-inventory.yml deployment/site.yml -v 2>&1 | tee -a "$LOG_FILE"; then
        local end_time=$(date +%s)
        local duration=$((end_time - start_time))
        log_message "SUCCESS" "Deployment completed successfully in ${duration} seconds"
        show_completion_info
    else
        local end_time=$(date +%s)
        local duration=$((end_time - start_time))
        print_error "Deployment failed!"
        log_message "ERROR" "Deployment failed after ${duration} seconds"
        log_message "ERROR" "Check the log file for details: $LOG_FILE"
        exit 1
    fi
}

# Show completion information
show_completion_info() {
    clear
    print_header "DEPLOYMENT COMPLETE"

    print_success "Desktop environment deployed successfully!"
    echo ""
    echo -e "${CYAN}Deployment Details:${NC}"
    echo "  Type: $DEPLOYMENT_TYPE"
    echo "  Host: $TARGET_HOST"
    echo ""

    if [[ "$ENABLE_XRDP" == "true" ]]; then
        echo -e "${CYAN}🖥️  Remote Desktop Access:${NC}"
        echo "  RDP Address: $TARGET_HOST:3389"
        echo "  Session Manager: http://$TARGET_HOST:5000"
        echo ""
        echo -e "${YELLOW}Next Steps:${NC}"
        echo "  1. Connect using RDP client to $TARGET_HOST:3389"
        echo "  2. Monitor sessions at http://$TARGET_HOST:5000"
    else
        echo -e "${CYAN}🏠 Local Desktop Environment:${NC}"
        echo "  Ubuntu with GNOME desktop configured"
        echo ""
        echo -e "${YELLOW}Next Steps:${NC}"
        echo "  1. Log in locally to the desktop console"
        echo "  2. Enjoy your Ubuntu GNOME desktop environment!"
    fi

    echo ""
    echo -e "${CYAN}Features Enabled:${NC}"
    echo "  🖥️  XRDP Remote Desktop: $([ "$ENABLE_XRDP" == "true" ] && echo "✅ Enabled" || echo "❌ Disabled")"
    echo "  🐳 Docker Support: $([ "$ENABLE_DOCKER" == "true" ] && echo "✅ Enabled" || echo "❌ Disabled")"
    echo "  🔐 Active Directory: $([ "$ENABLE_AD" == "true" ] && echo "✅ Enabled" || echo "❌ Disabled")"
    echo "  📁 NFS Home Directories: $([ "$ENABLE_NFS" == "true" ] && echo "✅ Enabled" || echo "❌ Disabled")"

    echo ""
    print_success "Deployment completed successfully!"

    # Exit after successful deployment
    echo ""
    echo "Press Enter to exit..."
    read
    exit 0
}

# Main execution
main() {
    log_message "INFO" "=== Deployment wizard started ==="
    log_message "INFO" "Script: $0"
    log_message "INFO" "Arguments: $*"
    log_message "INFO" "Working directory: $(pwd)"
    log_message "INFO" "User: $(whoami)"
    log_message "INFO" "Date: $(date)"

    # Check if we're in the right directory
    if [[ ! -f "site.yml" && ! -f "deployment/site.yml" && ! -f "ansible-desktop-environment/deployment/site.yml" ]]; then
        print_error "Cannot find Ansible playbooks. Please run from the project root directory."
        log_message "ERROR" "Ansible playbooks not found in current directory structure"
        exit 1
    fi

    log_message "INFO" "Ansible playbooks found, starting main menu"
    show_main_menu
    log_message "INFO" "=== Deployment wizard finished ==="
}

# Cleanup function for graceful exit
cleanup() {
    log_message "INFO" "Cleanup function called"
    if [[ -f "/tmp/simple-deploy-inventory.yml" ]]; then
        log_message "INFO" "Temporary inventory file will remain for debugging: /tmp/simple-deploy-inventory.yml"
    fi
    log_message "INFO" "Log file saved: $LOG_FILE"
    echo ""
    echo -e "${CYAN}📋 Log file saved: $LOG_FILE${NC}"
}

# Set trap for cleanup
trap cleanup EXIT

# Run main function
main "$@"

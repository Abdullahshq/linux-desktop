#!/bin/bash

# Command-line deployment wizard for Ansible Desktop Environment
# Provides an interactive menu to choose deployment options

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$(dirname "$SCRIPT_DIR")")"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m'

# Variables
DEPLOYMENT_TYPE=""
ENABLE_DOCKER="false"
ENABLE_AD="false"
ENABLE_NFS="false"
TARGET_HOSTS=""
SSH_USER="root"
MAX_USERS="10"
IDLE_TIMEOUT="1800"

print_header() {
    clear
    echo -e "${CYAN}╔══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║           Ansible Desktop Environment Wizard                ║${NC}"
    echo -e "${CYAN}║                  Deployment Configuration                    ║${NC}"
    echo -e "${CYAN}╚══════════════════════════════════════════════════════════════╝${NC}"
    echo ""
}

print_menu() {
    echo -e "${BLUE}Please choose your deployment type:${NC}"
    echo ""
    echo -e "  ${GREEN}1)${NC} Multi-User Environment"
    echo -e "     ${YELLOW}→${NC} XRDP remote desktop access"
    echo -e "     ${YELLOW}→${NC} Session management and monitoring"
    echo -e "     ${YELLOW}→${NC} Support for multiple concurrent users"
    echo -e "     ${YELLOW}→${NC} Load balancing and auto-shutdown"
    echo ""
    echo -e "  ${GREEN}2)${NC} Single-User Environment"
    echo -e "     ${YELLOW}→${NC} Local desktop environment only"
    echo -e "     ${YELLOW}→${NC} No remote access or session management"
    echo -e "     ${YELLOW}→${NC} Optimized for single local user"
    echo -e "     ${YELLOW}→${NC} Lighter resource usage"
    echo ""
    echo -e "  ${GREEN}3)${NC} Exit"
    echo ""
}

get_deployment_type() {
    while true; do
        print_header
        print_menu
        read -p "Enter your choice (1-3): " choice
        
        case $choice in
            1)
                DEPLOYMENT_TYPE="multi-user"
                echo -e "${GREEN}✓ Selected: Multi-User Environment${NC}"
                break
                ;;
            2)
                DEPLOYMENT_TYPE="single-user"
                echo -e "${GREEN}✓ Selected: Single-User Environment${NC}"
                break
                ;;
            3)
                echo -e "${YELLOW}Exiting...${NC}"
                exit 0
                ;;
            *)
                echo -e "${RED}Invalid choice. Please enter 1, 2, or 3.${NC}"
                sleep 2
                ;;
        esac
    done
}

get_features() {
    print_header
    echo -e "${BLUE}Feature Configuration:${NC}"
    echo ""
    
    # Docker support
    while true; do
        read -p "Enable Docker support? (y/n) [y]: " docker_choice
        docker_choice=${docker_choice:-y}
        case $docker_choice in
            [Yy]*)
                ENABLE_DOCKER="true"
                echo -e "${GREEN}✓ Docker support enabled${NC}"
                break
                ;;
            [Nn]*)
                ENABLE_DOCKER="false"
                echo -e "${YELLOW}✗ Docker support disabled${NC}"
                break
                ;;
            *)
                echo -e "${RED}Please answer y or n${NC}"
                ;;
        esac
    done
    
    # Active Directory
    while true; do
        read -p "Enable Active Directory integration? (y/n) [n]: " ad_choice
        ad_choice=${ad_choice:-n}
        case $ad_choice in
            [Yy]*)
                ENABLE_AD="true"
                echo -e "${GREEN}✓ Active Directory integration enabled${NC}"
                break
                ;;
            [Nn]*)
                ENABLE_AD="false"
                echo -e "${YELLOW}✗ Active Directory integration disabled${NC}"
                break
                ;;
            *)
                echo -e "${RED}Please answer y or n${NC}"
                ;;
        esac
    done
    
    # NFS support
    while true; do
        read -p "Enable NFS home directories? (y/n) [n]: " nfs_choice
        nfs_choice=${nfs_choice:-n}
        case $nfs_choice in
            [Yy]*)
                ENABLE_NFS="true"
                echo -e "${GREEN}✓ NFS home directories enabled${NC}"
                break
                ;;
            [Nn]*)
                ENABLE_NFS="false"
                echo -e "${YELLOW}✗ NFS home directories disabled${NC}"
                break
                ;;
            *)
                echo -e "${RED}Please answer y or n${NC}"
                ;;
        esac
    done
}

get_multi_user_config() {
    if [ "$DEPLOYMENT_TYPE" = "multi-user" ]; then
        echo ""
        echo -e "${BLUE}Multi-User Configuration:${NC}"
        
        read -p "Maximum concurrent users [10]: " max_users_input
        MAX_USERS=${max_users_input:-10}
        echo -e "${GREEN}✓ Max users: $MAX_USERS${NC}"
        
        read -p "Session idle timeout in seconds [1800]: " idle_timeout_input
        IDLE_TIMEOUT=${idle_timeout_input:-1800}
        echo -e "${GREEN}✓ Idle timeout: $IDLE_TIMEOUT seconds${NC}"
    fi
}

get_target_hosts() {
    echo ""
    echo -e "${BLUE}Target Host Configuration:${NC}"
    
    while [ -z "$TARGET_HOSTS" ]; do
        read -p "Enter target host IPs (comma-separated): " TARGET_HOSTS
        if [ -z "$TARGET_HOSTS" ]; then
            echo -e "${RED}At least one target host is required${NC}"
        fi
    done
    echo -e "${GREEN}✓ Target hosts: $TARGET_HOSTS${NC}"
    
    read -p "SSH user [root]: " ssh_user_input
    SSH_USER=${ssh_user_input:-root}
    echo -e "${GREEN}✓ SSH user: $SSH_USER${NC}"
}

generate_inventory() {
    local inventory_file="$1"
    
    cat > "$inventory_file" << EOF
---
all:
  children:
    desktop_environments:
      hosts:
EOF

    # Add hosts
    IFS=',' read -ra HOSTS <<< "$TARGET_HOSTS"
    local host_num=1
    for host in "${HOSTS[@]}"; do
        host=$(echo "$host" | xargs)  # trim whitespace
        cat >> "$inventory_file" << EOF
        desktop-$(printf "%02d" $host_num):
          ansible_host: $host
          ansible_user: $SSH_USER
EOF
        ((host_num++))
    done
    
    # Add variables
    cat >> "$inventory_file" << EOF
      vars:
        deployment_type: $DEPLOYMENT_TYPE
        enable_docker: $ENABLE_DOCKER
        enable_session_manager: $([ "$DEPLOYMENT_TYPE" = "multi-user" ] && echo "true" || echo "false")
        enable_load_detector: $([ "$DEPLOYMENT_TYPE" = "multi-user" ] && echo "true" || echo "false")
        max_concurrent_users: $MAX_USERS
        system_idle_time: $IDLE_TIMEOUT
EOF

    if [ "$ENABLE_AD" = "true" ]; then
        cat >> "$inventory_file" << EOF
        krb_realm: "YOURDOMAIN.COM"
        workgroup: "YOURDOMAIN"
        dc_server_id: "dc01"
        ad_machine_join_acct:
          user: "join-account"
          pass: "{{ vault_ad_join_password }}"
EOF
    fi
    
    if [ "$ENABLE_NFS" = "true" ]; then
        cat >> "$inventory_file" << EOF
        nfs_server: "nfs.yourdomain.com"
        nfsv4_homes_path: "/homes"
EOF
    fi
}

show_summary() {
    print_header
    echo -e "${BLUE}Deployment Summary:${NC}"
    echo ""
    echo -e "  ${CYAN}Environment Type:${NC} $DEPLOYMENT_TYPE"
    echo -e "  ${CYAN}Target Hosts:${NC} $TARGET_HOSTS"
    echo -e "  ${CYAN}SSH User:${NC} $SSH_USER"
    echo -e "  ${CYAN}Docker Support:${NC} $ENABLE_DOCKER"
    echo -e "  ${CYAN}Active Directory:${NC} $ENABLE_AD"
    echo -e "  ${CYAN}NFS Support:${NC} $ENABLE_NFS"
    
    if [ "$DEPLOYMENT_TYPE" = "multi-user" ]; then
        echo -e "  ${CYAN}Max Users:${NC} $MAX_USERS"
        echo -e "  ${CYAN}Idle Timeout:${NC} $IDLE_TIMEOUT seconds"
    fi
    
    echo ""
}

deploy() {
    local inventory_file="/tmp/ansible-wizard-inventory.yml"
    
    # Generate inventory
    generate_inventory "$inventory_file"
    
    # Determine playbook
    local playbook
    case "$DEPLOYMENT_TYPE" in
        "single-user")
            playbook="deployment/playbooks/single-user-desktop.yml"
            ;;
        "multi-user")
            if [ "$ENABLE_DOCKER" = "true" ]; then
                playbook="deployment/site.yml"
            else
                playbook="deployment/playbooks/desktop-only.yml"
            fi
            ;;
    esac
    
    echo -e "${BLUE}Starting deployment...${NC}"
    echo -e "Inventory: $inventory_file"
    echo -e "Playbook: $playbook"
    echo ""
    
    # Change to project directory
    cd "$PROJECT_DIR"
    
    # Run deployment
    if ANSIBLE_CONFIG="$PROJECT_DIR/config/ansible.cfg" ansible-playbook -i "$inventory_file" "$playbook" -v; then
        echo ""
        echo -e "${GREEN}✅ Deployment completed successfully!${NC}"
        
        if [ "$DEPLOYMENT_TYPE" = "multi-user" ]; then
            echo ""
            echo -e "${CYAN}You can now connect via RDP to:${NC}"
            IFS=',' read -ra HOSTS <<< "$TARGET_HOSTS"
            for host in "${HOSTS[@]}"; do
                host=$(echo "$host" | xargs)
                echo -e "  ${YELLOW}→${NC} $host:3389"
            done
        else
            echo ""
            echo -e "${CYAN}Single-user desktop environment is ready.${NC}"
            echo -e "${YELLOW}Log in locally to use the desktop.${NC}"
        fi
    else
        echo ""
        echo -e "${RED}❌ Deployment failed!${NC}"
        echo -e "Check the output above for errors."
        return 1
    fi
}

main() {
    # Check if we're in the right directory
    if [ ! -f "$PROJECT_DIR/config/ansible.cfg" ]; then
        echo -e "${RED}Error: Please run this script from the ansible-desktop-environment directory${NC}"
        exit 1
    fi
    
    # Get configuration
    get_deployment_type
    sleep 1
    
    get_features
    sleep 1
    
    get_multi_user_config
    sleep 1
    
    get_target_hosts
    sleep 1
    
    # Show summary and confirm
    show_summary
    
    while true; do
        read -p "Proceed with deployment? (y/n): " confirm
        case $confirm in
            [Yy]*)
                deploy
                break
                ;;
            [Nn]*)
                echo -e "${YELLOW}Deployment cancelled.${NC}"
                exit 0
                ;;
            *)
                echo -e "${RED}Please answer y or n${NC}"
                ;;
        esac
    done
}

# Run main function
main "$@"

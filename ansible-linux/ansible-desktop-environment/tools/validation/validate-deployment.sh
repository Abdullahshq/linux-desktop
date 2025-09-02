#!/bin/bash

# Validation script for Ansible Desktop Environment deployment
# This script verifies that all components are working correctly

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
INVENTORY="${1:-inventory/hosts.yml}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Counters
TESTS_PASSED=0
TESTS_FAILED=0
TESTS_TOTAL=0

# Function to print colored output
print_test() {
    echo -e "${BLUE}[TEST]${NC} $1"
    ((TESTS_TOTAL++))
}

print_pass() {
    echo -e "${GREEN}[PASS]${NC} $1"
    ((TESTS_PASSED++))
}

print_fail() {
    echo -e "${RED}[FAIL]${NC} $1"
    ((TESTS_FAILED++))
}

print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

# Test connectivity
test_connectivity() {
    print_test "Testing Ansible connectivity"
    
    if ansible all -i "$INVENTORY" -m ping >/dev/null 2>&1; then
        print_pass "All hosts are reachable"
    else
        print_fail "Some hosts are not reachable"
        return 1
    fi
}

# Test system services
test_system_services() {
    print_test "Testing system services"
    
    local services=("ssh" "systemd-resolved" "systemd-networkd")
    local failed=0
    
    for service in "${services[@]}"; do
        if ansible all -i "$INVENTORY" -m shell -a "systemctl is-active $service" --become >/dev/null 2>&1; then
            print_pass "Service $service is active"
        else
            print_fail "Service $service is not active"
            ((failed++))
        fi
    done
    
    return $failed
}

# Test XRDP service
test_xrdp_service() {
    print_test "Testing XRDP service"
    
    if ansible all -i "$INVENTORY" -m shell -a "systemctl is-active xrdp" --become >/dev/null 2>&1; then
        print_pass "XRDP service is active"
    else
        print_fail "XRDP service is not active"
        return 1
    fi
    
    # Test XRDP port
    if ansible all -i "$INVENTORY" -m shell -a "netstat -tlnp | grep :3389" >/dev/null 2>&1; then
        print_pass "XRDP is listening on port 3389"
    else
        print_fail "XRDP is not listening on port 3389"
        return 1
    fi
}

# Test session manager
test_session_manager() {
    print_test "Testing session manager service"
    
    if ansible all -i "$INVENTORY" -m shell -a "systemctl is-active apporto-session-manager" --become >/dev/null 2>&1; then
        print_pass "Session manager service is active"
    else
        print_fail "Session manager service is not active"
        return 1
    fi
    
    # Test session manager API
    sleep 5  # Wait for service to be ready
    if ansible all -i "$INVENTORY" -m uri -a "url=http://localhost:5000/current-sessions" >/dev/null 2>&1; then
        print_pass "Session manager API is responding"
    else
        print_fail "Session manager API is not responding"
        return 1
    fi
}

# Test load detector
test_load_detector() {
    print_test "Testing load detector service"
    
    if ansible all -i "$INVENTORY" -m shell -a "systemctl is-active apporto-load-detector" --become >/dev/null 2>&1; then
        print_pass "Load detector service is active"
    else
        print_fail "Load detector service is not active"
        return 1
    fi
    
    # Test load detector API
    sleep 5  # Wait for service to be ready
    if ansible all -i "$INVENTORY" -m uri -a "url=http://localhost:3332/" >/dev/null 2>&1; then
        print_pass "Load detector API is responding"
    else
        print_fail "Load detector API is not responding"
        return 1
    fi
}

# Test desktop packages
test_desktop_packages() {
    print_test "Testing desktop packages installation"
    
    local packages=("firefox" "gnome-terminal" "ubuntu-desktop-minimal")
    local failed=0
    
    for package in "${packages[@]}"; do
        if ansible all -i "$INVENTORY" -m shell -a "dpkg -l | grep -q $package" >/dev/null 2>&1; then
            print_pass "Package $package is installed"
        else
            print_fail "Package $package is not installed"
            ((failed++))
        fi
    done
    
    return $failed
}

# Test user directories
test_user_directories() {
    print_test "Testing user skeleton directories"
    
    local directories=("/usr/local/etc/skel.d" "/usr/local/apporto/scripts" "/etc/apporto")
    local failed=0
    
    for dir in "${directories[@]}"; do
        if ansible all -i "$INVENTORY" -m stat -a "path=$dir" >/dev/null 2>&1; then
            print_pass "Directory $dir exists"
        else
            print_fail "Directory $dir does not exist"
            ((failed++))
        fi
    done
    
    return $failed
}

# Test custom scripts
test_custom_scripts() {
    print_test "Testing custom scripts"
    
    local scripts=(
        "/usr/local/bin/initialize-user-desktop.sh"
        "/usr/local/bin/admin-shell.sh"
        "/usr/local/apporto/scripts/load-detector.py"
        "/usr/local/apporto/scripts/haproxy-check-agent.py"
    )
    local failed=0
    
    for script in "${scripts[@]}"; do
        if ansible all -i "$INVENTORY" -m stat -a "path=$script" >/dev/null 2>&1; then
            print_pass "Script $script exists"
        else
            print_fail "Script $script does not exist"
            ((failed++))
        fi
    done
    
    return $failed
}

# Test Docker (if enabled)
test_docker() {
    print_test "Testing Docker installation (if enabled)"
    
    # Check if Docker should be enabled
    local docker_enabled
    docker_enabled=$(ansible all -i "$INVENTORY" -m debug -a "var=enable_docker" | grep -o "true\|false" | head -1 || echo "false")
    
    if [ "$docker_enabled" = "true" ]; then
        if ansible all -i "$INVENTORY" -m shell -a "docker --version" >/dev/null 2>&1; then
            print_pass "Docker is installed and accessible"
        else
            print_fail "Docker is not installed or not accessible"
            return 1
        fi
        
        # Test Docker Compose
        if ansible all -i "$INVENTORY" -m shell -a "docker-compose --version" >/dev/null 2>&1; then
            print_pass "Docker Compose is installed"
        else
            print_fail "Docker Compose is not installed"
            return 1
        fi
    else
        print_info "Docker testing skipped (not enabled)"
    fi
}

# Test system resources
test_system_resources() {
    print_test "Testing system resources"
    
    # Check memory usage
    local memory_info
    memory_info=$(ansible all -i "$INVENTORY" -m shell -a "free -m | grep Mem" | grep -o "[0-9]*" | head -2)
    
    if [ -n "$memory_info" ]; then
        print_pass "Memory information retrieved successfully"
    else
        print_fail "Could not retrieve memory information"
        return 1
    fi
    
    # Check disk space
    if ansible all -i "$INVENTORY" -m shell -a "df -h /" >/dev/null 2>&1; then
        print_pass "Disk space information retrieved successfully"
    else
        print_fail "Could not retrieve disk space information"
        return 1
    fi
}

# Test network connectivity
test_network_connectivity() {
    print_test "Testing network connectivity"
    
    # Test internet connectivity
    if ansible all -i "$INVENTORY" -m shell -a "ping -c 1 8.8.8.8" >/dev/null 2>&1; then
        print_pass "Internet connectivity is working"
    else
        print_fail "Internet connectivity is not working"
        return 1
    fi
    
    # Test DNS resolution
    if ansible all -i "$INVENTORY" -m shell -a "nslookup google.com" >/dev/null 2>&1; then
        print_pass "DNS resolution is working"
    else
        print_fail "DNS resolution is not working"
        return 1
    fi
}

# Test log files
test_log_files() {
    print_test "Testing log files"
    
    local log_files=("/var/log/xrdp.log" "/var/log/syslog")
    local failed=0
    
    for log_file in "${log_files[@]}"; do
        if ansible all -i "$INVENTORY" -m stat -a "path=$log_file" >/dev/null 2>&1; then
            print_pass "Log file $log_file exists"
        else
            print_fail "Log file $log_file does not exist"
            ((failed++))
        fi
    done
    
    return $failed
}

# Generate report
generate_report() {
    echo ""
    echo "=== VALIDATION REPORT ==="
    echo "Total tests: $TESTS_TOTAL"
    echo -e "Passed: ${GREEN}$TESTS_PASSED${NC}"
    echo -e "Failed: ${RED}$TESTS_FAILED${NC}"
    
    if [ $TESTS_FAILED -eq 0 ]; then
        echo -e "${GREEN}All tests passed! Deployment is successful.${NC}"
        return 0
    else
        echo -e "${RED}Some tests failed. Please check the deployment.${NC}"
        return 1
    fi
}

# Main execution
main() {
    echo "=== Ansible Desktop Environment - Deployment Validation ==="
    echo "Using inventory: $INVENTORY"
    echo ""
    
    # Change to project directory
    cd "$PROJECT_DIR"
    
    # Run all tests
    test_connectivity || true
    test_system_services || true
    test_xrdp_service || true
    test_session_manager || true
    test_load_detector || true
    test_desktop_packages || true
    test_user_directories || true
    test_custom_scripts || true
    test_docker || true
    test_system_resources || true
    test_network_connectivity || true
    test_log_files || true
    
    # Generate final report
    generate_report
}

# Run main function
main "$@"

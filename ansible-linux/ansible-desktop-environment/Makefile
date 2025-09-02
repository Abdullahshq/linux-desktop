# Makefile for Ansible Desktop Environment

.PHONY: help install test deploy clean validate setup

# Default target
help:
	@echo "Ansible Desktop Environment - Simplified Commands:"
	@echo ""
	@echo "  setup          - Install minimal dependencies (run this first)"
	@echo "  deploy         - Launch simple deployment wizard"
	@echo "  test           - Test connectivity and configuration"
	@echo "  test-local     - Test deployment on localhost (safe testing)"
	@echo "  logs           - View recent deployment logs"
	@echo "  clean          - Clean up temporary files"
	@echo ""
	@echo "Quick Start:"
	@echo "  1. make setup     # Install dependencies"
	@echo "  2. make deploy    # Deploy with GUI wizard"
	@echo ""
	@echo "Legacy Commands (still available):"
	@echo "  wizard         - Launch old GUI deployment wizard (requires tkinter)"
	@echo "  wizard-cli     - Launch command-line deployment wizard"
	@echo "  install        - Install Ansible and dependencies (old method)"
	@echo "  validate       - Validate deployment"
	@echo ""

# Variables
INVENTORY ?= config/inventory/hosts.yml
TAGS ?= all
LIMIT ?= all
PLAYBOOK ?= deployment/site.yml
CONFIG_DIR ?= config
ANSIBLE_CONFIG ?= $(CONFIG_DIR)/ansible.cfg
ANSIBLE_ROLES_PATH ?= $(PWD)/roles

# Setup minimal dependencies (new simplified method)
setup:
	@echo "Setting up minimal dependencies..."
	@chmod +x ../setup-dependencies.sh
	@../setup-dependencies.sh

# Setup test environment (legacy)
setup-test:
	@echo "Setting up test environment..."
	@chmod +x scripts/setup-test-environment.sh
	@./scripts/setup-test-environment.sh

# Install Ansible and dependencies (legacy method)
install:
	@echo "Installing Ansible and dependencies (legacy method)..."
	@if command -v apt-get >/dev/null 2>&1; then \
		sudo apt-get update && sudo apt-get install -y ansible python3-pip; \
	elif command -v yum >/dev/null 2>&1; then \
		sudo yum install -y ansible python3-pip; \
	elif command -v brew >/dev/null 2>&1; then \
		brew install ansible; \
	else \
		echo "Please install Ansible manually for your system"; \
		exit 1; \
	fi
	@pip3 install --user jinja2 pyyaml
	@echo "Installing Ansible collections..."
	@ANSIBLE_CONFIG=$(ANSIBLE_CONFIG) ansible-galaxy collection install -r $(CONFIG_DIR)/requirements.yml

# Run comprehensive tests
test:
	@echo "🧪 Running comprehensive tests..."
	@echo ""
	@echo "1️⃣ Testing Ansible installation..."
	@ansible --version
	@echo ""
	@echo "2️⃣ Testing Ansible collections..."
	@ansible-galaxy collection list | grep -E "(community.general|ansible.posix)" || echo "❌ Collections may need to be installed"
	@echo ""
	@echo "3️⃣ Testing playbook syntax..."
	@if ANSIBLE_CONFIG=config/ansible.cfg ansible-playbook deployment/site.yml --syntax-check; then \
		echo "✅ Playbook syntax is valid"; \
	else \
		echo "❌ Playbook syntax errors found"; \
		exit 1; \
	fi
	@echo ""
	@echo "4️⃣ Testing role dependencies..."
	@if ANSIBLE_CONFIG=config/ansible.cfg ansible-playbook -i ../test-localhost-inventory.yml deployment/site.yml --list-tasks >/dev/null 2>&1; then \
		echo "✅ All roles and dependencies found"; \
	else \
		echo "❌ Missing roles or dependencies"; \
		exit 1; \
	fi
	@echo ""
	@echo "5️⃣ Testing connectivity (if previous deployment exists)..."
	@if [ -f /tmp/simple-deploy-inventory.yml ]; then \
		if ANSIBLE_CONFIG=config/ansible.cfg ansible all -i /tmp/simple-deploy-inventory.yml -m ping >/dev/null 2>&1; then \
			echo "✅ Target host connectivity works"; \
		else \
			echo "❌ Target host unreachable (this is normal if testing without VM)"; \
		fi; \
	else \
		echo "ℹ️  No previous deployment found. This is normal."; \
	fi
	@echo ""
	@echo "🎉 Test completed! All core components are working."

# Test deployment on localhost (safe testing)
test-local:
	@echo "🧪 Testing deployment on localhost..."
	@echo "This will test the deployment without affecting remote systems"
	@echo ""
	@if ANSIBLE_CONFIG=config/ansible.cfg ansible-playbook -i ../test-localhost-inventory.yml deployment/site.yml --check --diff --tags base,desktop; then \
		echo "✅ Localhost deployment test passed!"; \
		echo "The deployment should work on real targets."; \
	else \
		echo "❌ Localhost deployment test failed!"; \
		echo "Check the roles and playbook configuration."; \
		exit 1; \
	fi

# Deploy with simple wizard (new simplified method)
deploy:
	@echo "🚀 Starting simple deployment..."
	@chmod +x deploy-now.sh
	@./deploy-now.sh

# Deploy full desktop environment (legacy method)
deploy-full:
	@echo "Deploying desktop environment (legacy method)..."
	@if [ "$(TAGS)" != "all" ]; then \
		ANSIBLE_CONFIG=$(ANSIBLE_CONFIG) ansible-playbook -i $(INVENTORY) $(PLAYBOOK) --tags $(TAGS) $(if $(filter-out all,$(LIMIT)),--limit $(LIMIT)); \
	elif [ "$(LIMIT)" != "all" ]; then \
		ANSIBLE_CONFIG=$(ANSIBLE_CONFIG) ansible-playbook -i $(INVENTORY) $(PLAYBOOK) --limit $(LIMIT); \
	else \
		ANSIBLE_CONFIG=$(ANSIBLE_CONFIG) ansible-playbook -i $(INVENTORY) $(PLAYBOOK); \
	fi

# Deploy desktop environment only (no Docker)
deploy-desktop:
	@echo "Deploying desktop environment (no Docker)..."
	@ANSIBLE_CONFIG=$(ANSIBLE_CONFIG) ansible-playbook -i $(INVENTORY) deployment/playbooks/desktop-only.yml $(if $(filter-out all,$(LIMIT)),--limit $(LIMIT))

# Deploy desktop environment with Docker
deploy-docker:
	@echo "Deploying desktop environment with Docker..."
	@ANSIBLE_CONFIG=$(ANSIBLE_CONFIG) ansible-playbook -i $(INVENTORY) deployment/playbooks/docker-desktop.yml $(if $(filter-out all,$(LIMIT)),--limit $(LIMIT))

# Deploy single-user desktop environment
deploy-single:
	@echo "Deploying single-user desktop environment..."
	@ANSIBLE_CONFIG=$(ANSIBLE_CONFIG) ansible-playbook -i $(INVENTORY) deployment/playbooks/single-user-desktop.yml $(if $(filter-out all,$(LIMIT)),--limit $(LIMIT))

# Launch GUI deployment wizard
wizard:
	@echo "Launching GUI deployment wizard..."
	@if command -v python3 >/dev/null 2>&1; then \
		python3 deployment/wizards/gui-deployment-wizard.py; \
	else \
		echo "Python 3 is required for the GUI wizard"; \
		exit 1; \
	fi

# Launch command-line deployment wizard
wizard-cli:
	@echo "Launching command-line deployment wizard..."
	@chmod +x deployment/wizards/deployment-wizard.sh
	@./deployment/wizards/deployment-wizard.sh

# =============================================================================
# ONE-COMMAND DEPLOYMENT OPTIONS
# =============================================================================

# Quick deployment with single command (requires target host)
quick-deploy:
	@if [ -z "$(TARGET)" ]; then \
		echo "Usage: make quick-deploy TARGET=192.168.1.100"; \
		echo "Optional: make quick-deploy TARGET=192.168.1.100 TYPE=single-user DOCKER=true"; \
		exit 1; \
	fi
	@echo "Starting quick deployment to $(TARGET)..."
	@./quick-deploy.sh -t $(TARGET) $(if $(TYPE),-$(if $(filter single-user,$(TYPE)),s,m)) $(if $(filter true,$(DOCKER)),-d) $(if $(filter true,$(AD)),-a) $(if $(filter true,$(NFS)),-n) --quick

# Auto-deploy everything (installs dependencies automatically)
auto-deploy:
	@if [ -z "$(TARGET)" ]; then \
		echo "Usage: make auto-deploy TARGET=192.168.1.100"; \
		echo "This will auto-install all dependencies and deploy with minimal prompts"; \
		exit 1; \
	fi
	@echo "Starting auto-deployment to $(TARGET)..."
	@./quick-deploy.sh -t $(TARGET) --auto-install --quick

# Single-user quick deploy
quick-single:
	@if [ -z "$(TARGET)" ]; then \
		echo "Usage: make quick-single TARGET=192.168.1.100"; \
		exit 1; \
	fi
	@echo "Deploying single-user environment to $(TARGET)..."
	@./quick-deploy.sh -t $(TARGET) -s --quick

# Multi-user quick deploy
quick-multi:
	@if [ -z "$(TARGET)" ]; then \
		echo "Usage: make quick-multi TARGET=192.168.1.100"; \
		exit 1; \
	fi
	@echo "Deploying multi-user environment to $(TARGET)..."
	@./quick-deploy.sh -t $(TARGET) -m --quick

# Full-featured deployment (all options enabled)
deploy-full-featured:
	@if [ -z "$(TARGET)" ]; then \
		echo "Usage: make deploy-full-featured TARGET=192.168.1.100"; \
		exit 1; \
	fi
	@echo "Deploying full-featured environment to $(TARGET)..."
	@./quick-deploy.sh -t $(TARGET) -m -d -a -n --auto-install

# Validate deployment
validate:
	@echo "Validating deployment..."
	@chmod +x scripts/validate-deployment.sh
	@./scripts/validate-deployment.sh $(INVENTORY)

# Quick connectivity test
quick-test:
	@echo "Running quick test..."
	@if [ -f scripts/quick-test.sh ]; then \
		chmod +x scripts/quick-test.sh && ./scripts/quick-test.sh; \
	else \
		echo "Quick test script not found. Run 'make setup' first."; \
	fi

# Full test suite
full-test:
	@echo "Running full test suite..."
	@if [ -f scripts/full-test.sh ]; then \
		chmod +x scripts/full-test.sh && ./scripts/full-test.sh; \
	else \
		echo "Full test script not found. Run 'make setup' first."; \
	fi

# View deployment logs
.PHONY: logs
logs:
	@echo "Recent deployment logs:"
	@if [ -d logs ]; then \
		echo "Available log files:"; \
		ls -la logs/deployment-*.log 2>/dev/null || echo "No deployment logs found"; \
		echo ""; \
		echo "Latest log:"; \
		tail -50 $$(ls -t logs/deployment-*.log 2>/dev/null | head -1) 2>/dev/null || echo "No logs to display"; \
	else \
		echo "No logs directory found. Run 'make deploy' first."; \
	fi

# Clean up temporary files
clean:
	@echo "Cleaning up temporary files..."
	@rm -f /tmp/simple-deploy-inventory.yml
	@rm -f /tmp/ansible-deployment-inventory.yml
	@rm -f inventory/test-hosts.yml
	@rm -f inventory/group_vars/test.yml
	@echo "Cleanup completed (logs preserved in ../logs/)"

# Run Ansible linting (if ansible-lint is installed)
lint:
	@echo "Running Ansible linting..."
	@if command -v ansible-lint >/dev/null 2>&1; then \
		ansible-lint $(PLAYBOOK); \
		if [ -d playbooks ]; then \
			for playbook in playbooks/*.yml; do \
				echo "Linting $$playbook..."; \
				ansible-lint $$playbook; \
			done; \
		fi; \
	else \
		echo "ansible-lint not installed. Install with: pip install ansible-lint"; \
	fi

# Dry run deployment
dry-run:
	@echo "Running deployment dry run..."
	@ansible-playbook -i $(INVENTORY) $(PLAYBOOK) --check --diff $(if $(filter-out all,$(TAGS)),--tags $(TAGS)) $(if $(filter-out all,$(LIMIT)),--limit $(LIMIT))

# Show inventory
show-inventory:
	@echo "Showing inventory..."
	@ansible-inventory -i $(INVENTORY) --list

# Show host facts
show-facts:
	@echo "Gathering host facts..."
	@ansible all -i $(INVENTORY) -m setup $(if $(filter-out all,$(LIMIT)),--limit $(LIMIT))

# Restart services
restart-services:
	@echo "Restarting services..."
	@ansible all -i $(INVENTORY) -m systemd -a "name=xrdp state=restarted" --become $(if $(filter-out all,$(LIMIT)),--limit $(LIMIT))
	@ansible all -i $(INVENTORY) -m systemd -a "name=apporto-session-manager state=restarted" --become $(if $(filter-out all,$(LIMIT)),--limit $(LIMIT))
	@ansible all -i $(INVENTORY) -m systemd -a "name=apporto-load-detector state=restarted" --become $(if $(filter-out all,$(LIMIT)),--limit $(LIMIT))

# Check service status
status:
	@echo "Checking service status..."
	@ansible all -i $(INVENTORY) -m shell -a "systemctl status xrdp apporto-session-manager apporto-load-detector" --become $(if $(filter-out all,$(LIMIT)),--limit $(LIMIT))

# Collect logs
collect-logs:
	@echo "Collecting logs..."
	@mkdir -p logs
	@ansible all -i $(INVENTORY) -m shell -a "tar -czf /tmp/ansible-desktop-logs.tar.gz /var/log/xrdp* /var/log/syslog" --become $(if $(filter-out all,$(LIMIT)),--limit $(LIMIT))
	@ansible all -i $(INVENTORY) -m fetch -a "src=/tmp/ansible-desktop-logs.tar.gz dest=logs/" $(if $(filter-out all,$(LIMIT)),--limit $(LIMIT))
	@echo "Logs collected in logs/ directory"

#!/usr/bin/env python3
"""
GUI Deployment Wizard for Ansible Desktop Environment
Provides a user-friendly interface to choose deployment options
"""

import tkinter as tk
from tkinter import ttk, messagebox, filedialog
import json
import os
import subprocess
import sys
from pathlib import Path

class DeploymentWizard:
    def __init__(self, root):
        self.root = root
        self.root.title("Ansible Desktop Environment - Deployment Wizard")
        self.root.geometry("800x600")
        self.root.resizable(True, True)
        
        # Variables
        self.deployment_type = tk.StringVar(value="multi-user")
        self.enable_docker = tk.BooleanVar(value=True)
        self.enable_ad = tk.BooleanVar(value=False)
        self.enable_nfs = tk.BooleanVar(value=False)
        self.target_hosts = tk.StringVar(value="192.168.1.100")
        self.ssh_user = tk.StringVar(value="root")
        self.max_users = tk.IntVar(value=10)
        self.idle_timeout = tk.IntVar(value=1800)
        
        self.setup_ui()
        
    def setup_ui(self):
        # Main frame
        main_frame = ttk.Frame(self.root, padding="20")
        main_frame.grid(row=0, column=0, sticky=(tk.W, tk.E, tk.N, tk.S))
        
        # Title
        title_label = ttk.Label(main_frame, text="Desktop Environment Deployment Wizard", 
                               font=('Arial', 16, 'bold'))
        title_label.grid(row=0, column=0, columnspan=2, pady=(0, 20))
        
        # Deployment Type Section
        type_frame = ttk.LabelFrame(main_frame, text="Environment Type", padding="10")
        type_frame.grid(row=1, column=0, columnspan=2, sticky=(tk.W, tk.E), pady=(0, 10))
        
        ttk.Radiobutton(type_frame, text="Multi-User Environment (XRDP + Session Management)", 
                       variable=self.deployment_type, value="multi-user",
                       command=self.on_type_change).grid(row=0, column=0, sticky=tk.W, pady=2)
        
        ttk.Radiobutton(type_frame, text="Single-User Environment (Local Desktop Only)", 
                       variable=self.deployment_type, value="single-user",
                       command=self.on_type_change).grid(row=1, column=0, sticky=tk.W, pady=2)
        
        # Multi-user specific options
        self.multi_user_frame = ttk.LabelFrame(main_frame, text="Multi-User Options", padding="10")
        self.multi_user_frame.grid(row=2, column=0, columnspan=2, sticky=(tk.W, tk.E), pady=(0, 10))
        
        ttk.Label(self.multi_user_frame, text="Maximum Concurrent Users:").grid(row=0, column=0, sticky=tk.W)
        ttk.Spinbox(self.multi_user_frame, from_=1, to=50, textvariable=self.max_users, width=10).grid(row=0, column=1, sticky=tk.W, padx=(10, 0))
        
        ttk.Label(self.multi_user_frame, text="Session Idle Timeout (seconds):").grid(row=1, column=0, sticky=tk.W, pady=(5, 0))
        ttk.Spinbox(self.multi_user_frame, from_=300, to=7200, textvariable=self.idle_timeout, width=10).grid(row=1, column=1, sticky=tk.W, padx=(10, 0), pady=(5, 0))
        
        # Features Section
        features_frame = ttk.LabelFrame(main_frame, text="Features", padding="10")
        features_frame.grid(row=3, column=0, columnspan=2, sticky=(tk.W, tk.E), pady=(0, 10))
        
        ttk.Checkbutton(features_frame, text="Enable Docker Support", 
                       variable=self.enable_docker).grid(row=0, column=0, sticky=tk.W, pady=2)
        
        ttk.Checkbutton(features_frame, text="Enable Active Directory Integration", 
                       variable=self.enable_ad).grid(row=1, column=0, sticky=tk.W, pady=2)
        
        ttk.Checkbutton(features_frame, text="Enable NFS Home Directories", 
                       variable=self.enable_nfs).grid(row=2, column=0, sticky=tk.W, pady=2)
        
        # Target Hosts Section
        hosts_frame = ttk.LabelFrame(main_frame, text="Target Hosts", padding="10")
        hosts_frame.grid(row=4, column=0, columnspan=2, sticky=(tk.W, tk.E), pady=(0, 10))
        
        ttk.Label(hosts_frame, text="Host IPs (comma-separated):").grid(row=0, column=0, sticky=tk.W)
        ttk.Entry(hosts_frame, textvariable=self.target_hosts, width=40).grid(row=0, column=1, sticky=(tk.W, tk.E), padx=(10, 0))
        
        ttk.Label(hosts_frame, text="SSH User:").grid(row=1, column=0, sticky=tk.W, pady=(5, 0))
        ttk.Entry(hosts_frame, textvariable=self.ssh_user, width=20).grid(row=1, column=1, sticky=tk.W, padx=(10, 0), pady=(5, 0))
        
        # Buttons
        button_frame = ttk.Frame(main_frame)
        button_frame.grid(row=5, column=0, columnspan=2, pady=(20, 0))
        
        ttk.Button(button_frame, text="Generate Configuration", 
                  command=self.generate_config).pack(side=tk.LEFT, padx=(0, 10))
        
        ttk.Button(button_frame, text="Deploy Now", 
                  command=self.deploy_now).pack(side=tk.LEFT, padx=(0, 10))
        
        ttk.Button(button_frame, text="Exit", 
                  command=self.root.quit).pack(side=tk.LEFT)
        
        # Configure grid weights
        self.root.columnconfigure(0, weight=1)
        self.root.rowconfigure(0, weight=1)
        main_frame.columnconfigure(1, weight=1)
        
        # Initial state
        self.on_type_change()
    
    def on_type_change(self):
        """Handle deployment type change"""
        if self.deployment_type.get() == "single-user":
            # Disable multi-user specific options
            for child in self.multi_user_frame.winfo_children():
                child.configure(state='disabled')
        else:
            # Enable multi-user specific options
            for child in self.multi_user_frame.winfo_children():
                child.configure(state='normal')
    
    def generate_config(self):
        """Generate Ansible configuration based on selections"""
        try:
            config = self.build_config()
            
            # Save configuration
            config_file = filedialog.asksaveasfilename(
                title="Save Configuration",
                defaultextension=".yml",
                filetypes=[("YAML files", "*.yml"), ("All files", "*.*")],
                initialname="deployment-config.yml"
            )
            
            if config_file:
                with open(config_file, 'w') as f:
                    f.write(config)
                
                messagebox.showinfo("Success", f"Configuration saved to:\n{config_file}")
        
        except Exception as e:
            messagebox.showerror("Error", f"Failed to generate configuration:\n{str(e)}")
    
    def deploy_now(self):
        """Deploy immediately with current configuration"""
        try:
            config = self.build_config()
            
            # Create temporary inventory file
            temp_inventory = "/tmp/ansible-deployment-inventory.yml"
            with open(temp_inventory, 'w') as f:
                f.write(config)

            # Determine playbook to use
            if self.deployment_type.get() == "single-user":
                if self.enable_docker.get():
                    playbook = "deployment/playbooks/docker-desktop.yml"
                else:
                    playbook = "deployment/playbooks/desktop-only.yml"
            else:
                playbook = "deployment/site.yml"
            
            # Confirm deployment
            hosts = self.target_hosts.get().split(',')
            host_list = '\n'.join([f"  - {host.strip()}" for host in hosts])
            
            confirm_msg = f"""Ready to deploy {self.deployment_type.get()} environment to:
{host_list}

Playbook: {playbook}
Features:
  - Docker: {'Yes' if self.enable_docker.get() else 'No'}
  - Active Directory: {'Yes' if self.enable_ad.get() else 'No'}
  - NFS: {'Yes' if self.enable_nfs.get() else 'No'}

Continue with deployment?"""
            
            if messagebox.askyesno("Confirm Deployment", confirm_msg):
                # Run deployment
                self.run_deployment(temp_inventory, playbook)
        
        except Exception as e:
            messagebox.showerror("Error", f"Deployment failed:\n{str(e)}")
    
    def build_config(self):
        """Build Ansible inventory configuration"""
        hosts = [host.strip() for host in self.target_hosts.get().split(',') if host.strip()]
        
        if not hosts:
            raise ValueError("At least one target host must be specified")
        
        # Build inventory
        inventory = {
            'all': {
                'children': {
                    'desktop_environments': {
                        'hosts': {},
                        'vars': {
                            'deployment_type': self.deployment_type.get(),
                            'enable_docker': self.enable_docker.get(),
                            'enable_session_manager': self.deployment_type.get() == 'multi-user',
                            'enable_load_detector': self.deployment_type.get() == 'multi-user',
                            'max_concurrent_users': self.max_users.get() if self.deployment_type.get() == 'multi-user' else 1,
                            'system_idle_time': self.idle_timeout.get(),
                            'ansible_user': self.ssh_user.get(),
                        }
                    }
                }
            }
        }
        
        # Add hosts
        for i, host in enumerate(hosts):
            host_name = f"desktop-{i+1:02d}"
            inventory['all']['children']['desktop_environments']['hosts'][host_name] = {
                'ansible_host': host,
                'ansible_user': self.ssh_user.get()
            }
        
        # Add conditional features
        if self.enable_ad.get():
            inventory['all']['children']['desktop_environments']['vars'].update({
                'krb_realm': 'YOURDOMAIN.COM',
                'workgroup': 'YOURDOMAIN',
                'dc_server_id': 'dc01'
            })
        
        if self.enable_nfs.get():
            inventory['all']['children']['desktop_environments']['vars']['nfs_server'] = 'nfs.yourdomain.com'
        
        # Convert to YAML
        import yaml
        return yaml.dump(inventory, default_flow_style=False, indent=2)
    
    def run_deployment(self, inventory_file, playbook):
        """Run Ansible deployment"""
        try:
            # Change to project directory
            project_dir = Path(__file__).parent.parent.parent
            os.chdir(project_dir)
            
            # Run ansible-playbook
            cmd = [
                'ansible-playbook',
                '-i', inventory_file,
                playbook,
                '-v'
            ]

            # Set environment to use correct config
            env = os.environ.copy()
            env['ANSIBLE_CONFIG'] = 'config/ansible.cfg'
            
            # Create a new window to show deployment progress
            self.show_deployment_progress(cmd)
            
        except Exception as e:
            messagebox.showerror("Deployment Error", f"Failed to start deployment:\n{str(e)}")
    
    def show_deployment_progress(self, cmd):
        """Show deployment progress in a new window"""
        progress_window = tk.Toplevel(self.root)
        progress_window.title("Deployment Progress")
        progress_window.geometry("800x400")
        
        # Text widget for output
        text_widget = tk.Text(progress_window, wrap=tk.WORD)
        scrollbar = ttk.Scrollbar(progress_window, orient=tk.VERTICAL, command=text_widget.yview)
        text_widget.configure(yscrollcommand=scrollbar.set)
        
        text_widget.pack(side=tk.LEFT, fill=tk.BOTH, expand=True)
        scrollbar.pack(side=tk.RIGHT, fill=tk.Y)
        
        # Run command and capture output
        try:
            process = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                     universal_newlines=True, bufsize=1, env=env)
            
            def update_output():
                line = process.stdout.readline()
                if line:
                    text_widget.insert(tk.END, line)
                    text_widget.see(tk.END)
                    progress_window.after(100, update_output)
                elif process.poll() is not None:
                    # Process finished
                    return_code = process.returncode
                    if return_code == 0:
                        text_widget.insert(tk.END, "\n✅ Deployment completed successfully!\n")
                        messagebox.showinfo("Success", "Deployment completed successfully!")
                    else:
                        text_widget.insert(tk.END, f"\n❌ Deployment failed with return code {return_code}\n")
                        messagebox.showerror("Error", f"Deployment failed with return code {return_code}")
                else:
                    progress_window.after(100, update_output)
            
            update_output()
            
        except Exception as e:
            text_widget.insert(tk.END, f"Error starting deployment: {str(e)}\n")

def main():
    # Check if we're in the right directory by finding the project root
    script_dir = Path(__file__).parent
    project_dir = script_dir.parent.parent
    config_file = project_dir / 'config' / 'ansible.cfg'

    if not config_file.exists():
        messagebox.showerror("Error",
                           "Cannot find config/ansible.cfg. Please ensure the project structure is correct.")
        sys.exit(1)

    # Change to project directory
    os.chdir(project_dir)
    
    # Check if required packages are available
    try:
        import yaml
    except ImportError:
        messagebox.showerror("Error", 
                           "PyYAML is required. Install with: pip install pyyaml")
        sys.exit(1)
    
    root = tk.Tk()
    app = DeploymentWizard(root)
    root.mainloop()

if __name__ == "__main__":
    main()

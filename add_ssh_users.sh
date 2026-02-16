#!/bin/bash
set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   echo -e "${RED}This script must be run as root${NC}" 
   exit 1
fi

echo -e "${GREEN}=== Ubuntu 24.04 SSH User Setup ===${NC}\n"

# Configuration
GITHUB_USER="github-actions"
ADMIN_USER="newadmin"

# You can change these usernames here or pass them as arguments
if [ ! -z "$1" ]; then
    GITHUB_USER="$1"
fi
if [ ! -z "$2" ]; then
    ADMIN_USER="$2"
fi

echo -e "${YELLOW}Creating users:${NC}"
echo "  - GitHub Actions User: $GITHUB_USER"
echo "  - Admin User: $ADMIN_USER"
echo ""

# Function to create user with SSH access
create_user_with_ssh() {
    local username=$1
    local is_admin=$2
    
    echo -e "${GREEN}Creating user: $username${NC}"
    
    # Create user with home directory
    if id "$username" &>/dev/null; then
        echo -e "${YELLOW}User $username already exists, skipping creation${NC}"
    else
        useradd -m -s /bin/bash "$username"
        echo -e "${GREEN}✓ User $username created${NC}"
    fi
    
    # Add to sudo group if admin
    if [ "$is_admin" = true ]; then
        usermod -aG sudo "$username"
        echo -e "${GREEN}✓ Added $username to sudo group${NC}"
    fi
    
    # Create .ssh directory
    local ssh_dir="/home/$username/.ssh"
    mkdir -p "$ssh_dir"
    chmod 700 "$ssh_dir"
    
    # Create authorized_keys file
    touch "$ssh_dir/authorized_keys"
    chmod 600 "$ssh_dir/authorized_keys"
    
    # Set ownership
    chown -R "$username:$username" "$ssh_dir"
    
    echo -e "${GREEN}✓ SSH directory created for $username${NC}"
    echo -e "${YELLOW}➜ Add public key to: $ssh_dir/authorized_keys${NC}"
    echo ""
}

# Create GitHub Actions user (non-admin)
create_user_with_ssh "$GITHUB_USER" false

# Create Admin user
create_user_with_ssh "$ADMIN_USER" true

# Ensure SSH server is configured properly
echo -e "${GREEN}Checking SSH configuration...${NC}"

SSHD_CONFIG="/etc/ssh/sshd_config"
BACKUP_CONFIG="/etc/ssh/sshd_config.backup.$(date +%Y%m%d_%H%M%S)"

# Create backup
cp "$SSHD_CONFIG" "$BACKUP_CONFIG"
echo -e "${GREEN}✓ SSH config backed up to: $BACKUP_CONFIG${NC}"

# Ensure important settings are enabled
if ! grep -q "^PubkeyAuthentication yes" "$SSHD_CONFIG"; then
    echo "PubkeyAuthentication yes" >> "$SSHD_CONFIG"
    echo -e "${GREEN}✓ Enabled PubkeyAuthentication${NC}"
fi

if ! grep -q "^PasswordAuthentication" "$SSHD_CONFIG"; then
    echo "PasswordAuthentication no" >> "$SSHD_CONFIG"
    echo -e "${GREEN}✓ Disabled PasswordAuthentication (SSH keys only)${NC}"
fi

# Test SSH configuration
if sshd -t; then
    echo -e "${GREEN}✓ SSH configuration is valid${NC}"
    
    # Restart SSH service
    echo -e "${ORANGE}✓ SSH service restart attampt ${NC}"
    systemctl restart ssh
    echo -e "${GREEN}✓ SSH service restarted${NC}"
else
    echo -e "${RED}✗ SSH configuration has errors!${NC}"
    echo -e "${YELLOW}Restoring backup...${NC}"
    cp "$BACKUP_CONFIG" "$SSHD_CONFIG"
    exit 1
fi

echo ""
echo -e "${GREEN}=== Setup Complete ===${NC}\n"
echo -e "${YELLOW}Next steps:${NC}"
echo "1. Add SSH public keys to authorized_keys files:"
echo "   - For $GITHUB_USER: /home/$GITHUB_USER/.ssh/authorized_keys"
echo "   - For $ADMIN_USER: /home/$ADMIN_USER/.ssh/authorized_keys"
echo ""
echo "2. Example command to add a key:"
echo "   echo 'ssh-rsa AAAA...' >> /home/$GITHUB_USER/.ssh/authorized_keys"
echo ""
echo "3. Test SSH connection:"
echo "   ssh $GITHUB_USER@your-server-ip"
echo "   ssh $ADMIN_USER@your-server-ip"
echo ""
echo -e "${GREEN}Users created:${NC}"
echo "  ✓ $GITHUB_USER (standard user for GitHub Actions)"
echo "  ✓ $ADMIN_USER (admin user with sudo privileges)"

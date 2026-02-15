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

# Function to add SSH key
add_ssh_key() {
    local username=$1
    local pubkey=$2
    
    if [ -z "$username" ] || [ -z "$pubkey" ]; then
        echo -e "${RED}Usage: add_ssh_key <username> <public_key>${NC}"
        return 1
    fi
    
    # Check if user exists
    if ! id "$username" &>/dev/null; then
        echo -e "${RED}User $username does not exist${NC}"
        return 1
    fi
    
    local authorized_keys="/home/$username/.ssh/authorized_keys"
    
    # Create .ssh directory if it doesn't exist
    mkdir -p "/home/$username/.ssh"
    chmod 700 "/home/$username/.ssh"
    
    # Add the key
    echo "$pubkey" >> "$authorized_keys"
    
    # Set proper permissions
    chmod 600 "$authorized_keys"
    chown -R "$username:$username" "/home/$username/.ssh"
    
    echo -e "${GREEN}✓ SSH key added for user: $username${NC}"
}

echo -e "${GREEN}=== Add SSH Public Keys ===${NC}\n"

# Check arguments
if [ $# -eq 0 ]; then
    echo "Usage: $0 <username> <public_key>"
    echo ""
    echo "Example:"
    echo "  $0 github-actions 'ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAAB...'"
    echo ""
    echo "Or read from a file:"
    echo "  $0 github-actions \"\$(cat ~/.ssh/id_rsa.pub)\""
    echo ""
    exit 1
fi

USERNAME=$1
PUBKEY=$2

add_ssh_key "$USERNAME" "$PUBKEY"

echo ""
echo -e "${GREEN}Done! You can now test the connection:${NC}"
echo "  ssh $USERNAME@\$(hostname -I | awk '{print \$1}')"

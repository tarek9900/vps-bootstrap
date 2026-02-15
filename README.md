# Ubuntu 24.04 SSH User Setup Guide

## Quick Start

### 1. Download and run the main script

```bash
# Download the script (or copy it to your server)
sudo bash add_ssh_users.sh
```

This will create two users:
- `github-actions` - Standard user for GitHub Actions
- `newadmin` - Admin user with sudo privileges

### 2. Add SSH public keys

**Option A: Add keys manually**
```bash
# For github-actions user
sudo bash -c 'echo "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQ..." >> /home/github-actions/.ssh/authorized_keys'

# For newadmin user
sudo bash -c 'echo "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQ..." >> /home/newadmin/.ssh/authorized_keys'
```

**Option B: Use the helper script**
```bash
sudo bash add_ssh_key.sh github-actions "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQ..."
sudo bash add_ssh_key.sh newadmin "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQ..."
```

### 3. Test the connection

```bash
ssh github-actions@your-server-ip
ssh newadmin@your-server-ip
```

---

## Detailed Instructions

### Customizing Usernames

You can specify custom usernames as arguments:

```bash
sudo bash add_ssh_users.sh gh-runner myadmin
```

This will create:
- First argument: GitHub Actions user (default: `github-actions`)
- Second argument: Admin user (default: `newadmin`)

### Generating SSH Keys (if you don't have them)

**On your local machine or GitHub Actions runner:**

```bash
# Generate a new SSH key pair
ssh-keygen -t ed25519 -C "github-actions@your-repo" -f ~/.ssh/gh_actions_key

# Or for RSA (more compatible)
ssh-keygen -t rsa -b 4096 -C "github-actions@your-repo" -f ~/.ssh/gh_actions_key

# View the public key
cat ~/.ssh/gh_actions_key.pub
```

For the admin user:
```bash
ssh-keygen -t ed25519 -C "admin@your-server" -f ~/.ssh/admin_key
cat ~/.ssh/admin_key.pub
```

### What the Script Does

1. **Creates two users:**
   - GitHub Actions user: standard permissions, can only access via SSH
   - Admin user: sudo privileges, can execute administrative commands

2. **Sets up SSH directories:**
   - Creates `/home/username/.ssh/` with correct permissions (700)
   - Creates `authorized_keys` file with correct permissions (600)

3. **Configures SSH server:**
   - Enables `PubkeyAuthentication`
   - Disables `PasswordAuthentication` (forces SSH key auth only)
   - Backs up the original config
   - Restarts SSH service

### Security Best Practices

1. **Disable password authentication** (done by script)
2. **Use strong SSH keys** (Ed25519 or RSA 4096-bit)
3. **Restrict sudo access** for the GitHub Actions user
4. **Use different keys** for different purposes
5. **Rotate keys regularly**

### GitHub Actions Configuration

In your GitHub repository, add the private key as a secret:

1. Go to: Settings → Secrets and variables → Actions
2. Add new secret: `SSH_PRIVATE_KEY`
3. Paste the contents of your private key file

Example workflow:

```yaml
name: Deploy

on:
  push:
    branches: [ main ]

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - name: Setup SSH
        run: |
          mkdir -p ~/.ssh
          echo "${{ secrets.SSH_PRIVATE_KEY }}" > ~/.ssh/id_rsa
          chmod 600 ~/.ssh/id_rsa
          ssh-keyscan -H your-server-ip >> ~/.ssh/known_hosts
      
      - name: Deploy via SSH
        run: |
          ssh github-actions@your-server-ip "cd /path/to/app && git pull && ./deploy.sh"
```

### Troubleshooting

**Connection refused:**
```bash
# Check if SSH service is running
sudo systemctl status sshd

# Check SSH logs
sudo tail -f /var/log/auth.log
```

**Permission denied (publickey):**
```bash
# Verify key permissions on server
ls -la /home/github-actions/.ssh/

# Should show:
# drwx------ (700) .ssh directory
# -rw------- (600) authorized_keys file

# Fix permissions if needed
sudo chmod 700 /home/github-actions/.ssh
sudo chmod 600 /home/github-actions/.ssh/authorized_keys
sudo chown -R github-actions:github-actions /home/github-actions/.ssh
```

**Test SSH with verbose output:**
```bash
ssh -v github-actions@your-server-ip
```

### Removing Users

If you need to remove the users later:

```bash
sudo userdel -r github-actions
sudo userdel -r newadmin
```

### Additional Configuration

**Limit SSH access to specific IPs (optional):**

Edit `/etc/ssh/sshd_config`:
```bash
Match User github-actions
    AllowUsers github-actions@192.168.1.100
```

**Restrict user to specific commands (optional):**

In `/home/github-actions/.ssh/authorized_keys`, prefix the key with:
```
command="/path/to/allowed/script.sh" ssh-rsa AAAAB3...
```

---

## Files Included

1. **add_ssh_users.sh** - Main setup script
2. **add_ssh_key.sh** - Helper script to add SSH keys
3. **README.md** - This documentation

## Support

If you encounter issues:
1. Check `/var/log/auth.log` for SSH errors
2. Verify firewall allows port 22: `sudo ufw status`
3. Test SSH config: `sudo sshd -t`

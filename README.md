# GitHub Actions Runner - Automated Setup

An interactive bash script that automates the complete setup of self-hosted GitHub Actions runners on Linux systems with a user-friendly, colorized interface.

## ✨ Features

- 🚀 **Fully Automated** - One-command setup from download to service installation
- 🎨 **Interactive Configuration** - User-friendly prompts with sensible defaults
- 🏢 **Flexible Repository Support** - Works with both personal and organization repositories
- 🔄 **Automatic Service Management** - Installs and starts runner as a systemd service
- 🎯 **Smart Error Handling** - Clear error messages with troubleshooting hints
- 📦 **Version Pinned** - Uses GitHub Actions Runner v2.321.0 (linux-x64)
- 🔍 **Dependency Validation** - Checks for required tools before proceeding
- 💬 **Colorized Output** - Easy-to-read status messages and progress indicators

## 📋 Prerequisites

### System Requirements
- **Operating System**: Linux (x64 architecture)
- **Privileges**: `sudo` access for service installation

### Required Tools
The script will verify these are installed before proceeding:
- `curl` - For downloading runner package and API calls
- `tar` - For extracting runner archive
- `jq` - For parsing JSON responses
- `sudo` - For service installation

Install missing dependencies on Ubuntu/Debian:
```bash
sudo apt-get update
sudo apt-get install -y curl tar jq
```

Install on RHEL/CentOS/Fedora:
```bash
sudo yum install -y curl tar jq
```

### GitHub Personal Access Token (PAT)

You'll need a GitHub PAT with the appropriate permissions:

**For Personal Repositories:**
- `repo` (Full control of private repositories)

**For Organization Repositories:**
- `admin:org` → `manage_runners:org` (Manage organization runners and runner groups)

[Create a Personal Access Token →](https://github.com/settings/tokens/new?scopes=repo,admin:org&description=GitHub%20Runner%20Setup)

## 🚀 Quick Start

1. **Clone the repository:**
   ```bash
   git clone https://github.com/yourusername/Github-Runner-Setup.git
   cd Github-Runner-Setup
   ```

2. **Make the script executable:**
   ```bash
   chmod +x setup-github-runner.sh
   ```

3. **Run the setup script:**
   ```bash
   ./setup-github-runner.sh
   ```

4. **Follow the interactive prompts** to configure your runner

## 🔧 Configuration Options

During setup, you'll be prompted for the following information:

| Prompt | Description | Default Example |
|--------|-------------|-----------------|
| **Base Directory** | Parent directory for runner installation | `/u000/runners` |
| **Runner Folder** | Subfolder name for this runner | `frontend-runner` |
| **Repo Type** | Personal (1) or Organization (2) | - |
| **Owner/Organization** | GitHub username or org name | - |
| **Repository Name** | Target repository for the runner | - |
| **PAT Token** | Personal Access Token (hidden input) | - |
| **Runner Name** | Display name in GitHub UI | Same as folder name |
| **Labels** | Comma-separated runner labels | `self-hosted,linux` |

### Example Configuration Flow

```
📂  Base directory to create the runner in (e.g. /u000/runners) [/u000/runners]: 
📁  Runner folder name (will be created inside the base dir) [frontend-runner]: my-app-runner
  
  Repo type:
    1) Personal repository
    2) Organisation repository
  Select [1/2]: 1
  
👤  Your GitHub username: octocat
📦  Repository name: my-awesome-app
🔑  Personal Access Token (PAT) – input is hidden: 
🏷️   Runner name [my-app-runner]: 
🏷️   Runner labels (comma-separated) [self-hosted,linux]: self-hosted,linux,production
```

## 📦 What the Script Does

The automated setup performs these steps:

1. ✅ **Validates dependencies** - Checks for required tools
2. 🔑 **Fetches registration token** - Uses GitHub API to get a temporary registration token
3. 📁 **Creates runner directory** - Sets up the installation folder
4. ⬇️ **Downloads runner package** - Fetches the official GitHub Actions runner (v2.321.0)
5. 📦 **Extracts archive** - Unpacks the runner files
6. ⚙️ **Configures runner** - Registers the runner with your repository
7. 🔧 **Installs service** - Sets up systemd service for automatic startup
8. ▶️ **Starts service** - Launches the runner immediately

## 🎯 Post-Installation

### Verify Runner Status

After successful installation, verify your runner is active:

1. **Check in GitHub UI:**
   ```
   https://github.com/OWNER/REPO/settings/actions/runners
   ```

2. **Check service status:**
   ```bash
   cd /u000/runners/your-runner-folder
   sudo ./svc.sh status
   ```

3. **View runner logs:**
   ```bash
   sudo journalctl -u actions.runner.* -f
   ```

### Service Management

Common service commands (run from runner directory):

```bash
# Check status
sudo ./svc.sh status

# Stop runner
sudo ./svc.sh stop

# Start runner
sudo ./svc.sh start

# Restart runner
sudo ./svc.sh stop && sudo ./svc.sh start

# Uninstall service
sudo ./svc.sh uninstall
```

### Remove Runner

To completely remove a runner:

1. Stop and uninstall the service:
   ```bash
   cd /u000/runners/your-runner-folder
   sudo ./svc.sh stop
   sudo ./svc.sh uninstall
   ```

2. Remove it from GitHub:
   ```bash
   ./config.sh remove --token YOUR_PAT_TOKEN
   ```

3. Delete the directory:
   ```bash
   cd ..
   rm -rf your-runner-folder
   ```

## 🔍 Troubleshooting

### Common Issues

**❌ GitHub API returned HTTP 404/401**
- **Cause**: Invalid PAT token, wrong repository name, or insufficient permissions
- **Solution**: 
  - Verify your PAT token has the correct scopes (`repo` or `manage_runners:org`)
  - Check owner/repository names are correct
  - Ensure the token hasn't expired

**❌ Missing dependencies**
- **Cause**: Required tools (`curl`, `tar`, `jq`, `sudo`) not installed
- **Solution**: Install missing packages using your package manager (see Prerequisites)

**❌ Permission denied errors**
- **Cause**: Insufficient permissions to create directories or install service
- **Solution**: 
  - Ensure you have write access to the base directory
  - Verify sudo access is available

**❌ Runner offline/not appearing**
- **Cause**: Service not running or network issues
- **Solution**:
  ```bash
  sudo ./svc.sh status
  sudo journalctl -u actions.runner.* -n 50
  ```

**❌ Port/Network conflicts**
- **Cause**: Firewall blocking GitHub communication
- **Solution**: Ensure outbound HTTPS (443) access to `github.com` and `*.actions.githubusercontent.com`

### View Detailed Logs

```bash
# Real-time logs
sudo journalctl -u actions.runner.* -f

# Last 100 lines
sudo journalctl -u actions.runner.* -n 100

# Logs since last boot
sudo journalctl -u actions.runner.* -b
```

## 🔐 Security Considerations

- **Store PAT securely** - Never commit your Personal Access Token to version control
- **Limit PAT scope** - Use tokens with minimum required permissions
- **Runner isolation** - Run in isolated environments for untrusted workflows
- **Regular updates** - Keep runner version updated (currently v2.321.0)
- **Monitor runner activity** - Regularly check runner logs for unexpected behavior

## 📚 Additional Resources

- [GitHub Actions Documentation](https://docs.github.com/en/actions)
- [Self-hosted Runners Guide](https://docs.github.com/en/actions/hosting-your-own-runners)
- [Runner Releases](https://github.com/actions/runner/releases)
- [Security Hardening for Self-hosted Runners](https://docs.github.com/en/actions/security-guides/security-hardening-for-github-actions#hardening-for-self-hosted-runners)

## 📄 License

This project is open source and available under the [MIT License](LICENSE).

## 🤝 Contributing

Contributions, issues, and feature requests are welcome! Feel free to check the [issues page](../../issues).

## 👤 Author

Your contribution to making GitHub Actions runner setup easier is appreciated!

---

**Note**: This script is designed for Linux x64 systems. For other architectures or operating systems, modify the `RUNNER_ARCH` variable in the script accordingly.

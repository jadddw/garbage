# 🚀 Git Auto Sync - First-Time Setup Guide

> **For New Users**: This guide assumes you have **ZERO prior knowledge** and helps you set up everything from scratch.

---

## 📋 Quick Start Checklist

Before using Git Auto Sync, you need:

- [ ] Windows 10/11 with Administrator privileges
- [ ] Git installed
- [ ] Git user configured (name + email)
- [ ] GitHub account with Personal Access Token
- [ ] Your own GitHub repository
- [ ] (Optional) Proxy configured if in China

**Estimated setup time**: 10-15 minutes

---

## ⚙️ Step-by-Step Setup

### Step 0: Run Environment Check (Recommended)

Before starting, run the automated checker to see what needs to be configured:

```powershell
# Right-click PowerShell -> "Run as Administrator"
cd C:\Path\To\Claude-Git-Auto-Sync-Windows
.\check-environment.ps1
```

**What it checks**:
- ✅ Git installation
- ✅ Git user configuration
- ✅ Repository URL (warns if using default)
- ✅ GitHub connectivity
- ✅ Proxy settings
- ✅ Authentication setup
- ✅ Administrator privileges

**Expected output**: Either "SUCCESS: All checks passed!" or a list of issues to fix.

---

### Step 1: Install Git

**Check if Git is already installed**:
```powershell
git --version
```

**If you see version number** (e.g., "git version 2.49.0"):
✅ Git is installed, skip to Step 2.

**If you see error** ("git is not recognized"):
❌ You need to install Git.

**How to install Git**:

1. **Download Git**:
   - Global: https://git-scm.com/download/win
   - China mirror: https://registry.npmmirror.com/-/binary/git-for-windows/

2. **Run installer**:
   - Choose default settings (click "Next" through all steps)
   - IMPORTANT: Check "Add Git to PATH" option

3. **Verify installation**:
   ```powershell
   # Close and reopen PowerShell, then run:
   git --version
   ```

---

### Step 2: Configure Git User

Git needs to know who you are for commit attribution.

```powershell
# Set your name (can be any name)
git config --global user.name "Your Name"

# Set your email (use GitHub no-reply email for privacy)
git config --global user.email "yourname@users.noreply.github.com"

# Verify configuration
git config --global user.name
git config --global user.email
```

**Finding your GitHub no-reply email**:
1. Go to https://github.com/settings/emails
2. Find: `username@users.noreply.github.com`
3. Use this email in git config

---

### Step 3: Configure Proxy (For Users in China)

⚠️ **Skip this step if you're NOT in China or can access GitHub directly.**

#### Why do I need a proxy?

GitHub is blocked in mainland China. You need a proxy tool to access it.

#### Common proxy tools:
- Clash for Windows
- Clash Verge (recommended)
- V2rayN
- Shadowsocks

#### How to configure proxy:

1. **Find your proxy port**:
   - Open your proxy tool (e.g., Clash Verge)
   - Look for "HTTP Port" or "Port" setting
   - Common values: 7890, 7897, 1080

2. **Configure Git to use proxy**:
   ```powershell
   # Replace 7897 with your actual proxy port
   git config --global http.proxy http://127.0.0.1:7897
   git config --global https.proxy http://127.0.0.1:7897
   ```

3. **Verify proxy**:
   ```powershell
   # Should show your proxy address
   git config --global http.proxy
   ```

4. **Test GitHub connectivity**:
   ```powershell
   # Should succeed if proxy is working
   Test-NetConnection -ComputerName github.com -Port 443
   ```

#### Troubleshooting proxy issues:

**Problem**: "Failed to connect to github.com"

**Solutions**:
1. Check if proxy tool is running
2. Verify proxy port number is correct
3. Try system proxy instead:
   ```powershell
   # Remove Git proxy config
   git config --global --unset http.proxy
   git config --global --unset https.proxy

   # Set Windows system proxy in Settings
   # Settings -> Network & Internet -> Proxy -> Manual proxy setup
   ```

---

### Step 4: Create GitHub Repository

You need your own GitHub repository to sync files to.

#### Option 1: Use existing repository
If you already have a repository, skip to Step 5 and use its URL.

#### Option 2: Create new repository

1. **Go to GitHub**:
   - Visit https://github.com/new
   - Login if not already logged in

2. **Configure repository**:
   - Repository name: Any name (e.g., "my-backup", "auto-sync")
   - Description: Optional
   - Visibility: **Choose carefully!**
     - 🔓 Public: Anyone can see your files
     - 🔒 Private: Only you can see (recommended for personal files)
   - **DO NOT** initialize with README/gitignore/license

3. **Create repository**:
   - Click "Create repository"
   - Copy the HTTPS URL: `https://github.com/username/repo-name.git`

---

### Step 5: Create GitHub Personal Access Token

GitHub requires a token (password) for authentication.

#### What is a Personal Access Token?

It's like a password, but:
- More secure (can be revoked without changing main password)
- Can have limited permissions
- Required for Git operations over HTTPS

#### How to create token:

1. **Go to GitHub Settings**:
   - Visit https://github.com/settings/tokens
   - Or: Click profile picture -> Settings -> Developer settings -> Personal access tokens -> Tokens (classic)

2. **Generate new token**:
   - Click "Generate new token" -> "Generate new token (classic)"
   - Note: A descriptive name (e.g., "Git Auto Sync")
   - Expiration: 90 days or No expiration (choose based on your security preference)
   - Scopes: Check **"repo"** (full control of private repositories)
   - Click "Generate token"

3. **IMPORTANT: Save your token**:
   - ⚠️ **Copy the token immediately!** You can only see it once!
   - Save it in a secure place (password manager, encrypted file)
   - Example token: `ghp_xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx`

4. **When will I need this token?**:
   - First time you push to GitHub
   - Git will prompt: "Username: " → Enter your GitHub username
   - Git will prompt: "Password: " → **Paste your token** (NOT your GitHub password!)

#### Optional: Configure credential helper

To avoid entering token every time:

```powershell
# Windows Credential Manager (recommended)
git config --global credential.helper manager

# Alternative: Store in plain text (NOT recommended for sensitive repos)
git config --global credential.helper store
```

After this, you'll only need to enter the token once, and Windows will remember it.

---

### Step 6: Modify Repository URL

⚠️ **CRITICAL STEP!** The script uses a default repository URL that points to the developer's repo. You MUST change it to your own!

#### How to modify:

1. **Open the script file**:
   - File: `C:\Path\To\Claude-Git-Auto-Sync-Windows\git-auto-push-en.ps1`
   - Right-click -> Edit (or open with Notepad)

2. **Find line 22**:
   ```powershell
   [string]$RemoteUrl = "https://github.com/jadddw/garbage.git",
   ```

3. **Replace with your repository URL**:
   ```powershell
   [string]$RemoteUrl = "https://github.com/YOUR-USERNAME/YOUR-REPO.git",
   ```

4. **Save and close**:
   - Press Ctrl+S to save
   - Close the editor

5. **Verify change**:
   ```powershell
   # Run environment check again
   .\check-environment.ps1

   # Should show: OK: https://github.com/YOUR-USERNAME/YOUR-REPO.git
   ```

#### Why is this important?

- The default URL points to the developer's personal repository
- If you don't change it, your files will try to sync to someone else's repo (and fail)
- You'll see authentication errors because you don't have permission to that repo

---

### Step 7: Create Your First Sync Task

Now you're ready to create a sync task!

#### Interactive mode (recommended for first time):

```powershell
# Run as Administrator!
cd C:\Path\To\Claude-Git-Auto-Sync-Windows
.\setup-task-scheduler-en.ps1
```

**The script will ask**:

1. **Repository Path**: The folder you want to sync
   - Example: `C:\Projects\MyApp`
   - Can be any folder (doesn't need to be a git repo)

2. **Branch Name**: A unique name for this sync task
   - Example: `my-app`
   - Use project name or folder name
   - Each synced folder should have a different branch

3. **Task Name**: Auto-generated as `Git-Auto-Sync-<branch>`
   - Just press Enter to accept default

4. **Push Interval**: How often to sync (in minutes)
   - Default: 30 minutes
   - Recommended: 15-60 minutes
   - Lower = more frequent syncing, higher CPU/network usage

5. **Safe Mode**: Choose file tracking strategy
   - **N** (Convenient): Track all files except sensitive ones (recommended for most cases)
   - **Y** (Safe): Ignore all files by default, manually specify what to track

#### Command-line mode (if you know parameters):

```powershell
.\setup-task-scheduler-en.ps1 `
  -RepoPath "C:\Projects\MyApp" `
  -Branch "my-app" `
  -PushIntervalMinutes 30
```

**With path containing spaces**:
```powershell
.\setup-task-scheduler-en.ps1 `
  -RepoPath "C:\My Projects\Web App" `
  -Branch "webapp" `
  -PushIntervalMinutes 30
```

---

### Step 8: Verify Task Creation

```powershell
# List all Git Auto Sync tasks
Get-ScheduledTask | Where-Object {$_.TaskName -like 'Git-Auto-Sync*'}
```

**Expected output**:
```
TaskName                 State
--------                 -----
Git-Auto-Sync-my-app     Ready
```

**State should be "Ready"** - this means the task is created and will start syncing.

---

## 🎯 First Sync - What to Expect

### What happens automatically:

1. **Task Scheduler triggers the script** (at your specified interval)
2. **Script checks** if folder is a git repository
3. **If not, initializes**:
   - Runs `git init`
   - Creates `.gitignore` file
   - Configures remote URL
   - Creates orphan branch
4. **Adds files** to staging area
5. **Creates commit** with timestamp
6. **Pushes to GitHub**

### First push - Authentication:

The first time the script pushes to GitHub, you'll see a prompt:

```
Username for 'https://github.com': YOUR-USERNAME
Password for 'https://YOUR-USERNAME@github.com':
```

**Enter**:
- Username: Your GitHub username
- Password: **Your Personal Access Token** (NOT your GitHub password!)

⚠️ **NOTE**: If you configured credential helper, you'll only see this prompt once.

### Checking if sync worked:

1. **Check GitHub repository**:
   - Go to `https://github.com/YOUR-USERNAME/YOUR-REPO`
   - Click "Branches" dropdown
   - You should see your branch (e.g., "my-app")
   - Click the branch to see your files

2. **Check local sync log** (if enabled):
   - Look in your synced folder for `.git/sync.lock`
   - This file contains the process ID of the running sync

---

## 🛠️ Common Issues and Solutions

### Issue 1: "Git is not recognized"

**Symptom**: Error when running git commands

**Solution**:
1. Install Git (see Step 1)
2. Close and reopen PowerShell
3. Run `git --version` to verify

---

### Issue 2: "Permission denied" when pushing

**Symptom**: Push fails with authentication error

**Solutions**:
1. **Check if token is correct**:
   - Regenerate token on GitHub
   - Try pushing manually: `cd YOUR-FOLDER && git push`

2. **Check if repository URL is correct**:
   - Open `git-auto-push-en.ps1`
   - Verify line 22 has YOUR repository URL

3. **Check repository permissions**:
   - Private repo: Token must have "repo" scope
   - Organization repo: You must be a member with write access

---

### Issue 3: "Failed to connect to github.com"

**Symptom**: Network connection error

**Solutions (for users in China)**:
1. **Verify proxy is running**:
   - Open your proxy tool (Clash, V2ray, etc.)
   - Check if it's connected

2. **Verify proxy port**:
   ```powershell
   git config --global http.proxy
   # Should match your proxy tool's port
   ```

3. **Test connectivity**:
   ```powershell
   Test-NetConnection -ComputerName github.com -Port 443
   # Should show TcpTestSucceeded: True
   ```

4. **Try system proxy** instead of Git proxy:
   - Windows Settings -> Network & Internet -> Proxy
   - Enable "Use a proxy server"
   - Address: 127.0.0.1
   - Port: Your proxy port (e.g., 7897)

**Solutions (for users outside China)**:
1. Check your internet connection
2. Check if GitHub is down: https://www.githubstatus.com/
3. Try again later

---

### Issue 4: Task created but not syncing

**Symptom**: Task shows as "Ready" but files don't appear on GitHub

**Diagnosis**:
```powershell
# Manually trigger the task
Start-ScheduledTask -TaskName "Git-Auto-Sync-YOUR-BRANCH"

# Wait 10 seconds, then check task info
Get-ScheduledTaskInfo -TaskName "Git-Auto-Sync-YOUR-BRANCH"
```

**Check LastTaskResult**:
- `0` = Success ✅
- Non-zero = Error ❌

**If error, check logs**:
1. Open your synced folder
2. Check if `.git` folder was created
3. Check for error messages in Event Viewer:
   - Event Viewer -> Task Scheduler -> History
   - Find your task name

---

### Issue 5: Safe Mode - No files are syncing

**Symptom**: Task runs successfully but GitHub branch is empty (only .gitignore)

**Explanation**: This is **expected behavior** in Safe Mode!

Safe Mode uses a whitelist approach - all files are ignored by default.

**Solution**:
1. Open your synced folder
2. Open `.gitignore` file
3. Find the section:
   ```gitignore
   # ============================================
   # TODO: Manually add files you want to track
   # ============================================
   ```
4. Add tracking rules using `!` prefix:
   ```gitignore
   # Track all PowerShell scripts
   !*.ps1
   !*.bat

   # Track src folder
   !src/
   !src/**

   # Track documentation
   !*.md
   ```
5. Save the file
6. Wait for next sync cycle (or manually trigger)

**If you want to switch to Convenient Mode**:
- Delete the task using `manage-tasks.ps1`
- Recreate without `-SafeMode` flag

---

## 📊 Understanding the Two Modes

### Convenient Mode (Default)

**Strategy**: Blacklist - track everything except specific files

**Pros**:
- ✅ Works immediately after creation
- ✅ New files automatically tracked
- ✅ Good for code projects

**Cons**:
- ⚠️ Might track unwanted files if you're not careful

**Auto-ignored files**:
- Sensitive: `.env`, `*.key`, `*.pem`, `credentials.*`, `token.*`
- Temporary: `*.tmp`, `*.log`, `*.bak`
- IDE: `.vscode/`, `.idea/`
- Dependencies: `node_modules/`, `__pycache__/`, `dist/`, `build/`

### Safe Mode

**Strategy**: Whitelist - ignore everything except specified files

**Pros**:
- ✅ Maximum security
- ✅ Precise control
- ✅ Never accidentally expose files

**Cons**:
- ⚠️ Requires manual configuration
- ⚠️ Initially syncs nothing (only .gitignore)

**Use case**: Projects with sensitive data, mixed folders, when unsure what to track

---

## 🎓 Understanding Key Concepts

### What is a Git branch?

A branch is like a separate workspace in your repository. This tool creates **orphan branches** - branches with no history connection to others.

**Why orphan branches?**
- Each synced folder gets its own independent branch
- No conflicts between different folders
- Clean history (no inherited commits)

### What is .gitignore?

A file that tells Git which files to ignore (not track).

**Example**:
```gitignore
# Ignore all .log files
*.log

# Ignore secrets folder
secrets/

# But track this specific file
!important.log
```

### What is Task Scheduler?

Windows built-in tool that runs programs automatically at specified times.

**How this tool uses it**:
- Creates a task that runs every N minutes
- Task executes `git-auto-push-en.ps1` with your folder path
- Script checks for changes and pushes to GitHub
- Task continues running until you disable it

### What is a Personal Access Token?

A token (password alternative) for GitHub authentication.

**Why not use regular password?**
- GitHub disabled password authentication in 2021
- Tokens are more secure (can be revoked)
- Tokens can have limited permissions

---

## 🚀 Quick Reference Commands

### Check system status:
```powershell
# Run environment checker
.\check-environment.ps1

# List all sync tasks
Get-ScheduledTask | Where-Object {$_.TaskName -like 'Git-Auto-Sync*'}

# Check task details
Get-ScheduledTaskInfo -TaskName "Git-Auto-Sync-BRANCH"
```

### Manage tasks:
```powershell
# Interactive manager (recommended)
.\MANAGE-TASKS.bat

# Or use PowerShell script
.\manage-tasks.ps1

# Manual task control
Enable-ScheduledTask -TaskName "Git-Auto-Sync-BRANCH"
Disable-ScheduledTask -TaskName "Git-Auto-Sync-BRANCH"
Start-ScheduledTask -TaskName "Git-Auto-Sync-BRANCH"
```

### Git configuration:
```powershell
# View all Git settings
git config --global --list

# View specific settings
git config --global user.name
git config --global http.proxy

# Modify settings
git config --global user.name "New Name"
git config --global http.proxy http://127.0.0.1:7897
```

---

## ❓ FAQ for New Users

### Q: Do I need to know Git to use this tool?

**A**: No! The tool handles all Git operations automatically. However, basic understanding helps with troubleshooting.

### Q: Can I sync multiple folders?

**A**: Yes! Run `setup-task-scheduler-en.ps1` multiple times with different folders and branches. Each folder will sync independently.

### Q: Will my files be public?

**A**: Depends on your repository setting:
- Private repository = Only you can see
- Public repository = Anyone can see

**Recommendation**: Use private repository for personal files.

### Q: What if I have sensitive files?

**A**: The tool auto-ignores common sensitive files (`.env`, `*.key`, etc.). For extra security:
- Use Safe Mode
- Manually review `.gitignore` before first sync
- Use private repository

### Q: How much does this cost?

**A**: Free! GitHub offers:
- Unlimited public repositories (free)
- Unlimited private repositories (free)
- No storage limits for code (reasonable use)

### Q: Can I use this without proxy if I'm in China?

**A**: No. GitHub is blocked in China. You need a proxy tool (VPN, Clash, etc.) to access it.

### Q: What if my proxy stops working?

**A**: The sync will fail temporarily. Once you fix your proxy, the next sync cycle will continue automatically. No data loss.

### Q: Can I pause syncing temporarily?

**A**: Yes! Two options:
1. Disable task: `Disable-ScheduledTask -TaskName "Git-Auto-Sync-BRANCH"`
2. Use interactive manager: `.\MANAGE-TASKS.bat`

### Q: How do I stop syncing permanently?

**A**: Use `.\manage-tasks.ps1` to delete the task. It will:
- Remove the scheduled task
- Kill running processes
- Clean up `.git` folder
- Delete `.gitignore` file

### Q: Will this slow down my computer?

**A**: No. The script only runs for a few seconds every N minutes. CPU and memory usage is negligible.

---

## 🎉 You're Ready!

After completing all steps, you should have:

- ✅ Git installed and configured
- ✅ GitHub account with Personal Access Token
- ✅ Your own repository created
- ✅ Repository URL configured in script
- ✅ Proxy configured (if needed)
- ✅ At least one sync task created
- ✅ First successful push to GitHub

**Next steps**:
- Monitor your GitHub repository to see files appearing
- Use `MANAGE-TASKS.bat` to view/manage tasks
- Read `README.md` for advanced features
- Check `TECHNICAL.md` if you want to understand internals

**Need help?**
- Re-run `.\check-environment.ps1` to diagnose issues
- Check "Common Issues and Solutions" section above
- Review error messages carefully - they usually explain the problem

---

**Happy Syncing! 🚀**

# Git Auto Sync - Future Development Roadmap

> 📋 **Purpose**: This document outlines future feature directions for Claude Code or developers to implement.
>
> **Current Version**: v3.3-FINAL (Single repository, CLI-based management)
>
> **Last Updated**: 2025-11-23

---

## 🎯 Planned Features Overview

### Priority 1: Multi-Repository Multi-User Development (Complex)
- Support multiple remote repositories per sync task
- Enable team collaboration with conflict resolution
- Implement user permissions and access control

### Priority 2: Visual Interface Enhancement
- **Option A**: Desktop Application (Electron / Tauri / WPF)
- **Option B**: Web Dashboard (Local server with browser UI)
- **Option C**: Enhanced CLI with TUI (Terminal UI)

---

## 📦 Feature 1: Multi-Repository Multi-User Development

### 1.1 Problem Statement

**Current Limitations:**
- Each sync task pushes to ONE repository only (hardcoded in `git-auto-push-en.ps1`)
- No conflict resolution when multiple users edit the same files
- No awareness of other developers' changes
- Cannot sync to multiple backup locations simultaneously

**Use Cases Requiring Multi-Repo:**

1. **Backup Redundancy**: Sync to GitHub + GitLab + Gitee simultaneously
2. **Team Collaboration**: Multiple developers working on shared project folder
3. **Branch Workflows**: Auto-sync to dev branch, manually merge to main
4. **Public/Private Split**: Code to private repo, docs to public repo

---

### 1.2 Design Considerations

#### Architecture Options

**Option A: Multi-Remote Single Branch**
```
Repository/
└── .git/
    ├── sync.lock
    └── config
        [remote "origin"]
            url = https://github.com/user/repo1.git
        [remote "backup"]
            url = https://github.com/user/repo2.git
        [remote "team"]
            url = https://github.com/team/shared.git
```

**Push Strategy**: Sequential push to all remotes
```powershell
git push origin branch-name
git push backup branch-name
git push team branch-name
```

**Pros:**
- Simple implementation
- Existing lock mechanism works
- No conflict resolution needed (push-only)

**Cons:**
- If one remote fails, others still succeed (partial sync)
- No pull/merge support
- Not suitable for collaboration

---

**Option B: Pull-Merge-Push Workflow (Collaboration)**
```
1. Lock acquisition
2. Pull from remote (fetch + merge)
3. Resolve conflicts (if any)
4. Add local changes
5. Commit
6. Push to remote
7. Release lock
```

**Conflict Resolution Strategies:**

1. **Ours Strategy** (Local wins)
   ```powershell
   git merge -X ours origin/branch
   ```
   - Pro: Simple, no user interaction
   - Con: May lose remote changes

2. **Theirs Strategy** (Remote wins)
   ```powershell
   git merge -X theirs origin/branch
   ```
   - Pro: Respects remote changes
   - Con: May lose local changes

3. **Auto-merge + Manual Conflict Files**
   ```powershell
   git merge origin/branch
   if (Test-Path .git/MERGE_HEAD) {
       # Auto-merge failed, conflicts exist
       git add .
       git commit -m "Auto-merge with conflicts"
   }
   ```
   - Pro: Preserves both versions
   - Con: Creates conflict markers in files

4. **Timestamp-Based Resolution**
   ```powershell
   # Keep the newer version based on file modification time
   ```
   - Pro: Deterministic
   - Con: Complex to implement

**Recommended Strategy**: Theirs + Local backup
- Pull and merge with `-X theirs`
- Before merge, create backup: `local-changes-<timestamp>.zip`
- Users can manually recover if needed

---

#### Multi-User Coordination

**Challenge**: Multiple developers running auto-sync simultaneously

**Lock Mechanism Enhancement:**

Current lock (`.sync.lock`):
```
12345  # PID of local process
```

Enhanced lock for multi-user:
```json
{
  "pid": 12345,
  "hostname": "DESKTOP-ABC123",
  "username": "developer1",
  "timestamp": "2025-11-23T22:00:00Z",
  "last_commit": "a1b2c3d"
}
```

**Distributed Lock Options:**

1. **Git Remote Lock** (GitHub/GitLab API)
   - Create lock file in remote repository
   - Use API to create/delete lock
   - Pro: Visible to all users
   - Con: Requires API tokens, rate limits

2. **Shared Network Lock** (SMB/NFS)
   - Lock file on shared network drive
   - Pro: Fast, local network
   - Con: Requires shared storage

3. **Time-Slicing** (No lock, staggered sync)
   - Each user assigned time slots (e.g., User1: 00-14min, User2: 15-29min)
   - Pro: No lock contention
   - Con: Complex scheduling, fixed intervals

**Recommended Approach**: Pull-before-push + Retry
```powershell
function Sync-WithRetry {
    $maxRetries = 3
    for ($i = 0; $i -lt $maxRetries; $i++) {
        try {
            git pull --rebase  # Get latest changes first
            git add .
            git commit -m "Auto-save"
            git push
            return $true
        } catch {
            if ($_ -match "non-fast-forward") {
                # Someone pushed while we were working
                Start-Sleep -Seconds (Get-Random -Min 5 -Max 15)
                continue
            } else {
                throw
            }
        }
    }
    return $false
}
```

---

### 1.3 Implementation Plan

#### Phase 1: Multi-Remote Support (Easier)

**Goal**: Push to multiple backup repositories

**Changes Required:**

1. **Modify `git-auto-push-en.ps1`**:
   ```powershell
   # OLD
   [string]$RemoteUrl = "https://github.com/user/repo.git"

   # NEW
   [string[]]$RemoteUrls = @(
       "https://github.com/user/repo.git",
       "https://gitlab.com/user/repo.git",
       "https://gitee.com/user/repo.git"
   )
   ```

2. **Push Loop**:
   ```powershell
   foreach ($remote in $RemoteUrls) {
       try {
           git push $remote $Branch
           Write-Log "Pushed to $remote successfully"
       } catch {
           Write-Log "Failed to push to $remote: $_" -Level Error
           # Continue to next remote
       }
   }
   ```

3. **Update `setup-task-scheduler-en.ps1`**:
   ```powershell
   param(
       [string[]]$RemoteUrls,  # Accept array
       # ... other params
   )
   ```

**Pros:**
- Simple implementation (20-30 lines change)
- No conflict resolution needed
- Works with existing lock mechanism

**Cons:**
- Partial failure possible (some remotes succeed, others fail)
- No pull support

**Testing Checklist:**
- [ ] Create task with 3 remote URLs
- [ ] Verify all remotes receive commits
- [ ] Test with one remote failing (network error)
- [ ] Verify task continues with other remotes
- [ ] Check logs for detailed error messages

---

#### Phase 2: Collaboration with Conflict Resolution (Complex)

**Goal**: Multiple users can auto-sync to shared repository

**Changes Required:**

1. **Add Pull Step to `git-auto-push-en.ps1`**:
   ```powershell
   # Before commit, pull latest changes
   function Sync-WithCollaboration {
       param([string]$Strategy = "theirs")  # ours|theirs|manual

       # Fetch latest
       git fetch origin $Branch

       # Check if behind
       $behind = git rev-list HEAD..origin/$Branch --count
       if ($behind -gt 0) {
           Write-Log "Behind by $behind commits, merging..."

           # Create backup before merge
           $backupPath = "local-changes-$(Get-Date -Format 'yyyyMMdd-HHmmss').zip"
           Compress-Archive -Path * -DestinationPath $backupPath

           # Merge with strategy
           if ($Strategy -eq "ours") {
               git merge -X ours origin/$Branch
           } elseif ($Strategy -eq "theirs") {
               git merge -X theirs origin/$Branch
           } else {
               git merge origin/$Branch
           }

           # Check for conflicts
           if (Test-Path .git/MERGE_HEAD) {
               Write-Log "Conflicts detected, resolving..."
               git add .
               git commit -m "Auto-merge with conflicts resolved"
           }
       }

       # Now add local changes and push
       git add .
       git commit -m "Auto-save - $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"

       # Push with retry
       $pushed = $false
       for ($i = 0; $i -lt 3; $i++) {
           try {
               git push origin $Branch
               $pushed = $true
               break
           } catch {
               if ($_ -match "non-fast-forward") {
                   # Retry
                   Start-Sleep -Seconds (Get-Random -Min 5 -Max 15)
               } else {
                   throw
               }
           }
       }

       return $pushed
   }
   ```

2. **Add Configuration Parameter**:
   ```powershell
   param(
       [string]$CollaborationMode = "none",  # none|multi-remote|collaborative
       [string]$ConflictStrategy = "theirs", # ours|theirs|manual
       # ... other params
   )
   ```

3. **Enhanced Lock with User Info**:
   ```powershell
   $lockInfo = @{
       pid = $PID
       hostname = $env:COMPUTERNAME
       username = $env:USERNAME
       timestamp = (Get-Date).ToString("o")
       last_commit = (git rev-parse HEAD)
   }
   $lockInfo | ConvertTo-Json | Set-Content $lockPath
   ```

**Potential Issues:**

1. **Merge Conflicts in Binary Files**
   - Solution: Use `.gitattributes` to mark binary files
   - Strategy: Always keep local version for binaries

2. **Simultaneous Push by Multiple Users**
   - Solution: Retry with exponential backoff
   - Solution: Time-sliced sync (stagger by username hash)

3. **Lost Changes Due to "Theirs" Strategy**
   - Solution: Always create backup before merge
   - Solution: Log all merge operations with file lists

4. **Performance Impact of Pull Before Each Push**
   - Solution: Only pull if remote has new commits (check with `git fetch`)
   - Solution: Increase sync interval for collaborative mode

**Testing Checklist:**
- [ ] Two users editing different files simultaneously
- [ ] Two users editing same file simultaneously
- [ ] Test with "ours" strategy
- [ ] Test with "theirs" strategy
- [ ] Verify backups are created before merge
- [ ] Test push retry mechanism
- [ ] Test with slow network (simulate with `tc` on Linux or NetLimiter on Windows)
- [ ] Verify lock file contains correct user info

---

### 1.4 Configuration Examples

#### Example 1: Multi-Remote Backup

```powershell
# Setup task with multiple backup locations
.\setup-task-scheduler-en.ps1 `
  -RepoPath "C:\Projects\MyApp" `
  -Branch "myapp-backup" `
  -RemoteUrls @(
      "https://github.com/user/backup1.git",
      "https://gitlab.com/user/backup2.git",
      "https://gitee.com/user/backup3.git"
  ) `
  -CollaborationMode "multi-remote"
```

#### Example 2: Team Collaboration

```powershell
# Setup task for team collaboration with conflict resolution
.\setup-task-scheduler-en.ps1 `
  -RepoPath "C:\SharedProjects\TeamApp" `
  -Branch "team-dev" `
  -RemoteUrl "https://github.com/team/shared-repo.git" `
  -CollaborationMode "collaborative" `
  -ConflictStrategy "theirs" `
  -PushIntervalMinutes 15
```

---

### 1.5 Documentation Updates Needed

1. **README.md**: Add "Multi-Repository Setup" section
2. **FIRST-TIME-SETUP-GUIDE.md**: Add "Team Collaboration" chapter
3. **TECHNICAL.md**: Add "Conflict Resolution Algorithms" section
4. **New File**: `COLLABORATION-GUIDE.md` for team usage

---

## 📊 Feature 2: Visual Interface Enhancement

### 2.1 Problem Statement

**Current Limitations:**
- CLI-only interface (not beginner-friendly)
- No real-time sync status visibility
- No file-level change preview
- No visual conflict resolution
- Hard to see sync history at a glance

**User Pain Points:**

1. **Beginners**: Scared of PowerShell terminal
2. **Monitoring**: Can't see sync status without running commands
3. **Troubleshooting**: Hard to identify which files failed to sync
4. **History**: No visual timeline of syncs

---

### 2.2 Architecture Options

#### Option A: Desktop Application

**Technology Stack Options:**

1. **Electron** (JavaScript/TypeScript)
   - Pros: Cross-platform, rich ecosystem, web tech
   - Cons: Large bundle size (~150MB), high memory usage
   - Example: VS Code, Discord, Slack

2. **Tauri** (Rust + Web Frontend)
   - Pros: Small bundle (~10MB), low memory, native performance
   - Cons: Rust learning curve, smaller ecosystem
   - Example: Many lightweight tools

3. **WPF** (.NET/C#)
   - Pros: Native Windows, rich controls, MVVM pattern
   - Cons: Windows-only, requires .NET runtime
   - Example: Windows built-in apps

4. **WinUI 3** (.NET/C#)
   - Pros: Modern Windows design, fluent UI
   - Cons: Windows 10+ only, newer framework
   - Example: New Windows 11 apps

**Recommended: Tauri** (Best balance of size, performance, and cross-platform)

---

**Desktop App Features:**

1. **Dashboard View**
   ```
   ┌─────────────────────────────────────────────┐
   │  Git Auto Sync                         [≡]  │
   ├─────────────────────────────────────────────┤
   │                                             │
   │  📊 Active Tasks: 3                         │
   │  ✅ Last Sync: 2 minutes ago                │
   │  📁 Total Files Tracked: 1,247              │
   │                                             │
   │  ┌───────────────────────────────────────┐ │
   │  │ MyApp           [▶ Running]           │ │
   │  │ Branch: myapp   Interval: 30min       │ │
   │  │ Last: 2 min ago Status: ✅ Success    │ │
   │  │ [Pause] [Settings] [View History]     │ │
   │  └───────────────────────────────────────┘ │
   │                                             │
   │  ┌───────────────────────────────────────┐ │
   │  │ TeamProject     [⏸ Paused]            │ │
   │  │ Branch: team-dev Interval: 15min      │ │
   │  │ Last: 1 hour ago Status: ⚠️ Conflicts │ │
   │  │ [Resume] [Resolve] [Settings]         │ │
   │  └───────────────────────────────────────┘ │
   │                                             │
   │  [+ Add New Task]                           │
   │                                             │
   └─────────────────────────────────────────────┘
   ```

2. **Task Settings Dialog**
   ```
   ┌─────────────────────────────────────────────┐
   │  Task Settings: MyApp                  [×]  │
   ├─────────────────────────────────────────────┤
   │                                             │
   │  Repository Path:                           │
   │  [C:\Projects\MyApp          ] [Browse]     │
   │                                             │
   │  Branch Name:                               │
   │  [myapp                      ]              │
   │                                             │
   │  Remote URL:                                │
   │  [https://github.com/user/repo.git]         │
   │                                             │
   │  Sync Interval:                             │
   │  [30] minutes     [Slider: 5-120]           │
   │                                             │
   │  Mode:                                      │
   │  (•) Convenient Mode  ( ) Safe Mode         │
   │                                             │
   │  Collaboration:                             │
   │  [ ] Enable multi-user sync                 │
   │      Conflict Strategy: [Theirs ▼]          │
   │                                             │
   │  [Cancel]                 [Save]            │
   │                                             │
   └─────────────────────────────────────────────┘
   ```

3. **File Change Preview**
   ```
   ┌─────────────────────────────────────────────┐
   │  Pending Changes: MyApp               [×]   │
   ├─────────────────────────────────────────────┤
   │                                             │
   │  📝 Modified Files (3):                     │
   │    ✏️  src/index.js        [Diff]           │
   │    ✏️  src/utils.js        [Diff]           │
   │    ✏️  README.md           [Diff]           │
   │                                             │
   │  ➕ New Files (2):                          │
   │    📄 src/newFeature.js    [View]           │
   │    📄 tests/test.js        [View]           │
   │                                             │
   │  ❌ Deleted Files (1):                      │
   │    🗑️  old/deprecated.js                   │
   │                                             │
   │  Total: 6 changes                           │
   │                                             │
   │  [ Ignore Selected ] [Sync Now]             │
   │                                             │
   └─────────────────────────────────────────────┘
   ```

4. **Sync History Timeline**
   ```
   ┌─────────────────────────────────────────────┐
   │  Sync History: MyApp                  [×]   │
   ├─────────────────────────────────────────────┤
   │                                             │
   │  🔍 [Search commits...]                     │
   │                                             │
   │  📅 Today                                   │
   │  ├─ 22:30 ✅ Auto-save (5 files)           │
   │  ├─ 22:00 ✅ Auto-save (2 files)           │
   │  └─ 21:30 ✅ Auto-save (1 file)            │
   │                                             │
   │  📅 Yesterday                               │
   │  ├─ 18:45 ✅ Auto-save (12 files)          │
   │  ├─ 18:15 ⚠️ Partial sync (network error)  │
   │  └─ 17:45 ✅ Auto-save (3 files)           │
   │                                             │
   │  [Load More...]                             │
   │                                             │
   └─────────────────────────────────────────────┘
   ```

5. **System Tray Icon**
   ```
   [🔄] Git Auto Sync
        ├─ Dashboard
        ├─ Tasks
        │   ├─ MyApp (Running ✅)
        │   ├─ TeamProject (Paused ⏸)
        │   └─ Backup (Running ✅)
        ├─ Sync All Now
        ├─ Pause All
        └─ Exit
   ```

---

#### Option B: Web Dashboard

**Technology Stack Options:**

1. **Backend:**
   - **PowerShell** (ASP.NET Core-like local server)
   - **Node.js + Express** (JavaScript)
   - **Python + Flask** (Python)
   - **Go + Gin** (Go)

2. **Frontend:**
   - **React** (Component-based, rich ecosystem)
   - **Vue.js** (Lightweight, easy to learn)
   - **Svelte** (No virtual DOM, fast)
   - **Vanilla JS + Tailwind** (No framework, lightweight)

**Recommended: PowerShell backend + React frontend**

**Architecture:**

```
┌─────────────────────────────────────────────┐
│  User Browser                               │
│  http://localhost:8080                      │
└────────────────┬────────────────────────────┘
                 │ HTTP/WebSocket
┌────────────────▼────────────────────────────┐
│  PowerShell HTTP Server                     │
│  - REST API endpoints                       │
│  - WebSocket for real-time updates          │
└────────────────┬────────────────────────────┘
                 │
┌────────────────▼────────────────────────────┐
│  Existing Scripts                           │
│  - setup-task-scheduler-en.ps1              │
│  - manage-tasks.ps1                         │
│  - git-auto-push-en.ps1                     │
└─────────────────────────────────────────────┘
```

**API Endpoints:**

```
GET  /api/tasks                # List all tasks
GET  /api/tasks/:id            # Get task details
POST /api/tasks                # Create new task
PUT  /api/tasks/:id            # Update task
DELETE /api/tasks/:id          # Delete task

GET  /api/tasks/:id/status     # Get current sync status
POST /api/tasks/:id/start      # Start/resume task
POST /api/tasks/:id/stop       # Pause task
POST /api/tasks/:id/sync-now   # Trigger immediate sync

GET  /api/tasks/:id/history    # Get sync history
GET  /api/tasks/:id/changes    # Get pending changes
GET  /api/tasks/:id/conflicts  # Get conflict list

GET  /api/system/status        # System health check
GET  /api/system/logs          # Get system logs

WebSocket /ws                  # Real-time updates
```

**PowerShell HTTP Server Example:**

```powershell
# simple-http-server.ps1
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:8080/")
$listener.Start()

Write-Host "Web dashboard running at http://localhost:8080"

while ($listener.IsListening) {
    $context = $listener.GetContext()
    $request = $context.Request
    $response = $context.Response

    # Route handling
    if ($request.Url.AbsolutePath -eq "/api/tasks") {
        if ($request.HttpMethod -eq "GET") {
            # Get all tasks
            $tasks = Get-ScheduledTask | Where-Object {$_.TaskName -like 'Git-Auto-Sync*'}
            $json = $tasks | ConvertTo-Json

            $buffer = [System.Text.Encoding]::UTF8.GetBytes($json)
            $response.ContentType = "application/json"
            $response.ContentLength64 = $buffer.Length
            $response.OutputStream.Write($buffer, 0, $buffer.Length)
        }
    }

    $response.Close()
}
```

**Web Dashboard UI:**

```html
<!DOCTYPE html>
<html>
<head>
    <title>Git Auto Sync Dashboard</title>
    <style>
        /* Tailwind CSS or custom styles */
    </style>
</head>
<body>
    <div id="app">
        <nav>Git Auto Sync Dashboard</nav>

        <main>
            <!-- Task list -->
            <div id="tasks-container"></div>

            <!-- Add task button -->
            <button onclick="showAddTaskDialog()">+ Add Task</button>
        </main>
    </div>

    <script>
        // WebSocket connection for real-time updates
        const ws = new WebSocket('ws://localhost:8080/ws');

        ws.onmessage = (event) => {
            const update = JSON.parse(event.data);
            updateTaskStatus(update.taskId, update.status);
        };

        // Fetch tasks on load
        fetch('/api/tasks')
            .then(res => res.json())
            .then(tasks => renderTasks(tasks));
    </script>
</body>
</html>
```

**Pros of Web Dashboard:**
- ✅ Cross-platform (any device with browser)
- ✅ No installation required
- ✅ Accessible remotely (with port forwarding)
- ✅ Easy to update (just refresh page)

**Cons:**
- ❌ Requires background server process
- ❌ No system tray integration
- ❌ Need to keep browser tab open
- ❌ More complex setup

---

#### Option C: Terminal UI (TUI)

**Technology Options:**

1. **PowerShell + PSReadLine** (Enhanced console)
2. **Node.js + Blessed** (Terminal UI library)
3. **Python + Rich** (Beautiful terminal output)
4. **Go + BubbleTea** (TUI framework)

**Example with PowerShell PSReadLine:**

```powershell
# Enhanced CLI with interactive selection
function Show-TasksDashboard {
    Clear-Host

    # Header
    Write-Host "╔═══════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host "║      Git Auto Sync Dashboard          ║" -ForegroundColor Cyan
    Write-Host "╚═══════════════════════════════════════╝" -ForegroundColor Cyan
    Write-Host ""

    # Get tasks
    $tasks = Get-ScheduledTask | Where-Object {$_.TaskName -like 'Git-Auto-Sync*'}

    # Display tasks with colors
    $i = 1
    foreach ($task in $tasks) {
        $status = if ($task.State -eq 'Ready') { "✓ Running" } else { "⏸ Paused" }
        $color = if ($task.State -eq 'Ready') { "Green" } else { "Yellow" }

        Write-Host "[$i] " -NoNewline
        Write-Host $task.TaskName -ForegroundColor White -NoNewline
        Write-Host " - " -NoNewline
        Write-Host $status -ForegroundColor $color

        $i++
    }

    Write-Host ""
    Write-Host "[A] Add Task  [R] Refresh  [Q] Quit" -ForegroundColor Gray
    Write-Host ""
    Write-Host "Select task number or action: " -NoNewline

    $choice = Read-Host

    # Handle choice
    switch ($choice) {
        { $_ -match '^\d+$' } {
            $selectedTask = $tasks[$_ - 1]
            Show-TaskDetails $selectedTask
        }
        'A' { Add-NewTask }
        'R' { Show-TasksDashboard }
        'Q' { exit }
    }
}
```

**Pros:**
- ✅ Lightweight, no dependencies
- ✅ Works in existing terminal
- ✅ Fast to implement
- ✅ Keyboard-driven (power users)

**Cons:**
- ❌ Less visual than GUI
- ❌ Limited graphics (text only)
- ❌ Harder for beginners

---

### 2.3 Recommended Implementation Path

**Phase 1: Enhanced CLI with TUI** (Quickest)
- Improve existing `MANAGE-TASKS.bat` with colors and interactive menus
- Add real-time status display
- Estimated effort: 2-3 hours

**Phase 2: Web Dashboard** (Medium complexity)
- Create local HTTP server in PowerShell
- Build simple React frontend
- Add WebSocket for real-time updates
- Estimated effort: 1-2 weeks

**Phase 3: Desktop App** (Most polished)
- Use Tauri framework
- Reuse web dashboard frontend
- Add system tray, notifications
- Estimated effort: 2-4 weeks

---

### 2.4 Technical Implementation Guide

#### Tauri Desktop App Setup

**Prerequisites:**
```powershell
# Install Rust
winget install Rustlang.Rust.MSVC

# Install Node.js
winget install OpenJS.NodeJS

# Install Tauri CLI
cargo install tauri-cli
```

**Project Structure:**
```
git-auto-sync-app/
├── src-tauri/              # Rust backend
│   ├── src/
│   │   ├── main.rs         # Entry point
│   │   ├── tasks.rs        # Task management logic
│   │   └── git_ops.rs      # Git operations
│   ├── Cargo.toml
│   └── tauri.conf.json
├── src/                    # Frontend (React/Vue/Svelte)
│   ├── App.tsx
│   ├── components/
│   │   ├── Dashboard.tsx
│   │   ├── TaskCard.tsx
│   │   └── SettingsDialog.tsx
│   └── main.tsx
├── package.json
└── index.html
```

**Rust Backend Example:**

```rust
// src-tauri/src/tasks.rs
use std::process::Command;
use serde::{Deserialize, Serialize};

#[derive(Serialize, Deserialize)]
pub struct Task {
    pub name: String,
    pub state: String,
    pub repo_path: String,
    pub branch: String,
    pub interval: u32,
}

#[tauri::command]
pub fn get_tasks() -> Result<Vec<Task>, String> {
    // Execute PowerShell to get tasks
    let output = Command::new("powershell")
        .args(&["-Command", "Get-ScheduledTask | Where-Object {$_.TaskName -like 'Git-Auto-Sync*'} | ConvertTo-Json"])
        .output()
        .map_err(|e| e.to_string())?;

    let json = String::from_utf8_lossy(&output.stdout);
    let tasks: Vec<Task> = serde_json::from_str(&json)
        .map_err(|e| e.to_string())?;

    Ok(tasks)
}

#[tauri::command]
pub fn start_task(task_name: String) -> Result<(), String> {
    Command::new("powershell")
        .args(&["-Command", &format!("Start-ScheduledTask -TaskName '{}'", task_name)])
        .output()
        .map_err(|e| e.to_string())?;

    Ok(())
}

#[tauri::command]
pub fn stop_task(task_name: String) -> Result<(), String> {
    Command::new("powershell")
        .args(&["-Command", &format!("Disable-ScheduledTask -TaskName '{}'", task_name)])
        .output()
        .map_err(|e| e.to_string())?;

    Ok(())
}
```

**Frontend Example (React + TypeScript):**

```typescript
// src/App.tsx
import { invoke } from '@tauri-apps/api/tauri';
import { useState, useEffect } from 'react';

interface Task {
  name: string;
  state: string;
  repo_path: string;
  branch: string;
  interval: number;
}

function App() {
  const [tasks, setTasks] = useState<Task[]>([]);

  useEffect(() => {
    loadTasks();
  }, []);

  const loadTasks = async () => {
    try {
      const tasks = await invoke<Task[]>('get_tasks');
      setTasks(tasks);
    } catch (error) {
      console.error('Failed to load tasks:', error);
    }
  };

  const handleStartTask = async (taskName: string) => {
    try {
      await invoke('start_task', { taskName });
      await loadTasks(); // Refresh
    } catch (error) {
      console.error('Failed to start task:', error);
    }
  };

  return (
    <div className="container">
      <h1>Git Auto Sync Dashboard</h1>

      <div className="tasks-grid">
        {tasks.map((task) => (
          <div key={task.name} className="task-card">
            <h3>{task.name}</h3>
            <p>Status: {task.state}</p>
            <p>Branch: {task.branch}</p>
            <p>Interval: {task.interval} min</p>

            {task.state === 'Ready' ? (
              <button onClick={() => handleStopTask(task.name)}>Pause</button>
            ) : (
              <button onClick={() => handleStartTask(task.name)}>Start</button>
            )}
          </div>
        ))}
      </div>

      <button onClick={loadTasks}>Refresh</button>
    </div>
  );
}

export default App;
```

**Build and Run:**

```powershell
# Development mode
npm run tauri dev

# Production build
npm run tauri build

# Output: src-tauri/target/release/git-auto-sync.exe (10-15MB)
```

---

### 2.5 Web Dashboard Implementation

**PowerShell HTTP Server (Full Implementation):**

```powershell
# web-dashboard-server.ps1
param(
    [int]$Port = 8080
)

Add-Type -AssemblyName System.Web

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:$Port/")
$listener.Start()

Write-Host "🌐 Web Dashboard running at http://localhost:$Port" -ForegroundColor Green
Write-Host "Press Ctrl+C to stop" -ForegroundColor Yellow

function Get-TasksJson {
    $tasks = Get-ScheduledTask | Where-Object {$_.TaskName -like 'Git-Auto-Sync*'}
    $taskList = @()

    foreach ($task in $tasks) {
        $info = Get-ScheduledTaskInfo -TaskName $task.TaskName
        $trigger = $task.Triggers[0]

        # Parse interval
        $interval = 0
        if ($trigger.Repetition.Interval -match 'PT(\d+)M') {
            $interval = [int]$matches[1]
        }

        # Parse repo path from task arguments
        $action = $task.Actions[0]
        $repoPath = ""
        if ($action.Arguments -match '-RepoPath\s+"([^"]+)"') {
            $repoPath = $matches[1]
        }

        $taskObj = @{
            name = $task.TaskName
            state = $task.State.ToString()
            repoPath = $repoPath
            interval = $interval
            lastRun = $info.LastRunTime.ToString("yyyy-MM-dd HH:mm:ss")
            lastResult = $info.LastTaskResult
        }

        $taskList += $taskObj
    }

    return ($taskList | ConvertTo-Json)
}

function Send-Response {
    param(
        [System.Net.HttpListenerContext]$Context,
        [string]$Content,
        [string]$ContentType = "application/json",
        [int]$StatusCode = 200
    )

    $response = $Context.Response
    $response.StatusCode = $StatusCode
    $response.ContentType = "$ContentType; charset=utf-8"

    $buffer = [System.Text.Encoding]::UTF8.GetBytes($Content)
    $response.ContentLength64 = $buffer.Length
    $response.OutputStream.Write($buffer, 0, $buffer.Length)
    $response.Close()
}

# Main request loop
while ($listener.IsListening) {
    try {
        $context = $listener.GetContext()
        $request = $context.Request
        $path = $request.Url.AbsolutePath
        $method = $request.HttpMethod

        Write-Host "$method $path" -ForegroundColor Cyan

        # Routing
        switch -Regex ($path) {
            '^/api/tasks$' {
                if ($method -eq 'GET') {
                    $json = Get-TasksJson
                    Send-Response -Context $context -Content $json
                }
            }

            '^/api/tasks/([^/]+)/start$' {
                if ($method -eq 'POST') {
                    $taskName = [System.Web.HttpUtility]::UrlDecode($matches[1])
                    try {
                        Start-ScheduledTask -TaskName $taskName -ErrorAction Stop
                        Send-Response -Context $context -Content '{"success":true}'
                    } catch {
                        Send-Response -Context $context -Content "{`"error`":`"$_`"}" -StatusCode 500
                    }
                }
            }

            '^/api/tasks/([^/]+)/stop$' {
                if ($method -eq 'POST') {
                    $taskName = [System.Web.HttpUtility]::UrlDecode($matches[1])
                    try {
                        Disable-ScheduledTask -TaskName $taskName -ErrorAction Stop
                        Send-Response -Context $context -Content '{"success":true}'
                    } catch {
                        Send-Response -Context $context -Content "{`"error`":`"$_`"}" -StatusCode 500
                    }
                }
            }

            '^/$' {
                # Serve HTML dashboard
                $html = Get-Content "dashboard.html" -Raw
                Send-Response -Context $context -Content $html -ContentType "text/html"
            }

            default {
                Send-Response -Context $context -Content '{"error":"Not Found"}' -StatusCode 404
            }
        }
    } catch {
        Write-Host "Error: $_" -ForegroundColor Red
    }
}

$listener.Stop()
```

**Frontend HTML (dashboard.html):**

```html
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Git Auto Sync Dashboard</title>
    <style>
        * { margin: 0; padding: 0; box-sizing: border-box; }
        body { font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; background: #f5f5f5; }

        .header {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            padding: 20px;
            box-shadow: 0 2px 4px rgba(0,0,0,0.1);
        }

        .container { max-width: 1200px; margin: 0 auto; padding: 20px; }

        .tasks-grid {
            display: grid;
            grid-template-columns: repeat(auto-fill, minmax(350px, 1fr));
            gap: 20px;
            margin-top: 20px;
        }

        .task-card {
            background: white;
            border-radius: 8px;
            padding: 20px;
            box-shadow: 0 2px 8px rgba(0,0,0,0.1);
            transition: transform 0.2s;
        }

        .task-card:hover { transform: translateY(-2px); box-shadow: 0 4px 12px rgba(0,0,0,0.15); }

        .task-header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 15px; }
        .task-name { font-size: 18px; font-weight: bold; color: #333; }

        .status-badge {
            padding: 5px 12px;
            border-radius: 20px;
            font-size: 12px;
            font-weight: bold;
        }

        .status-running { background: #d4edda; color: #155724; }
        .status-paused { background: #fff3cd; color: #856404; }

        .task-info { margin: 10px 0; color: #666; font-size: 14px; }
        .task-info strong { color: #333; }

        .task-actions { display: flex; gap: 10px; margin-top: 15px; }

        button {
            padding: 8px 16px;
            border: none;
            border-radius: 5px;
            cursor: pointer;
            font-size: 14px;
            transition: background 0.2s;
        }

        .btn-primary { background: #667eea; color: white; }
        .btn-primary:hover { background: #5568d3; }

        .btn-danger { background: #dc3545; color: white; }
        .btn-danger:hover { background: #c82333; }

        .btn-success { background: #28a745; color: white; }
        .btn-success:hover { background: #218838; }
    </style>
</head>
<body>
    <div class="header">
        <div class="container">
            <h1>🔄 Git Auto Sync Dashboard</h1>
            <p>Monitor and manage your sync tasks</p>
        </div>
    </div>

    <div class="container">
        <button class="btn-success" onclick="refreshTasks()">🔄 Refresh</button>

        <div id="tasks-container" class="tasks-grid"></div>
    </div>

    <script>
        async function loadTasks() {
            try {
                const response = await fetch('/api/tasks');
                const tasks = await response.json();
                renderTasks(tasks);
            } catch (error) {
                console.error('Failed to load tasks:', error);
            }
        }

        function renderTasks(tasks) {
            const container = document.getElementById('tasks-container');
            container.innerHTML = '';

            tasks.forEach(task => {
                const isRunning = task.state === 'Ready';
                const statusClass = isRunning ? 'status-running' : 'status-paused';
                const statusText = isRunning ? '✓ Running' : '⏸ Paused';

                const card = document.createElement('div');
                card.className = 'task-card';
                card.innerHTML = `
                    <div class="task-header">
                        <span class="task-name">${task.name}</span>
                        <span class="status-badge ${statusClass}">${statusText}</span>
                    </div>

                    <div class="task-info">
                        <strong>Repository:</strong> ${task.repoPath}
                    </div>
                    <div class="task-info">
                        <strong>Interval:</strong> ${task.interval} minutes
                    </div>
                    <div class="task-info">
                        <strong>Last Run:</strong> ${task.lastRun}
                    </div>

                    <div class="task-actions">
                        ${isRunning
                            ? `<button class="btn-danger" onclick="stopTask('${task.name}')">⏸ Pause</button>`
                            : `<button class="btn-primary" onclick="startTask('${task.name}')">▶ Start</button>`
                        }
                        <button class="btn-primary" onclick="viewHistory('${task.name}')">📊 History</button>
                    </div>
                `;

                container.appendChild(card);
            });
        }

        async function startTask(taskName) {
            try {
                await fetch(`/api/tasks/${encodeURIComponent(taskName)}/start`, { method: 'POST' });
                await loadTasks();
            } catch (error) {
                alert('Failed to start task: ' + error);
            }
        }

        async function stopTask(taskName) {
            try {
                await fetch(`/api/tasks/${encodeURIComponent(taskName)}/stop`, { method: 'POST' });
                await loadTasks();
            } catch (error) {
                alert('Failed to stop task: ' + error);
            }
        }

        function viewHistory(taskName) {
            alert('History view coming soon!');
        }

        function refreshTasks() {
            loadTasks();
        }

        // Initial load
        loadTasks();

        // Auto-refresh every 30 seconds
        setInterval(loadTasks, 30000);
    </script>
</body>
</html>
```

**Usage:**

```powershell
# Start web dashboard server
.\web-dashboard-server.ps1 -Port 8080

# Open browser
Start-Process "http://localhost:8080"
```

---

## 📝 Summary

### Multi-Repository Feature
- **Complexity**: High
- **Implementation Time**: 2-4 weeks
- **Key Challenges**: Conflict resolution, distributed locking, testing
- **Recommended Approach**: Start with multi-remote (easier), then add collaboration

### Visual Interface Feature
- **Complexity**: Medium to High
- **Implementation Time**: 1-4 weeks (depends on option)
- **Recommended Path**: TUI → Web Dashboard → Desktop App
- **Best Technology**: Tauri for desktop, PowerShell + React for web

### Next Steps for Future Claude

1. **For Multi-Repository**:
   - Read this document completely
   - Start with Phase 1 (multi-remote support)
   - Test extensively with network failures
   - Implement Phase 2 (collaboration) only if needed

2. **For Visual Interface**:
   - Choose between Web Dashboard (faster) or Tauri App (better UX)
   - Reuse existing PowerShell scripts as backend
   - Focus on real-time status updates
   - Add system tray integration last

### Files to Create/Modify

**Multi-Repository:**
- ✏️ `git-auto-push-en.ps1` (add multi-remote and pull-merge logic)
- ✏️ `setup-task-scheduler-en.ps1` (accept array of URLs)
- ✏️ `manage-tasks.ps1` (display multiple remotes)
- 📄 `COLLABORATION-GUIDE.md` (new user guide)

**Visual Interface:**
- 📄 `web-dashboard-server.ps1` (HTTP server)
- 📄 `dashboard.html` (frontend)
- 📁 `tauri-app/` (desktop app project)
- ✏️ `README.md` (add UI documentation)

---

**Good luck, future Claude! 🚀**

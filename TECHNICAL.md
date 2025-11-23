# Git 自动同步系统 - 技术文档（AI/开发者专用）

> 给 AI 助手和开发者看的技术文档

---

## 📐 核心架构

### 脚本关系（重要！）

```
用户入口：MANAGE-TASKS.bat
  └─> manage-tasks.ps1（任务管理界面）
      ├─> 查看任务列表
      ├─> 启用/禁用任务（Enable/Disable）- 使用锁文件精准定位进程
      └─> 删除任务（4步完整清理）

创建任务：setup-task-scheduler-en.ps1（脚本 1）
  ├─> 唯一作用：创建 Windows 定时任务
  ├─> 完整错误处理（任何步骤失败自动清理）
  └─> 任务内容：通过 VBS 启动器静默运行脚本 2

VBS 启动器：silent-launcher.vbs
  └─> 100% 静默启动脚本 2（无窗口闪烁）

实际工作：git-auto-push-en.ps1（脚本 2）★ 核心 ★
  ├─> 初始化 Git 仓库
  ├─> 创建 orphan 分支
  ├─> 配置远程仓库
  ├─> 创建 .gitignore
  ├─> **创建进程锁 .git\sync.lock**（防止多实例）
  ├─> 监控文件变化
  ├─> 自动提交推送
  └─> **清理进程锁**（正常/异常退出时）
```

**关键理解**：
- 脚本 1 = 定时器创建工具（只负责创建任务，带错误处理）
- VBS 启动器 = 静默执行包装器（避免窗口闪烁）
- 脚本 2 = 实际执行同步的核心（被定时任务调用，或手动运行）
- **锁文件机制** = 确保单实例运行 + 精准进程管理
- **脚本 1 → VBS 启动器 → 脚本 2 → 创建锁文件**

---

## 🔐 进程隔离与锁机制（重要！）

### 核心问题：多任务进程管理

**场景：**
```
任务A：Git-Auto-Sync-Project1 → C:\Project1
任务B：Git-Auto-Sync-Project2 → C:\Project2
任务C：Git-Auto-Sync-Project3 → C:\Project3

用户操作：Disable 任务B
问题：如何确保只杀掉任务B的进程，不影响A和C？
```

**旧方案（已废弃 - 有Bug）：**
```powershell
# ❌ 遍历所有 PowerShell 进程，路径匹配
Get-Process powershell | ForEach-Object {
    if ($cmdLine -like "*git-auto-push*" -and $cmdLine -like "*$repoPath*") {
        Stop-Process -Id $_.Id -Force
    }
}

问题：
1. 效率低 - 需要遍历所有 PowerShell 进程
2. 不精准 - 路径匹配可能误杀相似路径
3. 无保护 - 没有锁机制，可能冲突
```

**新方案（当前实现）：**
```powershell
# ✅ 使用锁文件精准定位
$lockFile = Join-Path $repoPath ".git\sync.lock"

if (Test-Path $lockFile) {
    # 1. 读取锁文件中的 PID
    $lockedPID = Get-Content $lockFile

    # 2. 验证进程存在
    $process = Get-Process -Id $lockedPID -ErrorAction SilentlyContinue

    # 3. 验证是 git-auto-push 进程
    $cmdLine = (Get-CimInstance Win32_Process -Filter "ProcessId = $lockedPID").CommandLine
    if ($cmdLine -like "*git-auto-push*") {

        # 4. 三重验证：确认进程的仓库路径匹配
        if ($cmdLine -like "*$repoPath*") {
            Stop-Process -Id $lockedPID -Force
            Write-Host "[OK] Killed sync process for task '$Name' (PID: $lockedPID)"
        } else {
            Write-Host "ERROR: Process PID $lockedPID is NOT for task '$Name'"
            Write-Host "NOT killing process - possible task conflict!"
        }
    }

    # 5. 清理锁文件
    Remove-Item $lockFile -Force
}
```

### 锁文件机制详解

**锁文件位置：**
```
每个仓库目录/
└── .git/
    └── sync.lock  ← 存储当前同步进程的 PID
```

**锁文件内容：**
```
12345
```
（单行文本，存储进程 PID）

**锁机制流程：**

**1. 进程启动时（git-auto-push-en.ps1）：**
```powershell
function Test-SyncLock {
    param([string]$RepoPath)

    $lockFile = Join-Path $RepoPath ".git\sync.lock"

    # 如果锁文件不存在 → 可以运行
    if (-not (Test-Path $lockFile)) {
        return $false
    }

    # 如果存在 → 检查进程是否还活着
    $lockedPID = Get-Content $lockFile
    $process = Get-Process -Id $lockedPID -ErrorAction SilentlyContinue

    if ($process) {
        # 进程还在运行 → 拒绝启动
        Write-Log "Another sync process (PID: $lockedPID) is already running"
        return $true
    } else {
        # 进程已死亡 → 清理僵尸锁
        Write-Log "Removing stale lock file (PID: $lockedPID)"
        Remove-Item $lockFile -Force
        return $false
    }
}

function Set-SyncLock {
    param([string]$RepoPath)

    $lockFile = Join-Path $RepoPath ".git\sync.lock"
    $currentPID = $PID

    $currentPID | Out-File -FilePath $lockFile -Encoding ASCII -Force
    Write-Log "Sync lock created (PID: $currentPID)"
}

# 主流程
if (Test-SyncLock -RepoPath $RepoPath) {
    Write-Host "Another instance is running. Exiting..."
    exit 0
}

Set-SyncLock -RepoPath $RepoPath

# ... 执行同步 ...

# 退出时清理锁
Remove-SyncLock -RepoPath $RepoPath
```

**2. 任务管理时（manage-tasks.ps1）：**
```powershell
function Toggle-TaskState {
    param([string]$Name)

    # 1. 获取任务信息
    $info = Get-TaskInfo -Name $Name
    $repoPath = $info.RepoPath  # 从任务参数解析

    # 2. Disable 时杀进程
    if ($info.State -ne 'Disabled') {
        Disable-ScheduledTask -TaskName $Name

        # 3. 读取锁文件精准定位进程
        $lockFile = Join-Path $repoPath ".git\sync.lock"

        if (Test-Path $lockFile) {
            $lockedPID = Get-Content $lockFile

            # 三重验证（见上方）
            # ...
        }
    }
}
```

### 三重验证机制

**为什么需要三重验证？**

**验证 1：PID 存在**
```powershell
$process = Get-Process -Id $lockedPID -ErrorAction SilentlyContinue
if (-not $process) {
    # 进程已死亡，跳过
}
```
**目的：** 避免杀掉已复用的 PID

**验证 2：进程类型**
```powershell
$cmdLine = (Get-CimInstance Win32_Process -Filter "ProcessId = $lockedPID").CommandLine
if ($cmdLine -notlike "*git-auto-push*") {
    # 不是同步进程，跳过
}
```
**目的：** 避免杀掉其他 PowerShell 进程

**验证 3：仓库路径**
```powershell
if ($cmdLine -notlike "*$repoPath*") {
    Write-Error "Process PID $lockedPID is NOT for task '$Name'"
    Write-Error "Expected repository: $repoPath"
    Write-Error "Process command: $cmdLine"
    # 拒绝操作！
}
```
**目的：** 确保操作的是当前任务的进程

### 任务隔离保证

**链式绑定：**
```
TaskName（唯一标识）
  ↓ Get-TaskInfo
RepoPath（任务参数）
  ↓ Join-Path
LockFile（.git\sync.lock）
  ↓ Get-Content
PID（进程标识）
  ↓ 三重验证
Process（确认无误）
```

**隔离示例：**
```
任务A: Git-Auto-Sync-Project1
  ├─ RepoPath: C:\Project1
  ├─ LockFile: C:\Project1\.git\sync.lock
  └─ PID: 1234

任务B: Git-Auto-Sync-Project2
  ├─ RepoPath: C:\Project2
  ├─ LockFile: C:\Project2\.git\sync.lock
  └─ PID: 5678

Disable 任务A:
  ✅ Get-TaskInfo("Git-Auto-Sync-Project1") → C:\Project1
  ✅ 读取 C:\Project1\.git\sync.lock → PID 1234
  ✅ 验证 PID 1234 的命令行包含 C:\Project1
  ✅ 杀掉 PID 1234
  ❌ 不会碰 PID 5678（不同锁文件）
```

### 边缘情况处理

**情况 1：锁文件损坏**
```powershell
try {
    $lockedPID = Get-Content $lockFile -ErrorAction Stop
} catch {
    # 锁文件无法读取 → 删除并重建
    Remove-Item $lockFile -Force -ErrorAction SilentlyContinue
}
```

**情况 2：僵尸锁（进程已死）**
```powershell
$process = Get-Process -Id $lockedPID -ErrorAction SilentlyContinue
if (-not $process) {
    Write-Host "Process PID $lockedPID no longer exists (stale lock)"
    Remove-Item $lockFile -Force
}
```

**情况 3：PID 复用**
```powershell
# Windows PID 可能复用，所以要验证进程类型
$cmdLine = (Get-CimInstance Win32_Process -Filter "ProcessId = $lockedPID").CommandLine
if ($cmdLine -notlike "*git-auto-push*") {
    Write-Host "PID $lockedPID is not a sync process (PID reused)"
}
```

**情况 4：多个任务同一仓库（不推荐）**
```
任务A: Git-Auto-Sync-Test1 → C:\Project
任务B: Git-Auto-Sync-Test2 → C:\Project

问题：
- 共享同一个 .git\sync.lock
- 任务A启动 → 创建锁 (PID 1234)
- 任务B启动 → 检测到锁 → 退出

建议：
- 一个仓库只创建一个任务
- 使用不同的仓库目录或 Git worktree
```

---

## 🐛 已修复的 Bug

### Bug #1: Disable 时误杀多个进程（v3.0.1 之前）

- **症状**：Disable 任务A时，任务B、C的进程也被杀掉
- **原因**：使用 `Get-Process powershell` 遍历所有进程，路径匹配不精准
- **修复**：改用锁文件机制 + 三重验证
- **版本**：v3.1.0 (2025-11-23)

### Bug #2: 性能问题（manage-tasks 启动慢）

- **症状**：脚本启动需要 2-3 秒
- **原因**：
  1. `Get-ScheduledTask` 获取所有任务（100-200个）
  2. 使用数组 `+=` 操作（O(n²) 复杂度）
- **优化**：
  1. 直接查询目标任务
  2. 使用 ArrayList（O(n) 复杂度）
  3. 添加加载提示
  4. 自动延迟替代手动确认
- **效果**：
  - 绝对时间：1.4-1.7秒（受限于 Windows API）
  - 感知速度：显著提升
- **版本**：v3.1.0 (2025-11-23)

### Bug #3: 旧版本代码重复（manage-tasks vs manage-tasks-new）

- **症状**：两个功能相同的脚本，代码维护混乱
- **原因**：迭代过程中保留了旧版本
- **修复**：删除 manage-tasks-new.ps1，统一使用 manage-tasks.ps1
- **版本**：v3.1.0 (2025-11-23)

---

## 📋 关键代码片段

### 进程锁函数（git-auto-push-en.ps1）

```powershell
# 检查锁
function Test-SyncLock {
    param([string]$RepoPath)

    $lockFile = Join-Path $RepoPath ".git\sync.lock"

    if (-not (Test-Path $lockFile)) {
        return $false
    }

    try {
        $lockedPID = Get-Content $lockFile -ErrorAction Stop
        $process = Get-Process -Id $lockedPID -ErrorAction SilentlyContinue

        if ($process) {
            $cmdLine = (Get-CimInstance Win32_Process -Filter "ProcessId = $lockedPID").CommandLine
            if ($cmdLine -like "*git-auto-push*") {
                return $true  # 已有实例运行
            }
        }

        # 僵尸锁，清理
        Remove-Item $lockFile -Force
        return $false

    } catch {
        Remove-Item $lockFile -Force
        return $false
    }
}

# 创建锁
function Set-SyncLock {
    param([string]$RepoPath)
    $lockFile = Join-Path $RepoPath ".git\sync.lock"
    $PID | Out-File -FilePath $lockFile -Encoding ASCII -Force
}

# 删除锁
function Remove-SyncLock {
    param([string]$RepoPath)
    $lockFile = Join-Path $RepoPath ".git\sync.lock"
    Remove-Item $lockFile -Force -ErrorAction SilentlyContinue
}
```

### 精准进程管理（manage-tasks.ps1）

```powershell
function Toggle-TaskState {
    param([string]$Name)

    $info = Get-TaskInfo -Name $Name
    $repoPath = $info.RepoPath

    # 验证仓库路径
    if ([string]::IsNullOrWhiteSpace($repoPath) -or $repoPath -eq "Unknown") {
        Write-Host "ERROR: Cannot determine repository path"
        return $false
    }

    # Disable 操作
    if ($info.State -ne 'Disabled') {
        Disable-ScheduledTask -TaskName $Name

        # 使用锁文件精准定位进程
        $lockFile = Join-Path $repoPath ".git\sync.lock"

        if (Test-Path $lockFile) {
            $lockedPID = Get-Content $lockFile
            $process = Get-Process -Id $lockedPID -ErrorAction SilentlyContinue

            if ($process) {
                $cmdLine = (Get-CimInstance Win32_Process -Filter "ProcessId = $lockedPID").CommandLine

                # 三重验证
                if ($cmdLine -like "*git-auto-push*" -and $cmdLine -like "*$repoPath*") {
                    Stop-Process -Id $lockedPID -Force
                    Write-Host "[OK] Killed sync process for task '$Name' (PID: $lockedPID)"
                } else {
                    Write-Host "ERROR: Process PID $lockedPID is NOT for task '$Name'"
                    Write-Host "NOT killing process - possible task conflict!"
                }
            }

            # 清理锁文件
            Remove-Item $lockFile -Force
        }
    }
}
```

---

## ⚠️ AI 助手注意事项

### 1. 修改 manage-tasks.ps1 时

**必须保持的安全机制：**
- ✅ 三重验证（PID 存在 + 进程类型 + 仓库路径）
- ✅ 锁文件机制（精准定位进程）
- ✅ RepoPath 验证（不能为空或 "Unknown"）
- ✅ 详细日志输出（显示任务名和仓库路径）

**禁止的操作：**
- ❌ 回退到遍历所有进程的方式
- ❌ 移除三重验证
- ❌ 跳过 RepoPath 验证
- ❌ 减少日志输出（用户需要确认操作）

### 2. 修改 git-auto-push-en.ps1 时

**必须保持的功能：**
- ✅ 启动时检查锁文件
- ✅ 创建锁文件存储 PID
- ✅ 正常退出时删除锁
- ✅ 异常退出时的 finally 清理

**锁文件位置：**
```powershell
$lockFile = Join-Path $RepoPath ".git\sync.lock"
```
**不要改变这个路径！** manage-tasks.ps1 依赖这个位置。

### 3. 性能优化

**已实施的优化（不要移除）：**
```powershell
# ✅ 直接查询（而非过滤所有任务）
$tasks = @(Get-ScheduledTask -TaskName "Git-Auto-Sync*")

# ✅ ArrayList（而非数组 +=）
$result = [System.Collections.ArrayList]@()
[void]$result.Add($item)

# ✅ 清屏（改善UX）
Clear-Host

# ✅ 自动延迟（而非手动确认）
Start-Sleep -Seconds 2
```

**受限于 Windows API 的瓶颈：**
- `Get-ScheduledTask` 耗时 1.4-1.7 秒（无法优化）
- 这是 Windows 系统级 API 的固有限制
- 优化重点是用户感知速度，而非绝对时间

### 4. 多任务隔离

**隔离保证：**
```
不同仓库 → 不同锁文件 → 自然隔离 ✅

任务A: C:\Project1\.git\sync.lock
任务B: C:\Project2\.git\sync.lock
完全独立，互不干扰
```

**不推荐但技术上可行：**
```
同一仓库 → 共享锁文件 → 互斥运行

任务A: C:\Project\.git\sync.lock
任务B: C:\Project\.git\sync.lock
任务B检测到锁 → 退出（不会冲突）
```

### 5. 错误处理标准

**必须的错误处理：**
```powershell
# 锁文件损坏
try {
    $pid = Get-Content $lockFile -ErrorAction Stop
} catch {
    Remove-Item $lockFile -Force
}

# 进程不存在
$process = Get-Process -Id $pid -ErrorAction SilentlyContinue
if (-not $process) {
    # 清理僵尸锁
}

# 进程信息无法访问
$cmdLine = Get-CimInstance ... -ErrorAction SilentlyContinue
if (-not $cmdLine) {
    # 无法验证，跳过
}
```

---

## 🔄 版本历史

### v3.1.0 (2025-11-23) - 重大更新
- ✅ **引入锁文件机制** - 使用 `.git\sync.lock` 精准管理进程
- ✅ **修复进程误杀Bug** - 三重验证确保任务隔离
- ✅ **性能优化** - 启动时间优化 + 用户体验提升
- ✅ **代码清理** - 删除 manage-tasks-new.ps1
- ✅ **增强日志** - 显示任务名和仓库路径，便于调试
- ✅ **添加文档** - PERFORMANCE-OPTIMIZATION.md + README Q&A

### v3.0.1 (2025-11-22)
- 修复 emoji 编码问题
- 修复任务切换逻辑
- 移除 new 功能
- 创建配置提醒文档
- 精简 README

### v3.0 (2025-11-22)
- 支持任意目录自动同步
- 自动初始化 git 仓库
- 自动创建独立分支
- 🛡️安全模式（SafeMode）
- ⚠️ 已有仓库保护
- 🔄 错误冷却机制

### v2.0 (2025-11-22)
- 支持任意目录自动同步
- 自动初始化 git 仓库
- 自动创建独立分支

---

**版本**：v3.1.0 (2025-11-23) - 重大更新
**维护者**：Claude Code AI Assistant
**许可证**：MIT License

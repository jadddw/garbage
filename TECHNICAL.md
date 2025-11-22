# Git 自动同步系统 - 技术文档（AI/开发者专用）

> 这个文档是给 AI 助手和开发者看的，包含系统架构、实现细节和故障排查信息。

---

## 📐 系统架构

### 核心组件

```
Claude-Git-Auto-Sync-Windows/
│
├── MANAGE-TASKS.bat                    # 用户入口（双击运行）
│   └─> manage-sync-tasks.ps1          # 任务管理主程序
│       ├─> setup-task-scheduler-en.ps1 # 任务创建脚本（需管理员）
│       └─> git-auto-push-en.ps1        # 核心同步逻辑
│
├── README.md                           # 用户文档
├── ⚠️重要配置提醒.md                    # 配置提醒
└── TECHNICAL.md                        # 本文件（技术文档）
```

---

## 🔧 脚本详解

### 1. `manage-sync-tasks.ps1` - 任务管理界面

**职责**：
- 列出所有 Git 自动同步任务
- 启用/禁用任务（Enable/Disable）
- 删除任务
- 提供交互式界面

**关键函数**：

```powershell
Get-SyncTasks
  └─> 查询所有 "Git-Auto-Sync*" 任务
  └─> 返回任务列表

Show-Tasks
  └─> 显示任务详情（仓库路径、分支、间隔、状态）
  └─> 从任务的 Arguments 中提取参数

Toggle-TaskState
  ├─> 如果 State == "Disabled" → Enable
  └─> 如果 State == "Ready/Running" → Stop → Disable
      └─> 关键：必须先 Stop 再 Disable！

Remove-SyncTask
  └─> 二次确认后删除任务
```

**重要修复**：
- 之前用 `Start/Stop-ScheduledTask`（临时启停）
- 现在用 `Enable/Disable-ScheduledTask`（永久启用/禁用）
- 对于 Running 状态的任务，必须先 `Stop` 再 `Disable`

**状态映射**：
```
Disabled → [OFF] （已禁用，不会自动运行）
Ready    → [ON]  （已启用，等待触发）
Running  → [ON]  （已启用，正在运行）
```

---

### 2. `setup-task-scheduler-en.ps1` - 任务创建脚本

**职责**：
- 初始化 Git 仓库（如果不存在）
- 创建 Windows Task Scheduler 任务
- 配置触发器和执行参数

**需要管理员权限**：因为创建系统任务需要提升权限。

**关键参数**：
```powershell
-RepoPath              # 要同步的目录
-Branch                # Git 分支名（默认 main）
-TaskName              # 任务名称（默认 Git-Auto-Sync）
-PushIntervalMinutes   # 同步间隔（默认 30 分钟）
-SafeMode              # 安全模式（默认忽略所有文件）
```

**工作流程**：
```
1. 检查管理员权限
2. 验证路径和脚本存在
3. 删除同名旧任务（如果存在）
4. 创建任务 Action（调用 git-auto-push-en.ps1）
5. 创建触发器（RepetitionInterval）
6. 注册任务到 Task Scheduler
```

**任务配置**：
```powershell
Action: PowerShell.exe
Arguments:
  -NoProfile
  -WindowStyle Hidden
  -ExecutionPolicy Bypass
  -File "git-auto-push-en.ps1"
  -RepoPath "..."
  -Branch "..."
  -PushIntervalMinutes ...
  -AutoInit

Trigger:
  Once -At (现在+1分钟)
  RepetitionInterval (间隔时间)

Settings:
  AllowStartIfOnBatteries
  DontStopIfGoingOnBatteries
  StartWhenAvailable
  RunOnlyIfNetworkAvailable
```

---

### 3. `git-auto-push-en.ps1` - 核心同步逻辑

**职责**：
- 初始化 Git 仓库
- 监控文件变化
- 自动提交并推送到远程

**关键参数**：
```powershell
-RepoPath              # 仓库路径（必需）
-Branch                # 分支名（默认 main）
-PushIntervalMinutes   # 推送间隔（默认 30）
-RemoteUrl             # 远程仓库 URL（默认 jadddw/garbage.git）
-AutoInit              # 自动初始化标志
-OnceOnly              # 只执行一次（用于测试）
-SafeMode              # 安全模式
```

**核心函数**：

```powershell
Initialize-GitRepo
  └─> git init

Set-RemoteOrigin
  ├─> 检查 remote origin
  └─> git remote add/set-url origin

Create-OrphanBranch
  ├─> git checkout --orphan $Branch
  └─> 创建独立分支（无历史记录）

Create-GitIgnore
  ├─> SafeMode: 忽略所有，需手动添加
  └─> Convenient Mode: 追踪大部分，自动忽略敏感文件

Check-ExistingRepo
  └─> 检测已有仓库，询问用户确认

Sync-Changes
  ├─> git add .
  ├─> git commit -m "Auto save: timestamp"
  └─> git push origin $Branch
```

**主循环**：
```powershell
while (true) {
    if (有变化) {
        Sync-Changes
        consecutiveFailures = 0
    } else {
        consecutiveFailures++
    }

    if (consecutiveFailures >= 5) {
        # 错误冷却机制
        等待时间 *= 3
    }

    Start-Sleep $PushInterval
}
```

**错误冷却机制**：
- 连续失败 5 次 → 等待时间延长 3 倍
- 避免频繁重试浪费资源

---

## 🔑 关键配置

### 默认远程仓库
**位置**：`git-auto-push-en.ps1` 第 22 行

```powershell
[string]$RemoteUrl = "https://github.com/jadddw/garbage.git"
```

**⚠️ 重要**：用户必须改成自己的仓库！

---

### .gitignore 策略

#### Convenient Mode（默认）
自动忽略敏感文件：
```gitignore
# 敏感文件
.env
*.key
*.pem
secrets.*
token.*
credentials.*

# 系统文件
.DS_Store
Thumbs.db
desktop.ini

# IDE
.vscode/
.idea/

# 构建产物
node_modules/
__pycache__/
dist/
build/
```

#### Safe Mode
默认忽略所有：
```gitignore
*
!.gitignore
# 用户需手动添加：
# !my-project/
# !my-project/**
```

---

## 🐛 常见问题和解决方案

### 1. 任务切换不工作

**原因**：任务状态是 "Running"，直接 Disable 无效。

**解决**：
```powershell
# 必须先 Stop 再 Disable
Stop-ScheduledTask -TaskName $TaskName
Disable-ScheduledTask -TaskName $TaskName
```

**已修复**：`manage-sync-tasks.ps1` 的 `Toggle-TaskState` 函数。

---

### 2. PowerShell 中文乱码

**原因**：emoji 表情符号在 Windows PowerShell 中显示为乱码。

**解决**：将所有 emoji 替换为 ASCII 字符：
- `✅` → `[OK]`
- `❌` → `[ERROR]`
- `⚠️` → `[!]`
- `🛡️` → `[SAFE]`

**已修复**：所有 `.ps1` 文件。

---

### 3. 任务创建失败

**原因**：需要管理员权限。

**解决**：
```powershell
# 右键 PowerShell，选择"以管理员身份运行"
.\setup-task-scheduler-en.ps1 -RepoPath "..." -Branch "..."
```

---

### 4. 推送失败（认证问题）

**原因**：没有配置 Git 凭证。

**解决**：
```bash
# 方法 1: SSH 密钥
ssh-keygen -t ed25519
# 添加到 GitHub SSH keys

# 方法 2: Git Credential Manager
git config --global credential.helper manager-core
```

---

### 5. 代理问题

**原因**：网络需要代理才能访问 GitHub。

**解决**：
```bash
# 配置代理（Clash Verge: 127.0.0.1:7897）
git config --global http.proxy http://127.0.0.1:7897
git config --global https.proxy http://127.0.0.1:7897

# 取消代理
git config --global --unset http.proxy
git config --global --unset https.proxy
```

---

## 🔍 调试技巧

### 查看任务详情
```powershell
Get-ScheduledTask -TaskName "Git-Auto-Sync-*" | Select-Object *
Get-ScheduledTaskInfo -TaskName "Git-Auto-Sync-MyProject"
```

### 查看任务历史
```powershell
# 打开任务计划程序 GUI
taskschd.msc

# 找到任务 → 右键 → 属性 → 历史记录
```

### 手动测试同步脚本
```powershell
# 单次执行（不创建任务）
.\git-auto-push-en.ps1 `
  -RepoPath "C:\test" `
  -Branch "test" `
  -AutoInit `
  -OnceOnly `
  -PushIntervalMinutes 0
```

### 查看日志
```powershell
# 脚本输出会显示时间戳日志
[2025-11-23 00:00:00] [INFO] Git Auto Sync v3.0 Initializing
[2025-11-23 00:00:01] [SUCCESS] Pushed successfully
```

---

## 📊 Windows Task Scheduler 状态说明

| 状态 | 含义 | 说明 |
|------|------|------|
| `Ready` | 就绪 | 任务已启用，等待触发器 |
| `Running` | 运行中 | 任务正在执行 |
| `Disabled` | 已禁用 | 任务不会被触发 |
| `Queued` | 队列中 | 等待执行 |

**操作映射**：
- `Enable-ScheduledTask` → `Disabled` → `Ready`
- `Disable-ScheduledTask` → `Ready/Running` → `Disabled`
- `Start-ScheduledTask` → 立即执行一次（临时）
- `Stop-ScheduledTask` → 停止当前运行（临时）

---

## 🚀 性能优化建议

### 1. 同步间隔
- 频繁变化的项目：5-10 分钟
- 普通项目：30 分钟（默认）
- 低频项目：60 分钟

### 2. .gitignore 优化
- 忽略大文件和二进制文件
- 忽略构建产物
- 使用 Safe Mode 控制精确追踪

### 3. 分支策略
- 每个目录使用独立的 orphan 分支
- 避免历史记录过大
- 定期清理不需要的分支

---

## 🔐 安全建议

### 1. 敏感信息
- ❌ 不要提交 `.env`、密钥文件
- ✅ 使用 .gitignore 自动忽略
- ✅ 启用 Safe Mode 手动控制

### 2. 权限管理
- 查看/管理任务：普通权限
- 创建任务：管理员权限
- 最小权限原则

### 3. 远程仓库
- 使用私有仓库
- 配置 SSH 密钥（比 HTTPS 更安全）
- 定期轮换凭证

---

## 📝 开发备注

### 编码问题修复记录
**日期**：2025-11-23
**问题**：emoji 在 PowerShell 中显示为乱码
**解决**：
- 替换所有 emoji 为 ASCII 字符
- 涉及文件：manage-sync-tasks.ps1, setup-task-scheduler-en.ps1, git-auto-push-en.ps1

### 任务切换修复记录
**日期**：2025-11-23
**问题**：输入序号无法切换任务状态
**原因**：Running 状态的任务无法直接 Disable
**解决**：先 Stop 再 Disable

### 功能简化记录
**日期**：2025-11-23
**变更**：移除 `new` 功能
**原因**：创建任务需要管理员权限，与查看/管理任务分离更符合最小权限原则
**影响**：用户需要单独运行 `setup-task-scheduler-en.ps1` 创建任务

---

## 🎯 未来改进方向

### 1. 通知系统
- Windows 10 Toast 通知
- 邮件通知（推送成功/失败）

### 2. 冲突处理
- 自动检测推送冲突
- 智能合并策略

### 3. 多仓库支持
- 统一配置文件
- 批量管理

### 4. 图形界面
- WPF 或 WinForms GUI
- 更友好的用户体验

### 5. Linux/macOS 版本
- Bash 脚本 + systemd/launchd
- 跨平台统一体验

---

## 📚 参考资料

### PowerShell
- [Task Scheduler Cmdlets](https://docs.microsoft.com/en-us/powershell/module/scheduledtasks/)
- [PowerShell Best Practices](https://docs.microsoft.com/en-us/powershell/scripting/dev-cross-plat/performance/script-authoring-considerations)

### Git
- [Git Hooks](https://git-scm.com/book/en/v2/Customizing-Git-Git-Hooks)
- [Git Credential Storage](https://git-scm.com/book/en/v2/Git-Tools-Credential-Storage)

### Windows Task Scheduler
- [Task Scheduler Overview](https://docs.microsoft.com/en-us/windows/win32/taskschd/task-scheduler-start-page)

---

**版本**：v3.0.1 (2025-11-23)
**维护者**：Claude Code AI Assistant
**许可证**：MIT License

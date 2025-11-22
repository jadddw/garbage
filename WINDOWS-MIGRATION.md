# Windows 移植修改说明

## 项目概述
本项目原为 Linux 环境下的 Git 自动同步系统，现已完全移植到 Windows 平台。

---

## 🛡️ v3.0 安全性和可靠性升级 (2025-11-22)

### ✨ 核心改进：响应 GPT 安全性评估

**基于 GPT 的风险评估，v3.0 针对以下问题进行了改进：**

### 1. 🛡️ 安全模式（SafeMode）

**问题（GPT风险点4）：**
- v2.0 的 .gitignore 策略是"默认追踪所有，只忽略临时文件"
- 存在误推送敏感文件的风险（.env、密钥、token等）

**v3.0 解决方案：**
```powershell
# 新增 -SafeMode 参数
.\setup-task-scheduler-en.ps1 -RepoPath "C:\Project" -Branch "main" -SafeMode
```

**两种模式：**

| 模式 | 策略 | 适用场景 |
|------|------|----------|
| **便捷模式**（默认） | 追踪大部分文件<br>自动忽略20+种敏感文件 | 普通项目、快速部署 |
| **安全模式**（`-SafeMode`） | 默认忽略所有<br>用户手动添加要追踪的 | 敏感项目、企业环境 |

**便捷模式自动忽略：**
```gitignore
# 敏感文件
*.env, .env.*, *.key, *.pem, *.p12, *.pfx
*_rsa, *_dsa, secrets.*, token.*, credentials.*

# 构建产物
node_modules/, __pycache__/, dist/, build/

# IDE 配置
.vscode/, .idea/
```

**代码实现：**
- 新增函数：`Initialize-GitIgnore` 支持 `$UseSafeMode` 参数
- 文件：`git-auto-push-en.ps1` line 169-304

### 2. ⚠️ 已有仓库保护机制

**问题（GPT风险点2）：**
- v2.0 检测到已有 git 仓库时，直接切换分支
- 可能覆盖用户当前工作，导致数据丢失风险

**v3.0 解决方案：**
检测到已有仓库时，显示详细信息并询问用户：

```
================================
⚠️ EXISTING GIT REPOSITORY DETECTED
================================

Repository Information:
  Path: C:\MyProject
  Current Branch: main
  Remote URL: https://github.com/user/repo.git
  Target Branch: auto-sync-branch

⚠️ IMPORTANT:
  - Auto-sync will switch to branch 'auto-sync-branch'
  - Your working directory will be affected
  - Consider backing up your work before continuing

Do you want to continue? (Y/N)
```

**代码实现：**
- 新增函数：`Confirm-ExistingRepo`
- 文件：`git-auto-push-en.ps1` line 329-400
- 调用位置：主程序 line 594-600

### 3. 🔄 错误冷却机制

**问题（GPT风险点3）：**
- v2.0 网络错误时会无限重试，浪费资源
- 没有错误累积保护机制

**v3.0 解决方案：**
连续失败保护：
- 连续失败 5 次后，自动启动冷却机制
- 等待时间延长为 3 倍（例如：30分钟 → 90分钟）
- 显示距离上次成功推送的时间
- 冷却后自动重置计数器

**代码实现：**
```powershell
# Start-AutoSync 函数中的错误追踪
$consecutiveFailures = 0
$maxFailuresBeforeCooldown = 5
$cooldownMultiplier = 3

if ($consecutiveFailures -ge $maxFailuresBeforeCooldown) {
    $cooldownMinutes = $PushInterval * $cooldownMultiplier
    Write-Log "⚠️ Activating cooldown: waiting $cooldownMinutes minutes" "WARNING"
}
```

- 文件：`git-auto-push-en.ps1` line 478-541

### 4. ⚡ 逻辑简化（v2.0→v3.0 延续）

**改进：**
- 移除独立的 `CheckIntervalMinutes` 参数
- 只保留 `PushIntervalMinutes`
- 直接尝试推送，Git 自动处理无变化情况
- 减少 `git status` 检查，降低资源消耗

### v3.0 修改的文件

1. **git-auto-push-en.ps1**
   - 新增 `-SafeMode` 参数（line 28）
   - 新增 `Confirm-ExistingRepo` 函数（line 329-400）
   - 改进 `Initialize-GitIgnore` 函数，支持两种模式（line 169-304）
   - 改进 `Start-AutoSync` 函数，添加错误冷却机制（line 478-541）
   - 主程序入口添加仓库检测（line 594-600）

2. **setup-task-scheduler-en.ps1**
   - 新增 `-SafeMode` 参数（line 22）
   - 显示模式信息（line 63-67）
   - 传递 SafeMode 参数给主脚本（line 84-88）

3. **README.md**
   - 添加 v3.0 新特性章节
   - 更新参数说明
   - 更新 .gitignore 策略说明
   - 添加 v3.0 更新日志

### v3.0 安全性对比

| 特性 | v2.0 | v3.0 |
|------|------|------|
| .gitignore策略 | 默认追踪所有 | 两种模式可选 |
| 敏感文件保护 | 部分忽略 | 20+种自动忽略 |
| 已有仓库保护 | 无 | 检测并询问用户 |
| 错误处理 | 简单重试 | 冷却机制 |
| 资源消耗 | 持续检查 | 优化后更低 |

---

## 🚀 v2.0 重大更新 (2025-11-22)

### ✨ 核心新功能：任意目录自动同步

**更新摘要**：
- ✅ **自动初始化** - 支持任意目录自动初始化为 git 仓库
- ✅ **智能分支** - 自动创建独立的 orphan 分支
- ✅ **多实例支持** - 多个目录可同时独立同步
- ✅ **零配置** - 自动设置 remote origin 和 .gitignore

### v2.0 新增功能详解

#### 1. 自动初始化 Git 仓库
**文件**：`git-auto-push-en.ps1`
**新增参数**：
```powershell
-RemoteUrl "https://github.com/jadddw/garbage.git"  # 默认远程仓库
-AutoInit                                            # 启用自动初始化
```

**新增函数**：
```powershell
Initialize-GitRepo()          # 自动执行 git init
Set-RemoteOrigin()            # 自动关联远程仓库
Initialize-OrphanBranch()     # 自动创建独立分支
Initialize-GitIgnore()        # 自动创建 .gitignore
```

**工作流程**：
```
检测目录 → 不是 git 仓库？
    ↓
执行 git init
    ↓
设置 remote origin = garbage
    ↓
创建 orphan 分支 (独立历史)
    ↓
创建 .gitignore
    ↓
开始自动同步
```

#### 2. 独立分支策略
- 每个目录使用独立的 **orphan 分支**（无历史记录）
- 分支之间互不影响，完全隔离
- 所有分支推送到同一个 garbage 仓库

#### 3. 多实例并行支持
- 每个目录一个独立的任务调度器
- 可设置不同的检查和推送间隔
- 任务名自动区分，无冲突

#### 4. 智能 .gitignore
自动创建的 .gitignore 只忽略临时文件：
```gitignore
.DS_Store, Thumbs.db, *.tmp, *.temp
.vscode/, .idea/
System Volume Information/
$RECYCLE.BIN/
```
**特点**：默认追踪所有项目文件，只排除系统和临时文件

### v2.0 使用示例

**同步任意单个目录**：
```powershell
.\Claude-Git-Auto-Sync-Windows\setup-task-scheduler-en.ps1 `
  -RepoPath "C:\任意目录" `
  -Branch "分支名" `
  -TaskName "Git-Auto-Sync-分支名" `
  -CheckIntervalMinutes 5 `
  -PushIntervalMinutes 10
```

**同步多个目录（并行）**：
```powershell
# 目录 1
.\setup-task-scheduler-en.ps1 -RepoPath "C:\Projects\App1" -Branch "app1" -TaskName "Git-Auto-Sync-App1"

# 目录 2
.\setup-task-scheduler-en.ps1 -RepoPath "C:\Notes" -Branch "notes" -TaskName "Git-Auto-Sync-Notes"

# 互不干扰，各自独立运行
```

### v2.0 修改的文件
1. **git-auto-push-en.ps1** - 添加自动初始化逻辑（+180 行）
2. **setup-task-scheduler-en.ps1** - 添加 -AutoInit 参数，简化设置流程（-60 行）

---

## v1.0 主要修改内容

### 1. 脚本调用问题修复
**问题**：`setup-task-scheduler-en.ps1` 调用了中文版脚本而非英文版
**原因**：编码问题导致创建了英文版脚本，但任务调度器仍调用中文版
**修改位置**：`setup-task-scheduler-en.ps1` 第 41 行
**修改前**：
```powershell
$autoSyncScript = Join-Path $scriptDir "git-auto-push.ps1"
```
**修改后**：
```powershell
$autoSyncScript = Join-Path $scriptDir "git-auto-push-en.ps1"
```

**影响**：确保英文版任务调度器正确调用英文版自动推送脚本

---

### 2. 后台运行配置
**问题**：任务计划程序执行时会弹出 PowerShell 窗口，影响用户体验
**原因**：未配置 `-WindowStyle Hidden` 参数
**修改位置**：
- `setup-task-scheduler-en.ps1` 第 82 行
- `setup-task-scheduler.ps1` 第 77 行

**修改前**：
```powershell
-Argument "-NoProfile -ExecutionPolicy Bypass -File ..."
```
**修改后**：
```powershell
-Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File ..."
```

**影响**：任务在后台静默运行，不显示窗口

---

### 3. ⭐ 自动创建 .gitignore（安全机制）
**问题**：用户可能没有 .gitignore，导致 `git add -A` 把整个目录（包括虚拟环境、配置文件等）都推送到远程
**严重性**：🚨 极高 - 可能导致推送几GB不需要的文件
**修改位置**：
- `setup-task-scheduler-en.ps1` 第 58-117 行
- `setup-task-scheduler.ps1` 第 55-114 行

**新增功能**：
- ✅ 自动检测 .gitignore 是否存在
- ✅ 如果不存在，自动创建保护性 .gitignore（默认忽略所有）
- ✅ UTF-8 无 BOM 编码，避免编码问题
- ✅ 提示用户编辑 .gitignore 指定要追踪的内容
- ✅ 询问用户是否继续，防止意外

**自动创建的 .gitignore 内容**：
```gitignore
# 默认忽略所有（安全机制）
*
*/

# 常见需要忽略的目录
.vscode/
node_modules/
__pycache__/
...

# 保留 .gitignore 本身
!.gitignore

# 待办: 添加你要追踪的目录/文件
# 示例: !my-project/
#       !my-project/**
```

**影响**：
- 🛡️ 防止误推送整个目录
- 🛡️ 保护隐私和敏感文件
- 🛡️ 节省网络带宽和存储空间

---

### 4. 代理配置
**问题**：推送到 GitHub 时连接超时，无法完成推送
**原因**：国内网络环境需要代理访问 GitHub
**修改内容**：配置 Git 全局代理
```bash
git config --global http.proxy http://127.0.0.1:7897
git config --global https.proxy http://127.0.0.1:7897
```

**影响**：成功连接 GitHub 并完成推送操作

---

### 4. .gitignore 配置
**问题**：自动推送时包含了不应追踪的文件（虚拟环境、配置文件等）
**原因**：缺少 .gitignore 文件
**修改内容**：

#### test-auto-sync-000 分支（测试分支）
```gitignore
# Ignore everything
*
*/

# Only track 000 directory
!000/
!000/**

# Keep .gitignore itself
!.gitignore
```

#### feature/git-auto-sync 分支（部署分支）
```gitignore
# Ignore everything
*
*/

# Only track deployment package
!Claude-Git-Auto-Sync-Windows/
!Claude-Git-Auto-Sync-Windows/**

# Keep .gitignore itself
!.gitignore
```

**影响**：
- test-auto-sync-000：只同步 000 目录内容
- feature/git-auto-sync：只同步部署包目录

---

## 文件组织结构

### 当前结构
```
Claude-Git-Auto-Sync-Windows/
├── old/                          # 旧版中文脚本（已废弃）
│   ├── git-auto-push.ps1
│   ├── git-quick-push.bat
│   ├── setup-task-scheduler.ps1
│   └── 部署包说明.md
├── git-auto-push-en.ps1          # 英文版自动推送脚本（推荐使用）
├── git-quick-push-en.bat         # 英文版快速推送脚本
├── setup-task-scheduler-en.ps1   # 英文版任务调度器设置脚本
├── CREATE-TASK-5MIN.bat          # 5分钟间隔任务快速创建脚本
├── CLAUDE-README.md              # Claude 集成说明
├── README.md                     # 主要文档
├── QUICK-START.md                # 快速开始指南
└── WINDOWS-MIGRATION.md          # 本文档
```

**建议**：使用英文版脚本（*-en.ps1/*-en.bat），避免编码问题

---

## 部署指南

### 1. 配置 Git 代理（如需要）
```bash
git config --global http.proxy http://127.0.0.1:7897
git config --global https.proxy http://127.0.0.1:7897
```

### 2. 创建任务计划程序（以管理员身份运行）
```powershell
.\Claude-Git-Auto-Sync-Windows\setup-task-scheduler-en.ps1 `
  -RepoPath "C:\Users\用户名\Desktop" `
  -Branch "分支名" `
  -TaskName "Git-Auto-Sync-分支名" `
  -CheckIntervalMinutes 5 `
  -PushIntervalMinutes 5
```

### 3. 验证任务
```powershell
# 查看任务
Get-ScheduledTask -TaskName "任务名"

# 手动触发测试
Start-ScheduledTask -TaskName "任务名"
```

---

## 常见问题

### Q1: 推送失败，提示网络超时
**A**: 配置 Git 代理（见上方"配置 Git 代理"）

### Q2: 任务计划程序需要管理员权限
**A**: 右键 PowerShell，选择"以管理员身份运行"

### Q3: 脚本执行策略限制
**A**: 任务已配置 `-ExecutionPolicy Bypass`，无需额外配置

### Q4: 想停止自动同步
**A**:
```powershell
Stop-ScheduledTask -TaskName "任务名"
# 或删除任务
Unregister-ScheduledTask -TaskName "任务名"
```

---

## 测试环境
- **操作系统**: Windows 10/11
- **PowerShell**: 5.1+
- **Git**: 2.x
- **测试分支**: test-auto-sync-000
- **部署分支**: feature/git-auto-sync

---

## 更新日志

### 2025-11-22
- ✅ 修复脚本调用错误（setup-task-scheduler-en.ps1）
- ✅ 添加后台运行支持（-WindowStyle Hidden）
- ✅ 配置 .gitignore 分离不同分支的追踪内容
- ✅ 配置 Git 代理支持国内网络环境
- ✅ 整理文件结构，中文版脚本移至 old/ 目录
- ✅ 创建本说明文档

---

## 维护建议

1. **优先使用英文版脚本**：避免编码问题
2. **定期检查任务状态**：`Get-ScheduledTask -TaskName "任务名"`
3. **查看任务历史**：任务计划程序 → 查找任务 → 历史记录
4. **开机自启**：任务已配置 `-StartWhenAvailable`，开机后自动运行
5. **日志查看**：脚本运行时会输出详细日志

---

## 联系与支持
如有问题，请查阅：
- [README.md](./README.md) - 主文档
- [QUICK-START.md](./QUICK-START.md) - 快速开始
- [CLAUDE-README.md](./CLAUDE-README.md) - Claude 集成说明

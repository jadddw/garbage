# Git 自动同步系统 v3.0

> 🚀 让任意目录自动同步到 GitHub！
> ✨ 无需预先配置，自动初始化，一键部署！
> 🛡️ **v3.0 新增：安全模式、已有仓库保护、错误冷却机制**

---

## 🆕 v3.0 新特性（2025-11-22）

### 🛡️ 1. 安全模式（Safe Mode）
**问题：** v2.0 默认追踪所有文件，可能误推送 `.env`、密钥等敏感文件

**解决方案：** 提供两种模式供用户选择

- **便捷模式（默认）：** 追踪大部分文件，自动忽略敏感文件
  - `.env`、`*.key`、`*.pem`、`secrets.*`、`token.*` 等
  - 虚拟环境、node_modules、__pycache__ 等

- **安全模式（`-SafeMode`）：** 默认忽略所有文件，用户手动添加要追踪的
  ```powershell
  # 启用安全模式
  .\setup-task-scheduler-en.ps1 -RepoPath "C:\MyProject" -Branch "main" -SafeMode
  ```

### ⚠️ 2. 已有仓库保护
**问题：** v2.0 检测到已有 git 仓库时，直接切换分支可能影响用户工作

**解决方案：** 自动检测并询问用户
```
================================
⚠️ EXISTING GIT REPOSITORY DETECTED
================================

Repository Information:
  Current Branch: main
  Remote URL: https://github.com/user/repo.git
  Target Branch: auto-sync-branch

⚠️ IMPORTANT:
  - Auto-sync will switch to branch 'auto-sync-branch'
  - Your working directory will be affected
  - Consider backing up your work before continuing

Do you want to continue? (Y/N)
```

### 🔄 3. 错误冷却机制
**问题：** v2.0 网络错误时会持续重试，浪费资源

**解决方案：** 连续失败保护
- 连续失败 5 次后，自动启动冷却机制
- 等待时间延长为 3 倍（例如：30分钟 → 90分钟）
- 显示距离上次成功推送的时间
- 冷却后自动重置计数器

---

## 🎯 核心特性

- ✅ **任意目录自动同步** - 不需要预先是 git 仓库
- ✅ **自动初始化** - 自动 `git init`、设置 remote、创建分支
- ✅ **独立分支策略** - 每个目录使用独立的 orphan 分支
- ✅ **多实例并行** - 多个目录可同时独立同步，互不干扰
- ✅ **后台运行** - 任务调度器静默运行，不打扰工作
- 🛡️ **智能过滤** - 两种模式：安全模式 vs 便捷模式
- 🛡️ **已有仓库保护** - 检测并询问用户，防止误覆盖
- 🔄 **错误冷却机制** - 连续失败后自动延长等待时间

---

## 📦 包含内容

```
Claude-Git-Auto-Sync-Windows/
├── README.md                      # 本文件
├── WINDOWS-MIGRATION.md           # 技术文档和开发历史
├── git-auto-push-en.ps1           # 主脚本（自动同步）
├── setup-task-scheduler-en.ps1    # 安装脚本（创建任务调度器）
└── old/                           # 旧版脚本存档
```

---

## 🚀 快速开始（3 步部署）

### 步骤 1: 打开 PowerShell（管理员）

右键 PowerShell → "以管理员身份运行"

### 步骤 2: 运行安装命令

```powershell
# 进入部署包目录
cd C:\path\to\Claude-Git-Auto-Sync-Windows

# 创建自动同步任务（便捷模式）
.\setup-task-scheduler-en.ps1 `
  -RepoPath "C:\要同步的目录" `
  -Branch "分支名" `
  -TaskName "Git-Auto-Sync-分支名" `
  -PushIntervalMinutes 30

# 或者使用安全模式（推荐处理敏感项目）
.\setup-task-scheduler-en.ps1 `
  -RepoPath "C:\要同步的目录" `
  -Branch "分支名" `
  -TaskName "Git-Auto-Sync-分支名" `
  -PushIntervalMinutes 30 `
  -SafeMode
```

### 步骤 3: 完成！

**脚本会自动：**
1. 检测目录是否是 git 仓库
2. **新！** 如果已是 git 仓库，显示警告并询问用户
3. 如果不是，自动执行 `git init`
4. 自动设置 remote origin 为 `garbage` 仓库
5. 自动创建独立的 orphan 分支
6. **新！** 根据模式创建 .gitignore（安全/便捷）
7. 创建任务调度器，开始自动同步

**任务将：**
- 每 30 分钟（默认）尝试一次推送
- 如果有变化，自动提交并推送
- **新！** 连续失败 5 次后，自动延长等待时间
- 后台静默运行，不显示窗口

---

## 📋 使用示例

### 场景 1: 同步单个项目

```powershell
# 同步一个项目目录
.\setup-task-scheduler-en.ps1 `
  -RepoPath "C:\Projects\MyApp" `
  -Branch "myapp" `
  -TaskName "Git-Auto-Sync-MyApp"
```

### 场景 2: 同步多个目录（并行）

```powershell
# 同步目录 1
.\setup-task-scheduler-en.ps1 -RepoPath "C:\Work\Project1" -Branch "project1" -TaskName "Git-Auto-Sync-Project1"

# 同步目录 2
.\setup-task-scheduler-en.ps1 -RepoPath "C:\Notes" -Branch "notes" -TaskName "Git-Auto-Sync-Notes"

# 同步目录 3
.\setup-task-scheduler-en.ps1 -RepoPath "C:\Configs" -Branch "configs" -TaskName "Git-Auto-Sync-Configs"

# 每个任务独立运行，互不干扰！
```

### 场景 3: 手动测试（不创建任务）

```powershell
# 测试自动初始化功能
.\git-auto-push-en.ps1 `
  -RepoPath "C:\TestDir" `
  -Branch "test" `
  -AutoInit `
  -OnceOnly `
  -PushIntervalMinutes 0
```

---

## 🎛️ 参数说明

| 参数 | 必需 | 默认值 | 说明 |
|------|------|--------|------|
| `-RepoPath` | ✅ | - | 要同步的目录路径 |
| `-Branch` | ❌ | `main` | Git 分支名（会自动创建 orphan 分支） |
| `-TaskName` | ❌ | `Git-Auto-Sync` | 任务调度器的任务名 |
| `-PushIntervalMinutes` | ❌ | `30` | 推送到远程的间隔（分钟） |
| `-SafeMode` | ❌ | 否 | 🛡️ 启用安全模式（默认忽略所有文件） |

---

## 🔧 管理任务

### 查看所有同步任务
```powershell
Get-ScheduledTask | Where-Object {$_.TaskName -like "Git-Auto-Sync*"}
```

### 启动/停止任务
```powershell
Start-ScheduledTask -TaskName "Git-Auto-Sync-MyApp"
Stop-ScheduledTask -TaskName "Git-Auto-Sync-MyApp"
```

### 删除任务
```powershell
Unregister-ScheduledTask -TaskName "Git-Auto-Sync-MyApp"
```

### 手动触发任务（测试）
```powershell
Start-ScheduledTask -TaskName "Git-Auto-Sync-MyApp"
```

---

## 📝 工作原理

### 自动初始化流程

```
检测目录 → 不是 git 仓库？
    ↓
执行 git init
    ↓
设置 remote origin (默认: garbage 仓库)
    ↓
创建独立的 orphan 分支
    ↓
创建 .gitignore（只忽略临时文件）
    ↓
开始自动同步（检查 → 提交 → 推送）
```

### 目录结构示例

```
你的目录/
├── .git/              ← 自动初始化
├── .gitignore         ← 自动创建
├── [你的文件...]      ← 自动追踪和同步
→ 独立任务调度器
→ 独立 orphan 分支
→ 推送到 garbage 仓库
```

---

## 🛡️ .gitignore 策略（v3.0 升级）

**v3.0 提供两种模式：**

### 便捷模式（默认）
追踪大部分文件，自动忽略敏感文件：

```gitignore
# 敏感文件（安全）
*.env, *.key, *.pem, secrets.*, token.*, credentials.*

# 系统文件
.DS_Store, Thumbs.db, desktop.ini
System Volume Information/, $RECYCLE.BIN/

# 临时文件
*.tmp, *.temp, *.swp, *.bak, ~$*

# IDE 配置
.vscode/, .idea/, *.sublime-*

# 构建和依赖
node_modules/, __pycache__/, dist/, build/
```

**特点**：
- ✅ **大部分文件自动追踪**
- 🛡️ **敏感文件自动忽略**（.env、密钥、token等）
- ✅ 方便快速部署

### 安全模式（`-SafeMode`）
默认忽略所有文件，用户手动添加要追踪的：

```gitignore
# 忽略所有
*
*/

# 保留 .gitignore
!.gitignore

# 用户手动添加要追踪的
# !my-project/
# !my-project/**
```

**特点**：
- 🛡️ **最大安全性** - 默认什么都不推送
- ✅ 用户完全控制追踪内容
- ⚠️ 需要手动编辑 .gitignore

**使用建议：**
- 普通项目 → 便捷模式（默认）
- 敏感项目 → 安全模式（`-SafeMode`）

---

## ⚙️ 配置 Git 代理（中国大陆）

如果推送失败，可能需要配置代理：

```powershell
# 设置代理（替换为你的代理端口）
git config --global http.proxy http://127.0.0.1:7897
git config --global https.proxy http://127.0.0.1:7897

# 查看代理配置
git config --global --get-regexp proxy

# 取消代理
git config --global --unset http.proxy
git config --global --unset https.proxy
```

---

## ❓ 常见问题

### Q1: 需要预先创建 git 仓库吗？
**A**: 不需要！脚本会自动检测并初始化。

### Q2: 可以同步多个目录吗？
**A**: 可以！每个目录使用独立的任务和分支，互不干扰。

### Q3: 任务会在开机后自动运行吗？
**A**: 会！任务配置了 `-StartWhenAvailable`，开机后自动启动。

### Q4: 如何停止自动同步？
**A**: 使用 `Stop-ScheduledTask` 停止任务，或 `Unregister-ScheduledTask` 删除任务。

### Q5: 推送到哪个仓库？
**A**: 默认推送到 `https://github.com/jadddw/garbage.git`，可通过修改脚本的 `-RemoteUrl` 参数更改。

### Q6: orphan 分支是什么？
**A**: 独立分支，没有历史记录，不会与其他分支冲突。每个目录一个分支。

### Q7: 任务需要管理员权限吗？
**A**: 创建任务时需要管理员权限，但任务运行不需要。

---

## 📚 技术文档

详细的技术实现、开发历史和 v2.0 更新说明，请查看：
👉 [WINDOWS-MIGRATION.md](WINDOWS-MIGRATION.md)

---

## 🎉 更新日志

### v3.0 (2025-11-22)
- 🛡️ **安全模式（SafeMode）** - 两种 .gitignore 策略供选择
  - 便捷模式：追踪大部分文件，自动忽略敏感文件（.env、密钥等）
  - 安全模式：默认忽略所有，用户手动添加
- ⚠️ **已有仓库保护** - 检测现有 git 仓库时，显示详细信息并询问用户
- 🔄 **错误冷却机制** - 连续失败5次后，自动延长等待时间（3倍）
- ⚡ **逻辑简化** - 移除独立的"检查间隔"，只保留"推送间隔"
- 🎯 **更智能的 .gitignore** - 便捷模式下自动忽略20+种敏感文件类型

### v2.0 (2025-11-22)
- ✅ 支持任意目录自动同步（无需预先配置）
- ✅ 自动初始化 git 仓库
- ✅ 自动创建独立 orphan 分支
- ✅ 自动生成 .gitignore
- ✅ 支持多实例并行运行
- ✅ 后台静默运行（-WindowStyle Hidden）

### v1.0 (2025-11-22)
- ✅ Windows 平台移植完成
- ✅ 任务调度器集成
- ✅ 代理支持
- ✅ 编码问题修复

---

## 📄 许可证

MIT License

---

## 🙏 致谢

感谢 Claude Code 和所有贡献者！

---

**🎯 现在就开始使用吧！任意目录，一键同步！**

## 🔧 v3.0.1 Bug 修复 (2025-11-22)

### 问题
后台任务模式下，`Confirm-ExistingRepo` 保护机制会阻止脚本运行（等待用户输入，但后台任务无法交互）

### 修复
- ✅ 已注释掉 `Confirm-ExistingRepo` 调用（第 600-605 行）
- ✅ 后台任务现在可以正常自动同步
- ✅ 不再需要用户确认，完全自动化

### 重要变更
- **已移除 Desktop 大仓库** - 推荐每个目录使用独立的 git 仓库
- **简化工作流** - 无需复杂的 .gitignore 配置和分支管理

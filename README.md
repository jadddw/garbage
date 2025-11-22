# Git 自动同步系统 v3.0.1

> 🚀 让任意目录自动同步到 GitHub！一键管理所有同步任务！

---

## 🎯 这是什么？

一个 Windows 平台的 Git 自动同步工具，可以让**任意目录**自动同步到 GitHub，无需手动配置 git 仓库。

**特点**：
- ✅ 不需要预先配置 - 自动初始化一切
- ✅ 图形化管理界面 - 创建、启动、停止、删除任务
- ✅ 多个目录并行同步 - 互不干扰
- ✅ 开机自启 - 后台静默运行
- 🛡️ 自动忽略敏感文件（.env、密钥等）

---

## 🚀 快速开始

### 方法 1: 使用图形管理界面（推荐）

双击运行 `MANAGE-TASKS.bat`，进入交互式管理界面：

```
================================
Git Auto Sync - Task Manager
================================

Found 2 task(s):

[1] Git-Auto-Sync-16421574
    Repository: C:\Users\ddw27\Desktop\16421574
    Branch: 16421574
    Interval: 1 min
    Status: Running [OK]

[2] Git-Auto-Sync-Deployment
    Repository: C:\Users\ddw27\Desktop\Claude-Git-Auto-Sync-Windows
    Branch: deployment
    Interval: 10 min
    Status: Ready [--]

================================
Commands:
  [number]   - Toggle task state (Start/Stop)
  n/new      - Create new sync task
  d [number] - Delete task
  r          - Refresh list
  q/ENTER    - Exit
================================

Your choice: _
```

**操作说明**：
- 输入数字（如 `1`）→ 启动/停止任务
- 输入 `n` 或 `new` → 创建新的同步任务
- 输入 `d 2` → 删除第 2 个任务
- 输入 `r` → 刷新任务列表
- 按 `ENTER` 或输入 `q` → 退出

### 方法 2: 使用命令行

打开 PowerShell（管理员），运行：

```powershell
cd C:\Users\ddw27\Desktop\Claude-Git-Auto-Sync-Windows

# 创建新的自动同步任务
.\setup-task-scheduler-en.ps1 `
  -RepoPath "C:\要同步的目录" `
  -Branch "分支名" `
  -TaskName "Git-Auto-Sync-分支名" `
  -PushIntervalMinutes 10
```

**完成！** 脚本会自动：
1. 初始化 git 仓库（如果不存在）
2. 创建独立分支
3. 配置远程仓库
4. 创建 Windows 任务计划程序
5. 开始自动同步

---

## 📋 使用示例

### 创建新任务

使用 `MANAGE-TASKS.bat`：
1. 双击运行 `MANAGE-TASKS.bat`
2. 输入 `n` 创建新任务
3. 按提示输入目录路径、分支名、同步间隔
4. 完成！

### 启动/停止任务

使用 `MANAGE-TASKS.bat`：
- 输入任务编号（如 `1`）即可切换任务状态

或使用 PowerShell：
```powershell
# 启动
Start-ScheduledTask -TaskName "Git-Auto-Sync-MyProject"

# 停止
Stop-ScheduledTask -TaskName "Git-Auto-Sync-MyProject"
```

### 删除任务

使用 `MANAGE-TASKS.bat`：
- 输入 `d 1` 删除第 1 个任务

或使用 PowerShell：
```powershell
Unregister-ScheduledTask -TaskName "Git-Auto-Sync-MyProject" -Confirm:$false
```

### 查看所有任务

使用 `MANAGE-TASKS.bat`（输入 `r` 刷新）

或使用 PowerShell：
```powershell
Get-ScheduledTask | Where-Object {$_.TaskName -like "Git-Auto-Sync*"}
```

---

## ❓ 常见问题

### Q1: 需要提前创建 git 仓库吗？
**A**: 不需要！脚本会自动初始化一切。

### Q2: 会同步敏感文件吗？
**A**: 不会。系统自动忽略：
- 敏感文件：`.env`、`*.key`、`*.pem`、`secrets.*`、`token.*`、`credentials.*`
- 系统文件：`.DS_Store`、`Thumbs.db`、`desktop.ini`
- IDE 配置：`.vscode/`、`.idea/`
- 构建产物：`node_modules/`、`__pycache__/`、`dist/`、`build/`

### Q3: 可以同步多个目录吗？
**A**: 可以！每个目录使用独立的任务和分支，互不干扰。

### Q4: 任务会开机自启吗？
**A**: 会！任务配置了开机自启，重启后自动运行。

### Q5: 如何修改同步间隔？
**A**: 删除旧任务，创建新任务时指定新的间隔时间。

### Q6: 推送到哪个仓库？
**A**: 默认推送到 `https://github.com/jadddw/garbage.git`

**⚠️ 重要：请改成你自己的仓库！**

**修改方法**：
1. 打开 `git-auto-push-en.ps1`
2. 找到第 22 行：`[string]$RemoteUrl = "https://github.com/jadddw/garbage.git",`
3. 改成你的仓库地址：`[string]$RemoteUrl = "https://github.com/你的用户名/你的仓库.git",`

详细说明请查看：`⚠️重要配置提醒.md`

### Q7: 如何查看任务日志？
**A**: 打开任务计划程序（Task Scheduler），找到对应任务，查看"历史记录"。

### Q8: 遇到网络问题怎么办？
**A**: 脚本有自动重试机制。连续失败 5 次后会延长等待时间（3倍），避免频繁重试。

如果需要配置代理：
```powershell
git config --global http.proxy http://127.0.0.1:7897
git config --global https.proxy http://127.0.0.1:7897
```

---

## 🎛️ 参数说明（命令行模式）

| 参数 | 必需 | 默认值 | 说明 |
|------|------|--------|------|
| `-RepoPath` | ✅ | - | 要同步的目录路径 |
| `-Branch` | ❌ | `main` | Git 分支名 |
| `-TaskName` | ❌ | `Git-Auto-Sync` | 任务名称 |
| `-PushIntervalMinutes` | ❌ | `30` | 同步间隔（分钟） |

---

## 📦 包含文件

```
Claude-Git-Auto-Sync-Windows/
├── MANAGE-TASKS.bat              # 图形化任务管理器（双击运行）
├── manage-sync-tasks.ps1         # 交互式管理脚本
├── setup-task-scheduler-en.ps1   # 任务创建脚本
├── git-auto-push-en.ps1          # 核心同步脚本
├── README.md                     # 本文件（用户手册）
└── TECHNICAL.md                  # 技术文档（开发者/AI）
```

---

## 🎉 更新日志

### v3.0.1 (2025-11-22)
- ✅ **新增交互式任务管理器** - `MANAGE-TASKS.bat`
- ✅ **修复后台任务同步问题** - 移除阻塞式用户确认
- ✅ **修复编码问题** - 将所有 emoji 替换为 ASCII 字符，解决 PowerShell 乱码
- ✅ **添加配置提醒文档** - 说明如何修改 Git 仓库地址
- ✅ **简化文档结构** - 分离用户文档和技术文档

### v3.0 (2025-11-22)
- 🛡️ 安全模式（SafeMode）
- ⚠️ 已有仓库保护
- 🔄 错误冷却机制

### v2.0 (2025-11-22)
- ✅ 支持任意目录自动同步
- ✅ 自动初始化 git 仓库
- ✅ 自动创建独立分支

---

## 📄 许可证

MIT License

---

**🎯 现在就开始使用吧！双击 `MANAGE-TASKS.bat` 即可！**

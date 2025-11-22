# Git 自动同步系统 - 技术文档（AI/开发者专用）

> 给 AI 助手和开发者看的技术文档

---

## 📐 核心架构

### 脚本关系（重要！）

```
用户入口：MANAGE-TASKS.bat
  └─> manage-sync-tasks.ps1（任务管理界面）
      ├─> 查看任务列表
      ├─> 启用/禁用任务（Enable/Disable）
      └─> 删除任务

创建任务：setup-task-scheduler-en.ps1（脚本 1）
  └─> 唯一作用：创建 Windows 定时任务
      └─> 任务内容：定期运行脚本 2

实际工作：git-auto-push-en.ps1（脚本 2）★ 核心 ★
  ├─> 初始化 Git 仓库
  ├─> 创建 orphan 分支
  ├─> 配置远程仓库
  ├─> 创建 .gitignore
  ├─> 监控文件变化
  └─> 自动提交推送
```

**关键理解**：
- 脚本 1 = 定时器创建工具（只负责创建任务）
- 脚本 2 = 实际执行同步的核心（被定时任务调用，或手动运行）
- **脚本 1 调用脚本 2，不是包含关系！**

---

## 🔧 关键脚本详解

### 1. `manage-sync-tasks.ps1` - 任务管理界面

**核心函数**：

```powershell
Toggle-TaskState
  ├─> 如果 State == "Disabled" → Enable
  └─> 如果 State == "Ready/Running"
      ├─> Stop（如果是 Running）
      └─> Disable

# ⚠️ 重要：必须先 Stop 再 Disable！
```

**状态说明**：
- `Disabled` → 已禁用，不会自动运行
- `Ready` → 已启用，等待触发
- `Running` → 正在运行

**已修复问题**：
1. emoji 编码问题 → 替换为 ASCII 字符
2. 任务切换失败 → 先 Stop 再 Disable
3. 移除 new 功能 → 创建任务需要管理员权限，分离更安全

---

### 2. `setup-task-scheduler-en.ps1` - 定时器创建工具

**唯一作用**：创建 Windows Task Scheduler 任务

**关键参数**：
```powershell
-RepoPath              # 仓库路径
-Branch                # 分支名
-PushIntervalMinutes   # 同步间隔（默认 30 分钟）
-SafeMode              # 安全模式
```

**实际做的事**：
```powershell
1. 检查管理员权限（必需）
2. 删除同名旧任务
3. 创建任务：
   Action = 运行 git-auto-push-en.ps1
   Trigger = 每 X 分钟重复一次
4. 注册到 Task Scheduler
```

**任务配置**：
```powershell
Action: PowerShell.exe -File "git-auto-push-en.ps1" -AutoInit ...
Trigger: RepetitionInterval = X 分钟
Settings: 允许电池运行、网络可用时运行
```

---

### 3. `git-auto-push-en.ps1` - 核心同步脚本 ★

**这是真正干活的脚本！**

**关键参数**：
```powershell
-RepoPath              # 仓库路径（必需）
-Branch                # 分支名（默认 main）
-RemoteUrl             # 远程仓库（默认 jadddw/garbage.git）⚠️
-PushIntervalMinutes   # 推送间隔（默认 30）
-AutoInit              # 自动初始化标志
-OnceOnly              # 只执行一次（不循环）
-SafeMode              # 安全模式
```

**核心流程**：
```powershell
1. Initialize-GitRepo → git init
2. Set-RemoteOrigin → git remote add origin
3. Initialize-OrphanBranch → git checkout --orphan
4. Create-GitIgnore → 创建 .gitignore
5. 主循环：
   while (true) {
       检测变化 → git add . → git commit → git push
       if (失败 >= 5次) { 延长等待时间 × 3 }
       sleep(间隔)
   }
```

**错误冷却机制**：
- 连续失败 5 次 → 等待时间 × 3
- 避免频繁重试

---

## 🔑 关键配置

### ⚠️ 默认远程仓库（必须修改！）

**位置**：`git-auto-push-en.ps1` 第 22 行
```powershell
[string]$RemoteUrl = "https://github.com/jadddw/garbage.git"
```

**用户必须改成自己的仓库！**

---

### .gitignore 策略

**Convenient Mode（默认）**：
追踪大部分文件，自动忽略敏感文件：
```gitignore
.env, *.key, *.pem, secrets.*, credentials.*
node_modules/, __pycache__/, dist/, build/
.DS_Store, Thumbs.db, desktop.ini
.vscode/, .idea/
```

**Safe Mode**：
默认忽略所有，用户手动添加：
```gitignore
*
!.gitignore
# 用户添加：
# !my-folder/
```

---

## 🐛 常见问题速查

### 1. 任务切换不工作
**原因**：Running 状态无法直接 Disable
**解决**：先 Stop 再 Disable（已修复）

### 2. PowerShell 乱码
**原因**：emoji 编码问题
**解决**：替换为 ASCII（已修复）

### 3. 创建任务失败
**原因**：需要管理员权限
**解决**：右键 PowerShell "以管理员身份运行"

### 4. 推送失败
**原因**：Git 凭证未配置
**解决**：
```bash
# SSH 密钥
ssh-keygen -t ed25519
# 添加到 GitHub

# 或使用 Credential Manager
git config --global credential.helper manager-core
```

### 5. 代理问题
**原因**：网络需要代理
**解决**：
```bash
git config --global http.proxy http://127.0.0.1:7897
git config --global https.proxy http://127.0.0.1:7897
```

---

## 🔍 调试命令

```powershell
# 查看任务
Get-ScheduledTask -TaskName "Git-Auto-Sync-*"

# 查看任务详情
Get-ScheduledTaskInfo -TaskName "任务名"

# 手动测试脚本 2
.\git-auto-push-en.ps1 -RepoPath "C:\test" -Branch "test" -AutoInit -OnceOnly -PushIntervalMinutes 0

# 查看任务历史
taskschd.msc  # → 任务 → 历史记录
```

---

## 📊 Windows Task Scheduler 状态

| 状态 | 含义 | 操作 |
|------|------|------|
| `Ready` | 已启用，等待触发 | Enable-ScheduledTask |
| `Running` | 正在执行 | - |
| `Disabled` | 已禁用，不会触发 | Disable-ScheduledTask |

**操作说明**：
- `Enable` → `Disabled` 变 `Ready`
- `Disable` → `Ready/Running` 变 `Disabled`（Running 需先 Stop）
- `Start` → 立即执行一次（临时）
- `Stop` → 停止当前运行（临时）

---

## 🔐 安全建议

1. **敏感信息**：不要提交 .env、密钥文件
2. **权限管理**：查看/管理（普通权限）、创建任务（管理员）
3. **远程仓库**：使用私有仓库 + SSH 密钥

---

## 📝 重要修复记录

### 2025-11-23 (v3.0.2) ⚠️ 重大安全修复
- 🔥 **修复严重Bug**：禁用/删除任务时现在会自动杀掉后台进程
  - **问题**：之前禁用任务只是停止调度，但不会杀掉已运行的 git-auto-push 进程
  - **后果**：用户以为同步已停止，但进程仍在后台持续同步数小时
  - **修复**：新增 `Kill-TaskProcesses` 函数，在禁用/删除任务时自动终止相关进程
  - **改进**：
    * 按 RepoPath 精准匹配并杀掉对应进程（支持路径分隔符 / 和 \ 自动规范化）
    * 如果无法访问进程信息（权限不足），会警告用户以管理员身份运行
    * 提供详细的进程终止反馈
    * **只杀掉匹配的进程**，不会误杀其他正常运行的同步任务

### 2025-11-23 (v3.0.1)
- ✅ 修复 emoji 编码问题（所有 .ps1 文件）
- ✅ 修复任务切换逻辑（先 Stop 再 Disable）
- ✅ 移除 new 功能（权限分离）
- ✅ 创建配置提醒文档
- ✅ 精简 README

---

## 🎯 快速参考

### 用户想要什么？

| 需求 | 使用 | 命令 |
|------|------|------|
| 自动同步 | 脚本 1 | `.\setup-task-scheduler-en.ps1 -RepoPath "..." -Branch "..."` |
| 只初始化 | 脚本 2 | `.\git-auto-push-en.ps1 -RepoPath "..." -Branch "..." -AutoInit -OnceOnly -PushIntervalMinutes 0` |
| 查看任务 | 管理界面 | `MANAGE-TASKS.bat` |
| 启用/禁用 | 管理界面 | 输入序号 |
| 删除任务 | 管理界面 | 输入 `d 序号` |

---

**版本**：v3.0.2 (2025-11-23) - 重大安全修复
**维护者**：Claude Code AI Assistant
**许可证**：MIT License

# Git 自动同步系统 v3.3-FINAL

> 🚀 让任意目录自动同步到 GitHub！100% 静默运行，完整错误处理！原子锁机制防止竞态条件！零僵尸进程！

---

## 🎯 这是什么？

一个 Windows 平台的 Git 自动同步工具，可以让**任意目录**自动同步到 GitHub，无需手动配置 git 仓库。

**特点**：
- ✅ 不需要预先配置 - 自动初始化一切
- ✅ 100% 静默运行 - 不会闪窗口
- ✅ 完整错误处理 - 失败自动清理
- ✅ 图形化管理界面 - 查看、启用/禁用、删除任务
- ✅ 多个目录并行同步 - 互不干扰
- ✅ 开机自启 - 后台静默运行
- ✅ **零僵尸进程** - Disable/删除任务自动清理所有进程
- ✅ **智能间隔显示** - 显示真实同步间隔，不会混淆
- 🛡️ 自动忽略敏感文件（.env、密钥等）

---

## 🚀 快速开始（首次配置）

### 步骤 1：⚠️ 修改仓库地址（必须！）

**默认仓库是我的个人仓库，你需要改成你自己的！**

1. 打开 `git-auto-push-en.ps1`
2. 找到第 22 行：
   ```powershell
   [string]$RemoteUrl = "https://github.com/jadddw/garbage.git",
   ```
3. 改成你的仓库地址：
   ```powershell
   [string]$RemoteUrl = "https://github.com/你的用户名/你的仓库.git",
   ```

详细说明请查看：`⚠️重要配置提醒.md`

---

### 步骤 2：创建第一个同步任务

**右键 PowerShell "以管理员身份运行"，然后：**

```powershell
# 1. 进入安装目录
cd <安装目录>
# 例如：cd C:\Tools\Git-Auto-Sync

# 2. 创建自动同步任务
.\setup-task-scheduler-en.ps1
```

脚本会进入**交互式配置**，按提示输入：

1. **Repository Path**（要同步的目录）
   - 例如：`C:\Projects\MyApp`
   - 可以是任意目录，不需要预先配置 git

2. **Branch Name**（分支名称）
   - 例如：`my-app`
   - 建议用目录名或项目名

3. **Task Name**（任务名称）
   - 默认会自动生成：`Git-Auto-Sync-<分支名>`
   - 直接按回车使用默认值即可

4. **Push Interval**（同步间隔，分钟）
   - 默认：30 分钟
   - 建议值：15-60 分钟

5. **Safe Mode**（安全模式 vs 便捷模式）

   **便捷模式（Convenient Mode）- 推荐**
   - 输入：`N` 或直接回车
   - 策略：黑名单（默认追踪所有，排除特定文件）
   - 适用：代码项目、文档目录、个人笔记
   - 优点：开箱即用，新文件自动追踪
   - 自动忽略：`.env`、`*.key`、`*.log`、`node_modules/` 等

   **安全模式（Safe Mode）- 精确控制**
   - 输入：`Y`
   - 策略：白名单（默认忽略所有，手动添加规则）
   - 适用：敏感项目、混合目录（代码+大量临时文件）
   - 优点：绝对安全，精确控制
   - 缺点：需要手动编辑 `.gitignore` 添加追踪规则

   📖 详细对比请看下方"安全模式 vs 便捷模式详解"

---

### 步骤 3：验证任务已创建

运行以下命令查看任务：
```powershell
Get-ScheduledTask | Where-Object {$_.TaskName -like 'Git-Auto-Sync*'}
```

看到任务状态为 "Ready" 就说明配置成功了！🎉

---

## 📋 日常管理（管理已有任务）

### 使用图形界面（推荐，不需要管理员权限）

双击运行 `MANAGE-TASKS.bat`，进入交互式管理界面：

**操作说明**：
- 输入数字（如 `1`）→ 启用/禁用自动同步
- 输入 `d 2` → 删除第 2 个任务（会自动清理 .git 和进程）
- 输入 `r` → 刷新任务列表
- 按 `ENTER` 或输入 `q` → 退出

---

### 使用 PowerShell 脚本（高级）

```powershell
# 进入安装目录
cd <安装目录>

# 管理任务（删除/禁用任务会自动清理 .git 和进程）
.\manage-tasks.ps1

# 系统健康检查（检查进程、任务、锁文件）
.\system-check.ps1
```

---

### 使用 PowerShell 命令（专家）

```powershell
# 查看所有任务
Get-ScheduledTask | Where-Object {$_.TaskName -like 'Git-Auto-Sync*'}

# 启用任务（开始自动同步）
Enable-ScheduledTask -TaskName Git-Auto-Sync-分支名

# 禁用任务（停止自动同步）
Disable-ScheduledTask -TaskName Git-Auto-Sync-分支名

# 手动运行任务（立即同步一次）
Start-ScheduledTask -TaskName Git-Auto-Sync-分支名
```

⚠️ **注意**：直接使用 `Unregister-ScheduledTask` 删除任务**不会清理 .git 和进程**，建议使用 `manage-tasks.ps1` 删除。

---

## 📖 使用场景

### 场景 1：命令行模式（快速创建）

**如果你熟悉命令行，可以跳过交互式配置：**

```powershell
cd <安装目录>

.\setup-task-scheduler-en.ps1 -RepoPath C:\Projects\WebApp -Branch webapp -PushIntervalMinutes 30
```

**参数说明**：
- `-RepoPath`：要同步的目录路径
- `-Branch`：分支名称
- `-PushIntervalMinutes`：同步间隔（分钟）
- `-TaskName`：任务名称（可选，默认自动生成）
- `-SafeMode`：安全模式开关（可选）

⚠️ **路径有空格时需要双引号**：
```powershell
# ✅ 正确（路径有空格）
.\setup-task-scheduler-en.ps1 -RepoPath "C:\My Projects\WebApp" -Branch webapp -PushIntervalMinutes 30

# ✅ 正确（路径无空格）
.\setup-task-scheduler-en.ps1 -RepoPath C:\Projects\WebApp -Branch webapp -PushIntervalMinutes 30
```

---

### 场景 2：同步多个目录（互不干扰）

```powershell
cd <安装目录>

# 同步项目 1 - 每 15 分钟
.\setup-task-scheduler-en.ps1 -RepoPath C:\Projects\App1 -Branch app1 -PushIntervalMinutes 15

# 同步项目 2 - 每 60 分钟
.\setup-task-scheduler-en.ps1 -RepoPath C:\Projects\App2 -Branch app2 -PushIntervalMinutes 60
```

每个目录使用独立的任务和分支，互不干扰。

---

### 场景 3：只初始化 git 仓库，不自动同步

如果你只想把目录变成 git 仓库，但不需要自动同步：

```powershell
cd <安装目录>

.\git-auto-push-en.ps1 -RepoPath C:\要初始化的目录 -Branch 分支名 -AutoInit -OnceOnly -PushIntervalMinutes 0
```

**区别**：
| 脚本 | 自动同步 | 用途 |
|------|---------|------|
| setup-task-scheduler-en.ps1 | ✅ 是 | 创建定时任务，自动同步 |
| git-auto-push-en.ps1 | ❌ 否 | 只初始化，需要手动推送 |

---

## 🔒 安全模式 vs 便捷模式详解

选择正确的模式很重要！这决定了哪些文件会被自动同步到 GitHub。

### 📊 对比表格

| 特性 | 便捷模式（Convenient） | 安全模式（Safe） |
|------|---------------------|----------------|
| **默认行为** | 追踪所有文件（除黑名单） | 忽略所有文件（白名单） |
| **策略类型** | 🚫 黑名单（禁止特定文件） | ✅ 白名单（只允许特定文件） |
| **安全性** | ⭐⭐⭐⭐ 高 | ⭐⭐⭐⭐⭐ 极高 |
| **易用性** | ⭐⭐⭐⭐⭐ 开箱即用 | ⭐⭐ 需要手动配置 |
| **首次推送内容** | 所有文件（除黑名单） | 只有 `.gitignore` |
| **新文件处理** | 自动追踪 ✅ | 默认忽略 ❌ |
| **配置工作量** | 无需配置 | 需要编辑 `.gitignore` |
| **推荐场景** | 代码项目、文档备份 | 敏感项目、混合目录 |

---

### 🚀 便捷模式（Convenient Mode）- 黑名单策略

**核心理念**：默认允许，选择性拒绝

#### 工作方式
```gitignore
# 便捷模式的 .gitignore
# 只忽略特定类型的文件

# 敏感文件（自动保护）
*.env
*.key
*.pem
credentials.*
token.*

# 临时文件
*.tmp
*.log
*.bak

# IDE 配置
.vscode/
.idea/

# 依赖目录
node_modules/
__pycache__/
```

#### ✅ 适用场景
- ✅ **纯代码项目** - 所有代码文件自动追踪
- ✅ **文档目录** - Markdown、文本文件自动同步
- ✅ **个人笔记** - 快速备份，无敏感信息
- ✅ **快速部署** - 不想手动配置，立即开始同步

#### 优点
- 🚀 **开箱即用** - 创建任务后立即开始同步
- ⚡ **自动追踪新文件** - 添加新文件自动同步
- 🛡️ **智能保护** - 自动忽略常见敏感文件类型
- 📦 **完整备份** - 不会遗漏重要文件

#### ⚠️ 注意事项
- 首次推送前建议运行 `git status` 检查文件列表
- 如有特殊敏感文件，需手动添加到 `.gitignore`
- 大文件（如数据库、视频）可能被意外追踪

#### 实例
```
项目目录/
├── src/
│   ├── index.js     ✅ 自动追踪
│   └── utils.js     ✅ 自动追踪
├── README.md        ✅ 自动追踪
├── .env             ❌ 自动忽略（黑名单）
├── node_modules/    ❌ 自动忽略（黑名单）
└── test.log         ❌ 自动忽略（黑名单）
```

---

### 🔒 安全模式（Safe Mode）- 白名单策略

**核心理念**：默认拒绝，手动许可

#### 工作方式
```gitignore
# 安全模式的 .gitignore
# 默认忽略所有文件

# 忽略一切！
*
*/

# 只追踪 .gitignore 本身
!.gitignore

# ============================================
# TODO: 手动添加你想追踪的文件
# ============================================
# 示例：追踪 PowerShell 脚本
# !*.ps1
# !*.bat

# 示例：追踪特定文件夹
# !src/
# !src/**

# 示例：追踪所有 Markdown
# !*.md
```

#### ✅ 适用场景
- ✅ **敏感项目** - 包含密钥、配置、私密数据
- ✅ **混合目录** - 既有代码又有大量临时文件
- ✅ **不确定场景** - 不清楚哪些文件该追踪时
- ✅ **精确控制** - 需要明确知道同步了什么

#### 优点
- 🛡️ **绝对安全** - 不会意外泄露任何文件
- 🎯 **精确控制** - 明确知道哪些文件被追踪
- 🧹 **仓库干净** - 只包含你明确指定的文件
- ❌ **零意外** - 永远不会推送不该推送的文件

#### ⚠️ 注意事项
- **必须手动配置** - 创建任务后需要编辑 `.gitignore`
- **初始无同步** - 在添加规则前不会推送任何文件
- **容易遗漏** - 可能忘记添加需要追踪的文件类型

#### 配置步骤
1. 创建任务时选择 Safe Mode（输入 `Y`）
2. 打开同步目录，找到 `.gitignore` 文件
3. 在底部添加追踪规则（使用 `!` 前缀）
4. 等待下次同步，或手动运行任务

#### 实例
```
项目目录/
├── src/
│   ├── index.js     ❌ 默认忽略
│   └── utils.js     ❌ 默认忽略
├── secrets/
│   └── api.key      ❌ 默认忽略（安全！）
├── temp/
│   └── test.log     ❌ 默认忽略
└── .gitignore       ✅ 唯一追踪的文件

# 手动添加规则后：
.gitignore 底部添加：
!src/
!src/**
!*.md

结果：
├── src/
│   ├── index.js     ✅ 现在追踪
│   └── utils.js     ✅ 现在追踪
├── README.md        ✅ 现在追踪
├── secrets/
│   └── api.key      ❌ 仍然忽略（安全！）
└── temp/
    └── test.log     ❌ 仍然忽略
```

---

### 🎯 如何选择？

#### 选择便捷模式（推荐 90% 的情况）
- ✅ 纯代码项目
- ✅ 文档、笔记目录
- ✅ 不包含敏感信息
- ✅ 想快速开始，不想配置

#### 选择安全模式
- ✅ 项目包含密钥、配置文件
- ✅ 目录混合（代码+大量临时文件）
- ✅ 不确定哪些文件该同步
- ✅ 需要精确控制推送内容

#### 💡 实际建议

**场景 1：开发一个网页应用**
```
my-web-app/
├── src/          ← 想追踪
├── dist/         ← 不想追踪（构建产物）
├── .env          ← 不想追踪（敏感配置）
└── README.md     ← 想追踪

推荐：便捷模式 ✅
原因：dist/ 和 .env 会被自动忽略
```

**场景 2：工作目录备份**
```
work/
├── project-a/    ← 想追踪
├── project-b/    ← 想追踪
├── temp/         ← 不想追踪
└── passwords.txt ← 绝对不能追踪！

推荐：安全模式 ✅
原因：需要精确控制哪些文件夹被追踪
```

**场景 3：PowerShell 脚本库**
```
scripts/
├── script1.ps1   ← 想追踪
├── script2.ps1   ← 想追踪
├── README.md     ← 想追踪
└── test.log      ← 不想追踪

推荐：便捷模式 ✅
原因：.log 文件会被自动忽略
```

---

### 🛠️ 安全模式配置示例

#### 示例 1：只追踪 PowerShell 脚本
编辑 `.gitignore`，在底部添加：
```gitignore
# 追踪所有 .ps1 脚本
!*.ps1
!*.bat
!*.vbs
```

#### 示例 2：追踪特定文件夹
```gitignore
# 追踪 src 文件夹及其所有内容
!src/
!src/**

# 追踪 docs 文件夹
!docs/
!docs/**
```

#### 示例 3：追踪所有代码和文档
```gitignore
# 追踪所有代码文件
!*.ps1
!*.py
!*.js
!*.ts
!*.java

# 追踪所有文档
!*.md
!*.txt
!*.pdf
```

#### 示例 4：混合规则
```gitignore
# 追踪整个 project 文件夹
!project/
!project/**

# 但排除其中的 logs 子文件夹
project/logs/

# 追踪所有 Markdown
!*.md
```

---

### ❓ 常见问题：模式选择

**Q: 我选错了模式怎么办？**
A: 使用 `manage-tasks.ps1` 删除任务，重新创建时选择正确的模式。

**Q: 可以中途切换模式吗？**
A: 可以手动编辑 `.gitignore` 文件来改变行为，但建议删除重建。

**Q: 安全模式下如何知道文件被追踪了？**
A: 运行 `git status`，如果文件显示在列表中就是被追踪的。

**Q: 便捷模式会追踪 .env 文件吗？**
A: 不会！`.env`、`*.key`、`credentials.*` 等常见敏感文件会被自动忽略。

**Q: 安全模式下添加规则后多久生效？**
A: 下次同步周期（如 30 分钟）自动生效，或手动运行任务立即生效。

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
**A**:
1. 使用 `manage-tasks.ps1` 删除旧任务
2. 重新创建任务时指定新的间隔时间

### Q6: 推送到哪个仓库？
**A**: 默认推送到 `https://github.com/jadddw/garbage.git`

**⚠️ 重要：请改成你自己的仓库！**

**修改方法**：
1. 打开 `git-auto-push-en.ps1`
2. 找到第 22 行：`[string]$RemoteUrl = "https://github.com/jadddw/garbage.git",`
3. 改成你的仓库地址：`[string]$RemoteUrl = "https://github.com/你的用户名/你的仓库.git",`

详细说明请查看：`⚠️重要配置提醒.md`

### Q7: 为什么看不到窗口闪烁？
**A**: v3.1.0 使用 VBS 启动器实现 100% 静默运行，不会有任何窗口闪烁。

### Q8: 删除任务时会清理 .git 文件夹吗？
**A**: 使用 `manage-tasks.ps1` 删除任务会自动清理：
- ✅ 调度任务
- ✅ 运行中的进程
- ✅ .git 文件夹
- ✅ .gitignore 文件

### Q9: 如果创建任务时出错怎么办？
**A**: v3.1.0 增加了完整错误处理：
- ✅ 任何步骤失败会自动清理已创建的任务
- ✅ 显示详细的错误信息和解决建议
- ✅ 不会留下不完整的配置

### Q10: 遇到网络问题怎么办？
**A**: 脚本有自动重试机制。连续失败 5 次后会延长等待时间（3倍），避免频繁重试。

如果需要配置代理：
```powershell
git config --global http.proxy http://127.0.0.1:7897
git config --global https.proxy http://127.0.0.1:7897
```

### Q11: 如何判断系统是否有僵尸进程？
**A**: 查看 `manage-tasks-DEBUG.log` 日志文件即可判断。

**健康指标（无僵尸进程）：**
```
✅ [STEP 6] Process exists! Name: powershell, ID: 12364
   → 进程真实存在，不是僵尸

✅ [STEP 9] [SUCCESS] Process killed with Stop-Process
   → Stop-Process 一次成功（说明进程响应正常）

✅ [STEP 10] [OK] Lock file deleted
   → 锁文件正常清理
```

**僵尸进程特征（如果有问题会看到）：**
```
❌ [STALE] Process PID xxx no longer exists
   → 进程已死但锁文件还在

❌ [FAIL] Process still alive after Stop-Process
   → Stop-Process 失败，无法杀掉进程

❌ Trying WMIC method...
   → 需要用 WMIC 兜底方法（说明进程异常）

❌ FAILED TO KILL PROCESS!
   → 两种方法都失败，需要手动干预
```

**原子锁 v3.2 版本特性：**
- ✅ **原子测试与设置** - 防止竞态条件
- ✅ **进程精准识别** - 三重验证不误杀
- ✅ **自动僵尸锁清理** - 检测到死进程自动清理
- ✅ **详细调试日志** - 完整记录每个步骤

如果你的日志显示 `[SUCCESS] Process killed with Stop-Process`，说明系统运行健康，没有僵尸进程问题。

---

## 📦 包含文件

```
Claude-Git-Auto-Sync-Windows/
├── MANAGE-TASKS.bat              # 图形化任务管理器（双击运行）
├── manage-tasks.ps1              # 任务管理脚本 v3.2-ATOMIC-LOCK
├── setup-task-scheduler-en.ps1   # 任务创建脚本（带错误处理）
├── git-auto-push-en.ps1          # 核心同步脚本 v3.2-ATOMIC-LOCK
├── silent-launcher.vbs           # VBS 启动器（100% 静默）
├── kill-all-zombies.ps1          # 清理僵尸进程工具
├── README.md                     # 本文件（用户手册）
├── TECHNICAL.md                  # 技术文档（开发者/AI）
├── PERFORMANCE-OPTIMIZATION.md   # 性能优化说明
└── .gitignore                    # Git 忽略规则
```

---

## 🎉 更新日志

### v3.2-ATOMIC-LOCK (2025-11-23)
- 🔒 **原子锁机制** - 使用 FileMode.CreateNew 防止竞态条件
- ✅ **Test-and-Set 模式** - 原子测试与设置操作
- ✅ **独占文件访问** - FileShare.None 防止并发写入
- ✅ **自动僵尸锁清理** - 重试机制处理异常退出
- ✅ **PID 复用防护** - 验证进程类型避免误判
- ✅ **详细调试日志** - 完整记录原子锁操作过程

### v3.1.0 (2025-11-23)
- ✅ **VBS 启动器** - 100% 静默运行，不会闪窗口
- ✅ **完整错误处理** - 任何步骤失败自动清理，不留残留
- ✅ **自动清理进程** - 删除任务时自动杀死相关进程
- ✅ **自动清理 Git** - 删除任务时自动删除 .git 和 .gitignore
- ✅ **去除路径空格** - 所有输入自动 Trim，避免空格问题

### v3.0.1 (2025-11-22)
- ✅ **新增交互式任务管理器** - `MANAGE-TASKS.bat`
- ✅ **修复后台任务同步问题** - 移除阻塞式用户确认
- ✅ **修复编码问题** - 将所有 emoji 替换为 ASCII 字符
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

## 🔧 开发者信息

如果你想修改或扩展这个工具，请查看 `TECHNICAL.md` 了解技术细节。

---

**🎯 现在就开始使用吧！**

**新用户**：按照"快速开始"的三个步骤完成首次配置

**已有任务**：双击 `MANAGE-TASKS.bat` 即可管理


---

## �?常见问题 (Q&A)

### Q1: Disable 任务时会误杀其他任务的进程吗�?

**A**: 不会。系统使用三重验证机制确保进程隔离：

1. **任务级隔�?* - 每个任务有独立的任务名和仓库路径
2. **锁文件隔�?* - 每个仓库有独立的 `.git\sync.lock` 文件存储进程 PID
3. **三重验证机制**�?
   - �?验证进程 PID 存在
   - �?验证进程�?git-auto-push 类型
   - �?验证进程的仓库路径与当前任务匹配

**示例场景�?*
```
任务A：Git-Auto-Sync-Project1 �?C:\Project1\.git\sync.lock (PID: 1234)
任务B：Git-Auto-Sync-Project2 �?C:\Project2\.git\sync.lock (PID: 5678)

Disable 任务A �?只会杀�?PID 1234
Disable 任务B �?只会杀�?PID 5678
```

如果检测到进程不匹配，会显示错误并拒绝操作�?

---

### Q2: 为什么脚本启动有点慢�?-2秒）�?

**A**: 这是 Windows 任务计划程序 API 的固有限制，不是脚本问题�?

**原因分析�?*
- `Get-ScheduledTask` 需要查询系统所有计划任务（通常100-200个）
- 需要与 Task Scheduler 服务通信、解�?XML 定义
- 这是 Windows 系统�?API 的性能瓶颈

**已实施的优化�?*
- �?使用直接查询而非过滤所有任�?
- �?ArrayList 替代数组操作（O(n) vs O(n²)�?
- �?添加加载提示改善用户体验
- �?自动延迟替代手动确认

**实际效果�?*
- 绝对时间�?.4-1.7秒（受限�?Windows API�?
- 感知速度：显著提升（加载提示 + 流畅交互�?

详见 `PERFORMANCE-OPTIMIZATION.md`

---

### Q3: 多个任务可以指向同一个仓库吗�?

**A**: 技术上可以，但**不推�?*�?

**问题�?*
- 多个任务会共享同一�?`.git\sync.lock` 文件
- 可能导致进程冲突和同步错�?
- 管理复杂度增�?

**推荐做法�?*
- 一个仓库只创建一个任�?
- 如果需要不同分支，使用不同的仓库目�?
- 或者使�?Git worktree 功能

---

### Q4: 如何确保 Enable/Disable 操作的是同一个进程？

**A**: 系统通过任务�?�?仓库路径 �?锁文件的链式绑定确保一致性�?

**工作流程�?*

**Enable 时：**
```powershell
1. Get-TaskInfo($TaskName) �?获取任务�?RepoPath
2. Enable-ScheduledTask �?启动任务
3. 任务执行 git-auto-push.ps1 �?创建 RepoPath\.git\sync.lock
```

**Disable 时：**
```powershell
1. Get-TaskInfo($TaskName) �?获取相同�?RepoPath
2. 读取 RepoPath\.git\sync.lock �?获取 PID
3. 验证 PID 的命令行包含 RepoPath �?三重确认
4. Disable-ScheduledTask + 杀掉对应进�?
```

**关键点：**
- TaskName 是唯一标识
- RepoPath 从任务参数解析（确保一致）
- 锁文件路径由 RepoPath 决定（自然隔离）

---

### Q5: 锁机制如何防止多实例冲突�?

**A**: 使用 `.git\sync.lock` 文件实现互斥锁�?

**锁机制流程：**
```
1. 脚本启动 �?检�?.git\sync.lock
2. 如果不存�?�?创建锁文件，写入当前 PID
3. 如果存在 �?读取 PID，检查进程是否存�?
   - 存活 �?退出（已有实例运行�?
   - 不存�?�?清理旧锁，创建新�?
4. 脚本退�?�?删除锁文�?
```

**锁文件内容：**
```
C:\Project\.git\sync.lock
内容�?2345（进�?PID�?
```

**自动清理机制�?*
- 正常退出：脚本删除锁文�?
- 异常退出：下次启动检测到僵尸锁自动清�?
- 手动干预：使�?manage-tasks.ps1 清理

---

### Q6: 性能优化后还可以更快吗？

**A**: 受限�?Windows API，但可以尝试以下方法�?

**短期优化�?*
1. **减少任务数量** - 合并相关仓库
2. **清理无用任务** - 删除不需要的计划任务
3. **使用 SSD** - 加快文件系统访问

**长期方案�?*
1. **缓存机制** - 缓存任务列表，只在必要时刷新
2. **异步加载** - 后台加载任务信息
3. **简化模�?* - 提供快速列表模�?

**实际建议�?*
- 当前速度�?-2秒）对于管理工具已经足够
- 重点是改善感知速度（已实现�?
- 除非有数十个任务，否则无需进一步优�?

---

### Q7: 旧版本（manage-tasks-new.ps1）和新版本有什么区别？

**A**: 旧版本已删除，新版本包含重要�?Bug 修复�?

**主要改进�?*
| 功能 | 旧版�?| 新版�?|
|------|--------|--------|
| 进程识别 | 遍历所�?PowerShell 进程 | 读取锁文件精准定�?|
| 误杀风险 | ⚠️ 可能误杀相似进程 | �?三重验证不会误杀 |
| 任务隔离 | ⚠️ 路径匹配（不可靠�?| �?锁文件隔离（可靠�?|
| 数组操作 | O(n²) 性能�?| O(n) ArrayList 优化 |
| 用户体验 | 需要手动确�?| 自动延迟 + 清屏 |

旧版本已被删除以避免混淆�?

---

### Q8: 如何验证进程隔离是否正常工作�?

**A**: 可以通过以下步骤验证�?

**测试步骤�?*
```powershell
# 1. 创建两个测试任务
.\setup-task-scheduler-en.ps1 -RepoPath "C:\Test1" -Branch "test1" -TaskName "Git-Auto-Sync-Test1"
.\setup-task-scheduler-en.ps1 -RepoPath "C:\Test2" -Branch "test2" -TaskName "Git-Auto-Sync-Test2"

# 2. 启动两个任务
Start-ScheduledTask -TaskName "Git-Auto-Sync-Test1"
Start-ScheduledTask -TaskName "Git-Auto-Sync-Test2"

# 3. 检查锁文件
Get-Content "C:\Test1\.git\sync.lock"  # 应显�?PID1
Get-Content "C:\Test2\.git\sync.lock"  # 应显�?PID2（不同）

# 4. Disable 第一个任�?
.\manage-tasks.ps1  # 选择 Disable Test1

# 5. 验证结果
# - PID1 应该被杀�?
# - PID2 应该还在运行
# - Test2 的同步应该继续正常工�?
```

**预期输出�?*
- 只有 Test1 的进程被终止
- Test2 继续运行
- 日志明确显示操作的任务名和仓库路�?

---

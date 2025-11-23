# 新用户快速上手

## 新文件说明 (v3.3-FINAL)

本版本新增了两个重要文件,专门为新用户设计:

### 1. check-environment.ps1 - 环境检查工具

**用途**: 在创建第一个同步任务前,检查系统环境是否满足所有要求

**使用方法**:
```powershell
# 以管理员身份运行 PowerShell
cd C:\Path\To\Claude-Git-Auto-Sync-Windows
.\check-environment.ps1
```

**检查项目**:
- ✅ Git 安装状态
- ✅ Git 用户配置 (user.name / user.email)
- ✅ 仓库 URL 是否已修改(默认是作者的仓库)
- ✅ GitHub 连接性
- ✅ Git 代理配置(中国用户需要)
- ✅ GitHub 认证设置
- ✅ 管理员权限

**输出示例**:
```
========================================
 Git Auto Sync - Environment Check
========================================

[1] Checking Git installation...
    OK: git version 2.49.0.windows.1

[2] Checking Git user configuration...
    OK: user.name = jadddw
    OK: user.email = jadddw@users.noreply.github.com

[3] Checking repository URL...
    WARNING: Still using DEFAULT repository!
             https://github.com/jadddw/garbage.git
             You MUST change this to YOUR OWN repo!

...

========================================
 Summary
========================================

CRITICAL ISSUES (1):
  - Repository URL not changed (still using default)

Please fix issues before continuing.
```

---

### 2. FIRST-TIME-SETUP-GUIDE.md - 零基础完整指南

**用途**: 为完全不了解 Git / GitHub / 代理配置的新用户提供详细的分步指南

**内容包括**:

1. **Step 0: Run Environment Check** - 使用检查工具诊断问题
2. **Step 1: Install Git** - Git 安装教程(含中国镜像)
3. **Step 2: Configure Git User** - 设置 user.name 和 user.email
4. **Step 3: Configure Proxy (中国用户)** - 详细代理配置说明
   - 为什么需要代理
   - 常见代理工具 (Clash / V2ray)
   - 如何查找代理端口
   - 配置 Git 使用代理
   - 代理问题排查
5. **Step 4: Create GitHub Repository** - 创建自己的仓库
6. **Step 5: Create Personal Access Token** - GitHub 认证配置
7. **Step 6: Modify Repository URL** - ⚠️ 修改脚本中的仓库地址
8. **Step 7: Create First Sync Task** - 创建第一个同步任务
9. **Step 8: Verify Task Creation** - 验证任务是否成功
10. **Common Issues and Solutions** - 常见问题排查
11. **FAQ for New Users** - 新用户常见问题解答

**特色**:
- 假设读者零基础,不了解 Git / GitHub
- 详细解释每个概念(什么是 Git branch? 什么是 .gitignore?)
- 针对中国用户特别说明代理配置
- 包含大量实例和截图说明
- 完整的故障排查指南

---

## 为什么需要这两个文件?

### 问题背景

作者在完成所有功能开发和 Bug 修复后,进行了一次深度思考:

> "现在我想让你深度聚焦一种状态就是这个项目被别人下载了用了,那么他们的代理是怎么设计的,还有就是仓库是只需要一个仓库网址就行了吗等等问题。我希望你按照啥也不知道也没有和我一样环境的条件下考虑。"

**核心问题**:

1. **代理配置** - 中国用户如何配置代理访问 GitHub?
2. **仓库地址** - 新用户需要修改默认仓库地址
3. **环境依赖** - 需要哪些前置条件?(Git、用户配置、认证等)
4. **零基础场景** - 假设用户完全不了解 Git 生态

### 解决方案

**check-environment.ps1**:
- 自动检测所有前置条件
- 明确告知哪些配置缺失
- 区分"严重问题"和"警告"
- 一键诊断,快速定位问题

**FIRST-TIME-SETUP-GUIDE.md**:
- 完整的分步教程
- 详细解释每个概念
- 针对性解决中国用户的代理问题
- 包含故障排查和 FAQ

---

## 新用户推荐流程

### 方案 A: 自动检查 + 修复(推荐)

```powershell
# 1. 下载项目后,先运行环境检查
cd C:\Path\To\Claude-Git-Auto-Sync-Windows
.\check-environment.ps1

# 2. 根据检查结果,阅读对应章节
# - 如果提示 "Git not installed" → 看 FIRST-TIME-SETUP-GUIDE.md 的 Step 1
# - 如果提示 "Repository URL not changed" → 看 Step 6
# - 如果提示 "Cannot connect to GitHub" → 看 Step 3 (代理配置)

# 3. 修复所有问题后,重新运行检查
.\check-environment.ps1
# 直到看到 "SUCCESS: All checks passed!"

# 4. 创建第一个同步任务
.\setup-task-scheduler-en.ps1
```

### 方案 B: 完整学习流程

```powershell
# 1. 从头到尾阅读 FIRST-TIME-SETUP-GUIDE.md
# 2. 按照指南完成所有步骤
# 3. 定期运行 .\check-environment.ps1 验证进度
# 4. 遇到问题查看 "Common Issues and Solutions" 章节
```

---

## 文件清单更新

```
Claude-Git-Auto-Sync-Windows/
├── MANAGE-TASKS.bat                 # 图形化任务管理器(双击运行)
├── manage-tasks.ps1                 # 任务管理脚本 v3.3-FINAL
├── setup-task-scheduler-en.ps1      # 任务创建脚本(带错误处理)
├── git-auto-push-en.ps1             # 核心同步脚本 v3.3-FINAL
├── silent-launcher.vbs              # VBS 启动器(100% 静默)
├── check-environment.ps1            # ⭐ 新增: 环境检查工具(新用户必备)
├── system-check.ps1                 # 系统健康检查(诊断工具)
├── README.md                        # 用户手册(中文)
├── FIRST-TIME-SETUP-GUIDE.md        # ⭐ 新增: 零基础完整指南(英文)
├── TECHNICAL.md                     # 技术文档(开发者/AI)
├── PERFORMANCE-OPTIMIZATION.md      # 性能优化说明
├── ⚠️重要配置提醒.md                # 仓库地址配置说明
└── .gitignore                       # Git 忽略规则
```

---

## 总结

v3.3-FINAL 版本的重点不是修复 Bug(之前版本已经实现零僵尸进程),而是**改善新用户体验**:

- ✅ **自动化检查** - 不再需要手动排查环境问题
- ✅ **详细指南** - 覆盖所有新手可能遇到的问题
- ✅ **中国用户友好** - 专门说明代理配置步骤
- ✅ **故障排查** - 完整的 troubleshooting 流程
- ✅ **概念解释** - 解释 Git / GitHub / Token 等概念

**目标用户**: 完全不了解 Git 生态,第一次使用自动同步工具的用户。

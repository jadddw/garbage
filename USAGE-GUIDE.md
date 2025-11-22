# Git Auto Sync v3.0 - 使用规范

## ⚠️ 核心原则（必读）

### RepoPath 必须指向要同步的具体目录

**正确做法**：
```powershell
# 为 16421574 目录创建独立的 git 仓库和同步任务
.\setup-task-scheduler-en.ps1 `
  -RepoPath "C:\Users\ddw27\Desktop\16421574" `
  -Branch "16421574" `
  -TaskName "Git-Auto-Sync-16421574"
```

**错误做法**：
```powershell
# ❌ 这会在 Desktop 仓库里操作，不会同步 16421574 目录
.\setup-task-scheduler-en.ps1 `
  -RepoPath "C:\Users\ddw27\Desktop" `
  -Branch "16421574" `
  -TaskName "Git-Auto-Sync-16421574"
```

## 工作原理

### v3.0 自动初始化流程

1. **检测目录状态**
   - 脚本检查 RepoPath 是否是 git 仓库

2. **如果不是 git 仓库**（AutoInit 启用）
   ```
   执行 git init → 设置 remote origin → 创建 orphan 分支 → 创建 .gitignore
   ```

3. **如果已是 git 仓库**
   - 显示警告信息（已有仓库保护机制）
   - 检查当前分支、remote URL
   - 切换到目标分支（不存在则创建 orphan 分支）

4. **开始自动同步**
   - 每隔指定时间检查改动
   - 有改动则提交并推送

### 独立仓库 vs 父仓库分支

#### 独立仓库模式（推荐）
```
Desktop/
├── 16421574/          ← 独立的 git 仓库
│   ├── .git/          ← 自己的 git 配置
│   ├── .gitignore     ← 自己的忽略规则
│   └── [files]        ← 追踪这个目录的内容
├── ProjectA/          ← 另一个独立仓库
│   ├── .git/
│   └── [files]
```

**优点**：
- ✅ 每个目录完全独立
- ✅ .gitignore 互不影响
- ✅ 可以推送到不同的分支
- ✅ 删除目录不影响其他项目

#### 父仓库分支模式
```
Desktop/               ← 这是一个 git 仓库
├── .git/              ← 统一的 git 配置
├── .gitignore         ← 必须配置忽略规则
├── 16421574/          ← 不是独立仓库
│   └── [files]        ← 需要在父 .gitignore 中添加
├── ProjectA/
    └── [files]        ← 同样需要在父 .gitignore 中添加
```

**缺点**：
- ❌ 依赖父目录的 .gitignore 配置
- ❌ 所有子目录共享一个 git 配置
- ❌ 容易误操作影响其他目录

## 实际使用示例

### 场景 1：同步单个项目目录

```powershell
# 为 Projects/MyApp 创建独立的自动同步
.\Claude-Git-Auto-Sync-Windows\setup-task-scheduler-en.ps1 `
  -RepoPath "C:\Projects\MyApp" `
  -Branch "myapp" `
  -TaskName "Git-Auto-Sync-MyApp" `
  -PushIntervalMinutes 10
```

**结果**：
- MyApp 目录被 git init
- 创建便捷模式的 .gitignore（追踪大部分文件，忽略敏感文件）
- 每 10 分钟推送一次到 garbage 仓库的 myapp 分支

### 场景 2：同步敏感数据（安全模式）

```powershell
# 安全模式：默认忽略所有，手动添加要追踪的文件
.\Claude-Git-Auto-Sync-Windows\setup-task-scheduler-en.ps1 `
  -RepoPath "C:\Secrets\Passwords" `
  -Branch "secrets" `
  -TaskName "Git-Auto-Sync-Secrets" `
  -PushIntervalMinutes 30 `
  -SafeMode
```

**结果**：
- Passwords 目录被 git init
- 创建安全模式的 .gitignore（默认忽略所有）
- 需要手动编辑 .gitignore 添加 `!filename.txt` 来追踪特定文件

### 场景 3：同步多个目录（并行）

```powershell
# 目录 1：工作项目
.\setup-task-scheduler-en.ps1 -RepoPath "C:\Work\Project1" -Branch "project1" -TaskName "Git-Auto-Sync-Project1"

# 目录 2：个人笔记
.\setup-task-scheduler-en.ps1 -RepoPath "C:\Notes" -Branch "notes" -TaskName "Git-Auto-Sync-Notes"

# 目录 3：配置文件（安全模式）
.\setup-task-scheduler-en.ps1 -RepoPath "C:\Configs" -Branch "configs" -TaskName "Git-Auto-Sync-Configs" -SafeMode
```

**结果**：
- 3 个独立的任务同时运行
- 3 个独立的 git 仓库
- 推送到 garbage 仓库的 3 个不同分支
- 互不干扰，可分别管理

## 查看当前同步任务

```powershell
.\Claude-Git-Auto-Sync-Windows\list-sync-tasks.ps1
```

输出示例：
```
================================
Git Auto Sync - Active Tasks
================================

Task: Git-Auto-Sync-Project1
  State: Running
  Repository: C:\Work\Project1
  Branch: project1
  Push Interval: 30 minutes

Task: Git-Auto-Sync-Notes
  State: Running
  Repository: C:\Notes
  Branch: notes
  Push Interval: 30 minutes
```

## 常见错误和解决方案

### 错误 1：配置成父目录模式

**症状**：
```
Repository: C:\Users\ddw27\Desktop
Branch: 16421574
```

16421574 目录的内容没有被同步。

**原因**：RepoPath 指向了父目录，任务在 Desktop 仓库里操作。

**解决**：
```powershell
# 删除错误的任务
Unregister-ScheduledTask -TaskName "Git-Auto-Sync-16421574"

# 重新创建正确的任务
.\setup-task-scheduler-en.ps1 `
  -RepoPath "C:\Users\ddw27\Desktop\16421574" `
  -Branch "16421574" `
  -TaskName "Git-Auto-Sync-16421574"
```

### 错误 2：.gitignore 配置不当

**症状**：敏感文件被推送到 GitHub。

**原因**：使用便捷模式，但项目有特殊的敏感文件。

**解决**：
1. 停止任务：`Stop-ScheduledTask -TaskName "任务名"`
2. 编辑项目目录的 .gitignore，添加敏感文件
3. 清理 git 历史中的敏感文件（如有必要）
4. 重新启动任务

### 错误 3：任务无法启动

**症状**：任务状态显示 "Ready" 但从不运行。

**可能原因**：
- 权限不足
- RepoPath 路径不存在
- 脚本路径错误

**排查**：
1. 手动运行脚本测试：
   ```powershell
   .\git-auto-push-en.ps1 `
     -RepoPath "路径" `
     -Branch "分支" `
     -AutoInit `
     -OnceOnly
   ```
2. 查看任务历史记录
3. 检查任务计划程序的详细日志

## 最佳实践

1. **独立目录独立仓库**
   - 为每个需要同步的目录创建独立的任务
   - 不要依赖父目录的 git 配置

2. **合理选择模式**
   - 一般项目：便捷模式
   - 敏感数据：安全模式

3. **设置合适的间隔**
   - 活跃开发：5-10 分钟
   - 普通使用：30 分钟
   - 归档备份：60 分钟以上

4. **使用查看脚本**
   - 定期运行 `list-sync-tasks.ps1` 检查任务状态
   - 确保所有任务正常运行

5. **测试后部署**
   - 先用 `-OnceOnly` 手动测试
   - 确认无误后再创建任务调度器

## 技术细节

### AutoInit 参数

setup-task-scheduler-en.ps1 会自动传递 `-AutoInit` 给 git-auto-push-en.ps1：

```powershell
$scriptArguments = "... -AutoInit"
```

这意味着：
- 如果 RepoPath 不是 git 仓库，会自动初始化
- 无需手动执行 git init
- 脚本会自动配置所有必要的 git 设置

### SafeMode 参数

```powershell
-SafeMode  # 启用安全模式
```

便捷模式 .gitignore：
```gitignore
*.env
*.key
credentials.*
# ... 20+ 敏感文件模式
```

安全模式 .gitignore：
```gitignore
# Ignore everything
*
*/
!.gitignore
# TODO: 手动添加要追踪的文件
```

### Orphan 分支

每个目录推送到独立的 orphan 分支：
- 无历史记录
- 互不冲突
- 都推送到 garbage 仓库

## 总结

**核心原则**：
- ✅ RepoPath 指向具体目录
- ✅ 每个目录独立仓库
- ✅ 使用查看脚本监控
- ✅ 选择合适的模式和间隔

**避免错误**：
- ❌ RepoPath 指向父目录
- ❌ 依赖父目录的 .gitignore
- ❌ 忘记检查任务状态

---

**版本**: v3.0 (2025-11-22)
**作者**: Claude Code + User
**仓库**: https://github.com/jadddw/garbage.git

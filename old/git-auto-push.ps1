# ============================================
# Git 自动推送脚本 (PowerShell版本)
# ============================================
# 功能: 自动检测文件变化并推送到Git仓库
# 使用: .\git-auto-push.ps1 -RepoPath "C:\path\to\repo" -Branch "main"
# ============================================

param(
    [Parameter(Mandatory=$true)]
    [string]$RepoPath,

    [Parameter(Mandatory=$false)]
    [string]$Branch = "main",

    [Parameter(Mandatory=$false)]
    [int]$CheckIntervalSeconds = 300,  # 检查间隔（秒），默认5分钟

    [Parameter(Mandatory=$false)]
    [int]$PushIntervalMinutes = 30,    # 推送间隔（分钟），默认30分钟

    [Parameter(Mandatory=$false)]
    [switch]$OnceOnly  # 只执行一次，不循环
)

# 设置UTF-8编码
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

# 日志函数
function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $color = switch ($Level) {
        "ERROR" { "Red" }
        "SUCCESS" { "Green" }
        "WARNING" { "Yellow" }
        default { "White" }
    }
    Write-Host "[$timestamp] [$Level] $Message" -ForegroundColor $color
}

# 检查Git仓库
function Test-GitRepo {
    param([string]$Path)

    if (-not (Test-Path $Path)) {
        Write-Log "路径不存在: $Path" "ERROR"
        return $false
    }

    Push-Location $Path
    try {
        $gitStatus = git status 2>&1
        if ($LASTEXITCODE -ne 0) {
            Write-Log "不是有效的Git仓库: $Path" "ERROR"
            return $false
        }
        return $true
    }
    finally {
        Pop-Location
    }
}

# 检查是否有变化
function Test-HasChanges {
    param([string]$Path)

    Push-Location $Path
    try {
        $status = git status --porcelain
        return ($status.Length -gt 0)
    }
    finally {
        Pop-Location
    }
}

# 提交并推送
function Invoke-GitCommitAndPush {
    param(
        [string]$Path,
        [string]$Branch
    )

    Push-Location $Path
    try {
        # 获取变化的文件
        $changedFiles = git status --short | Measure-Object | Select-Object -ExpandProperty Count

        if ($changedFiles -eq 0) {
            Write-Log "没有文件变化，跳过提交" "INFO"
            return $false
        }

        Write-Log "检测到 $changedFiles 个文件变化" "INFO"

        # 添加所有变化
        git add -A
        if ($LASTEXITCODE -ne 0) {
            Write-Log "git add 失败" "ERROR"
            return $false
        }

        # 生成提交信息
        $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        $commitMessage = "自动保存 - $changedFiles 个文件 ($timestamp)"

        # 提交
        git commit -m $commitMessage
        if ($LASTEXITCODE -ne 0) {
            Write-Log "git commit 失败" "ERROR"
            return $false
        }

        Write-Log "提交成功: $commitMessage" "SUCCESS"

        # 推送
        Write-Log "正在推送到远程仓库..." "INFO"
        git push origin $Branch

        if ($LASTEXITCODE -eq 0) {
            Write-Log "推送成功！" "SUCCESS"
            return $true
        } else {
            Write-Log "推送失败，请检查网络或权限" "ERROR"
            return $false
        }
    }
    catch {
        Write-Log "操作出错: $_" "ERROR"
        return $false
    }
    finally {
        Pop-Location
    }
}

# 主循环
function Start-AutoSync {
    param(
        [string]$Path,
        [string]$Branch,
        [int]$CheckInterval,
        [int]$PushInterval,
        [bool]$Once
    )

    Write-Log "================================" "INFO"
    Write-Log "Git 自动同步已启动" "SUCCESS"
    Write-Log "仓库路径: $Path" "INFO"
    Write-Log "分支: $Branch" "INFO"
    Write-Log "检查间隔: $CheckInterval 秒" "INFO"
    Write-Log "推送间隔: $PushInterval 分钟" "INFO"
    Write-Log "================================" "INFO"

    $lastPushTime = Get-Date

    while ($true) {
        try {
            # 检查是否有变化
            if (Test-HasChanges -Path $Path) {
                $currentTime = Get-Date
                $timeSinceLastPush = ($currentTime - $lastPushTime).TotalMinutes

                if ($timeSinceLastPush -ge $PushInterval) {
                    Write-Log "达到推送间隔，执行提交和推送..." "INFO"

                    if (Invoke-GitCommitAndPush -Path $Path -Branch $Branch) {
                        $lastPushTime = Get-Date
                    }
                } else {
                    $remainingMinutes = [math]::Ceiling($PushInterval - $timeSinceLastPush)
                    Write-Log "检测到变化，但距离上次推送不足 $PushInterval 分钟（还需 $remainingMinutes 分钟）" "INFO"
                }
            } else {
                Write-Log "没有检测到变化" "INFO"
            }

            if ($Once) {
                Write-Log "单次执行模式，脚本结束" "INFO"
                break
            }

            # 等待下一次检查
            Start-Sleep -Seconds $CheckInterval

        }
        catch {
            Write-Log "发生错误: $_" "ERROR"
            Start-Sleep -Seconds $CheckInterval
        }
    }
}

# 主程序入口
try {
    # 检查Git仓库
    if (-not (Test-GitRepo -Path $RepoPath)) {
        Write-Log "Git仓库检查失败，脚本退出" "ERROR"
        exit 1
    }

    # 开始自动同步
    Start-AutoSync -Path $RepoPath -Branch $Branch -CheckInterval $CheckIntervalSeconds -PushInterval $PushIntervalMinutes -Once $OnceOnly

}
catch {
    Write-Log "脚本执行失败: $_" "ERROR"
    exit 1
}

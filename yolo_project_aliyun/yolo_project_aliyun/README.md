# YOLO Flask 阿里云部署版

> 基于WebView架构的YOLO目标检测Android APP服务端
> 专为阿里云轻量应用服务器优化

## 🚀 快速开始

### 1. 上传项目到服务器
```bash
# 将整个文件夹上传到 /root/yolo_project_aliyun
```

### 2. 一键部署
```bash
cd /root/yolo_project_aliyun
chmod +x 一键部署_阿里云.sh
bash 一键部署_阿里云.sh
```

### 3. 配置阿里云安全组
- 控制台 → 云服务器ECS → 安全组
- 添加入方向规则: 端口5000, 0.0.0.0/0

### 4. 访问应用
```
http://你的公网IP:5000
```

## 📦 文件清单

### 核心文件（必需）
- `app.py` - Flask主程序
- `yolo_detector.py` - 图片检测模块
- `video_detector.py` - 视频检测模块
- `yolov8n.pt` - YOLO模型文件（6.5MB）
- `requirements.txt` - Python依赖
- `templates/index.html` - Web界面

### 部署脚本
- `一键部署_阿里云.sh` - 自动化部署脚本
- `启动服务器_阿里云.sh` - Linux启动脚本
- `检查端口配置.sh` - 端口开放检查工具
- `yolo_flask.conf` - Supervisor配置文件

### 文档
- `阿里云部署完整指南.md` - 详细部署教程（⭐推荐阅读）
- `README.md` - 本文件

## 🔧 常用命令

```bash
# 查看服务状态
supervisorctl status yolo_flask

# 重启服务
supervisorctl restart yolo_flask

# 查看日志
tail -f logs/flask.log

# 查看错误日志
tail -f logs/flask_error.log

# 获取公网IP
curl ifconfig.me
```

## ⚙️ 服务器要求

### 最低配置
- CPU: 2核
- 内存: 2GB
- 硬盘: 40GB
- 带宽: 1Mbps

### 推荐配置
- CPU: 2核
- 内存: 4GB ⭐
- 硬盘: 60GB
- 带宽: 3-5Mbps ⭐

## 📱 移动端配置

修改Android APP中的WebView URL：
```java
webView.loadUrl("http://你的阿里云公网IP:5000");
```

## 🆓 免费试用

阿里云提供1个月免费试用：
- 访问: https://free.aliyun.com/
- 选择"轻量应用服务器"
- 配置: 2核4GB, Ubuntu 22.04

## 💡 问题排查

### 无法访问？
```bash
# 1. 检查服务是否运行
supervisorctl status yolo_flask

# 2. 检查端口监听
netstat -tuln | grep 5000

# 3. 运行诊断脚本
bash 检查端口配置.sh

# 4. 查看错误日志
tail -100 logs/flask_error.log
```

### 上传失败？
- 检查安全组是否开放5000端口
- 检查防火墙配置: `ufw status`
- 增大上传限制（修改app.py）

## 📊 性能指标（2核4GB）

- 图片检测: 0.5-1秒
- 视频处理: ~0.8秒/帧
- 并发处理: 3-5个请求
- 模型加载: ~3秒

## 📞 技术支持

详细文档请阅读: `阿里云部署完整指南.md`

---

**版本**: v2.0
**更新日期**: 2025-11-07
**适用于**: 阿里云轻量应用服务器 / ECS云服务器

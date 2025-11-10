#!/bin/bash

# 阿里云YOLO Flask项目一键部署脚本
# 适用于Alibaba Cloud Linux 3 (基于RHEL)

set -e  # 遇到错误立即退出

echo "========================================"
echo " 阿里云YOLO Flask 一键部署脚本"
echo " 适配 Alibaba Cloud Linux 3"
echo "========================================"
echo ""

# 颜色定义
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# 检查是否为root用户
if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}[错误]${NC} 请使用root用户运行此脚本"
    echo "运行: sudo bash 一键部署_阿里云.sh"
    exit 1
fi

# 1. 系统更新
echo -e "${YELLOW}[步骤 1/8]${NC} 更新系统包..."
yum update -y -q

# 2. 安装系统依赖
echo -e "${YELLOW}[步骤 2/8]${NC} 安装系统依赖..."
yum install -y wget curl git vim -q

# 3. 安装FFmpeg（视频处理必需）
echo -e "${YELLOW}[步骤 3/8]${NC} 安装FFmpeg..."
yum install -y epel-release -q
yum install -y ffmpeg -q

# 4. 检查Conda环境
echo -e "${YELLOW}[步骤 4/8]${NC} 检查Conda环境..."
if [ ! -d "/root/miniconda3" ]; then
    echo -e "${RED}[错误]${NC} 未找到Miniconda！"
    echo "请先安装Miniconda："
    echo "  wget https://repo.anaconda.com/miniconda/Miniconda3-latest-Linux-x86_64.sh"
    echo "  bash Miniconda3-latest-Linux-x86_64.sh"
    exit 1
fi

# 检查yolo310环境
if [ ! -d "/root/miniconda3/envs/yolo310" ]; then
    echo -e "${YELLOW}[创建]${NC} 创建conda环境 yolo310..."
    source /root/miniconda3/bin/activate
    conda create -n yolo310 python=3.10 -y
else
    echo -e "${GREEN}[已存在]${NC} conda环境 yolo310"
fi

# 5. 创建项目目录
PROJECT_DIR="/root/yolo_project_aliyun"
if [ ! -d "$PROJECT_DIR" ]; then
    echo -e "${YELLOW}[步骤 5/8]${NC} 创建项目目录..."
    mkdir -p "$PROJECT_DIR"
    echo -e "${GREEN}[提示]${NC} 请将以下文件上传到 $PROJECT_DIR："
    echo "  - app.py"
    echo "  - yolo_detector.py"
    echo "  - video_detector.py"
    echo "  - yolov8n.pt"
    echo "  - requirements.txt"
    echo "  - templates/index.html"
    echo ""
    read -p "文件已上传？按Enter继续..."
else
    echo -e "${GREEN}[步骤 5/8]${NC} 项目目录已存在"
fi

cd "$PROJECT_DIR"

# 创建必要的子目录
mkdir -p uploads results logs templates

# 6. 安装Python依赖
echo -e "${YELLOW}[步骤 6/8]${NC} 安装Python依赖包..."
source /root/miniconda3/bin/activate yolo310
pip install --upgrade pip -q
if [ -f "requirements.txt" ]; then
    pip install -r requirements.txt -q
else
    echo -e "${RED}[警告]${NC} 未找到requirements.txt，跳过依赖安装"
fi

# 7. 配置防火墙
echo -e "${YELLOW}[步骤 7/8]${NC} 配置防火墙..."
if command -v firewall-cmd &> /dev/null; then
    firewall-cmd --permanent --add-port=5000/tcp
    firewall-cmd --reload
    echo -e "${GREEN}[成功]${NC} firewalld已开放5000端口"
else
    echo -e "${YELLOW}[警告]${NC} 未检测到防火墙，请手动配置"
fi

# 8. 安装并配置Supervisor
echo -e "${YELLOW}[步骤 8/8]${NC} 配置Supervisor..."
if ! command -v supervisord &> /dev/null; then
    yum install -y supervisor -q
fi

# 启动supervisor服务
systemctl enable supervisord
systemctl start supervisord

# 配置Supervisor
cat > /etc/supervisord.d/yolo_flask.ini <<EOF
[program:yolo_flask]
command=/root/miniconda3/envs/yolo310/bin/python app.py
directory=$PROJECT_DIR
user=root
autostart=true
autorestart=true
startsecs=5
stopasgroup=true
killasgroup=true
redirect_stderr=true
stdout_logfile=$PROJECT_DIR/logs/flask.log
stdout_logfile_maxbytes=50MB
stdout_logfile_backups=10
environment=PATH="/root/miniconda3/envs/yolo310/bin",YOLO_OFFLINE=1
EOF

# 重启Supervisor
supervisorctl reread
supervisorctl update
supervisorctl restart yolo_flask 2>/dev/null || supervisorctl start yolo_flask

echo ""
echo "========================================"
echo -e "${GREEN} 部署完成！${NC}"
echo "========================================"
echo ""

# 获取公网IP
PUBLIC_IP=$(curl -s ifconfig.me)

echo -e "${GREEN}[访问地址]${NC}"
echo "  内网: http://localhost:5000"
echo "  公网: http://$PUBLIC_IP:5000"
echo ""
echo -e "${YELLOW}[重要提醒]${NC}"
echo "1. 请确保阿里云安全组已开放5000端口"
echo "   控制台 → 云服务器ECS → 安全组 → 配置规则"
echo "   添加入方向规则: 端口5000, 授权对象0.0.0.0/0"
echo ""
echo "2. 查看服务状态: supervisorctl status yolo_flask"
echo "3. 重启服务: supervisorctl restart yolo_flask"
echo "4. 查看日志: tail -f $PROJECT_DIR/logs/flask.log"
echo ""
echo -e "${GREEN}部署成功！现在可以通过浏览器访问你的YOLO检测应用了！${NC}"

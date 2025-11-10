#!/bin/bash

echo "========================================"
echo " YOLO Flask服务器 - 阿里云启动脚本"
echo "========================================"
echo ""

# 检查是否在正确目录
if [ ! -f "app.py" ]; then
    echo "[错误] 请在项目目录下运行此脚本"
    exit 1
fi

# 检查Conda
if [ ! -d "/root/miniconda3" ]; then
    echo "[错误] 未找到Miniconda"
    echo "请先安装Miniconda"
    exit 1
fi

# 检查conda环境
if [ ! -d "/root/miniconda3/envs/yolo310" ]; then
    echo "[错误] 未找到conda环境 yolo310"
    echo "创建环境: conda create -n yolo310 python=3.10 -y"
    exit 1
fi

# 激活conda环境
echo "[信息] 激活conda环境 yolo310..."
source /root/miniconda3/bin/activate yolo310
echo ""

# 安装依赖
if [ -f "requirements.txt" ]; then
    echo "[信息] 安装依赖包..."
    pip install -q -r requirements.txt
    echo "[成功] 依赖安装完成"
    echo ""
fi

# 获取服务器IP
SERVER_IP=$(curl -s ifconfig.me)

# 显示访问地址
echo "========================================"
echo " 服务器已启动"
echo "========================================"
echo ""
echo "内网访问: http://localhost:5000"
echo "公网访问: http://$SERVER_IP:5000"
echo ""
echo "[重要] 如果无法访问，请检查："
echo "1. 阿里云安全组是否开放5000端口"
echo "2. 服务器防火墙是否允许5000端口"
echo ""
echo "开放防火墙命令："
echo "  sudo firewall-cmd --add-port=5000/tcp --permanent"
echo "  sudo firewall-cmd --reload"
echo ""

# 启动Flask（生产模式）
echo "[启动中] Flask服务器正在运行..."
echo ""
python app.py

# 如果Flask停止，提示信息
echo ""
echo "[信息] 服务器已停止"

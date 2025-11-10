#!/bin/bash

# 快速更新服务器配置脚本
# 修复虚拟环境路径问题，改用conda环境

echo "========================================"
echo " 快速修复脚本"
echo " 修复虚拟环境 → conda环境"
echo "========================================"
echo ""

# 检查是否为root
if [ "$EUID" -ne 0 ]; then
    echo "[错误] 请使用root用户运行"
    echo "运行: sudo bash 快速修复.sh"
    exit 1
fi

# 1. 停止服务
echo "[步骤 1/3] 停止服务..."
supervisorctl stop yolo_flask 2>/dev/null || true
pkill -9 python gunicorn 2>/dev/null || true
sleep 2

# 2. 更新Supervisor配置
echo "[步骤 2/3] 更新Supervisor配置..."
cat > /etc/supervisord.d/yolo_flask.ini <<'EOF'
[program:yolo_flask]
command=/root/miniconda3/envs/yolo310/bin/python app.py
directory=/root/yolo_project_aliyun
user=root
autostart=true
autorestart=true
startsecs=5
stopasgroup=true
killasgroup=true
redirect_stderr=true
stdout_logfile=/root/yolo_project_aliyun/logs/flask.log
stdout_logfile_maxbytes=50MB
stdout_logfile_backups=10
environment=PATH="/root/miniconda3/envs/yolo310/bin",YOLO_OFFLINE=1
EOF

# 3. 重启服务
echo "[步骤 3/3] 重启服务..."
supervisorctl reread
supervisorctl update
supervisorctl restart yolo_flask 2>/dev/null || supervisorctl start yolo_flask

# 等待启动
echo "等待服务启动..."
sleep 5

# 检查状态
echo ""
echo "========================================"
echo " 修复完成"
echo "========================================"
echo ""
supervisorctl status yolo_flask
echo ""

# 获取IP
PUBLIC_IP=$(curl -s ifconfig.me)
echo "访问地址: http://$PUBLIC_IP:5000"
echo ""
echo "查看日志: tail -f /root/yolo_project_aliyun/logs/flask.log"

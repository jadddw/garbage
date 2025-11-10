#!/bin/bash

# 阿里云安全组配置检查和自动配置脚本

echo "========================================"
echo " 阿里云端口开放检查工具"
echo "========================================"
echo ""

# 检查5000端口是否开放
echo "[1/3] 检查防火墙状态..."

# UFW检查
if command -v ufw &> /dev/null; then
    echo "检测到UFW防火墙"
    ufw_status=$(ufw status | grep "5000")
    if [ -z "$ufw_status" ]; then
        echo "[警告] 5000端口未在UFW中开放"
        read -p "是否现在开放？(y/n): " answer
        if [ "$answer" = "y" ]; then
            sudo ufw allow 5000/tcp
            echo "[成功] 已开放5000端口"
        fi
    else
        echo "[成功] UFW已开放5000端口"
    fi
fi

# firewalld检查
if command -v firewall-cmd &> /dev/null; then
    echo "检测到firewalld"
    firewall_status=$(firewall-cmd --list-ports | grep "5000")
    if [ -z "$firewall_status" ]; then
        echo "[警告] 5000端口未在firewalld中开放"
        read -p "是否现在开放？(y/n): " answer
        if [ "$answer" = "y" ]; then
            sudo firewall-cmd --permanent --add-port=5000/tcp
            sudo firewall-cmd --reload
            echo "[成功] 已开放5000端口"
        fi
    else
        echo "[成功] firewalld已开放5000端口"
    fi
fi

echo ""
echo "[2/3] 检查端口监听状态..."
if netstat -tuln | grep ":5000" > /dev/null; then
    echo "[成功] Flask服务正在监听5000端口"
else
    echo "[警告] 5000端口未被监听，Flask可能未启动"
fi

echo ""
echo "[3/3] 阿里云安全组配置提醒"
echo "========================================"
echo ""
echo "⚠️  重要：阿里云安全组需手动配置"
echo ""
echo "配置步骤："
echo "1. 登录阿里云控制台"
echo "2. 进入【云服务器ECS】"
echo "3. 点击左侧【网络与安全】→【安全组】"
echo "4. 选择你的安全组，点击【配置规则】"
echo "5. 点击【手动添加】，配置如下："
echo ""
echo "   规则方向: 入方向"
echo "   授权策略: 允许"
echo "   协议类型: 自定义TCP"
echo "   端口范围: 5000/5000"
echo "   授权对象: 0.0.0.0/0"
echo "   描述: YOLO Flask服务"
echo ""
echo "6. 点击【保存】"
echo ""
echo "========================================"
echo ""

# 获取公网IP
PUBLIC_IP=$(curl -s ifconfig.me)
echo "你的服务器公网IP: $PUBLIC_IP"
echo "配置完成后访问: http://$PUBLIC_IP:5000"
echo ""

#!/bin/bash

# Jenkins插件安装脚本
set -e

JENKINS_URL="http://localhost:8082"

echo "🚀 开始安装Jenkins必要插件..."

# 必要的插件列表
PLUGINS=(
    "git"
    "workflow-aggregator"
    "pipeline-stage-view"
    "blueocean"
    "gitlab-plugin"
)

echo "📦 安装插件列表:"
for plugin in "${PLUGINS[@]}"; do
    echo "  - $plugin"
done

# 安装插件
echo "🔧 开始安装插件..."
for plugin in "${PLUGINS[@]}"; do
    echo "📥 安装插件: $plugin"
    if java -jar jenkins-cli.jar -s "$JENKINS_URL" install-plugin "$plugin"; then
        echo "✅ $plugin 安装成功"
    else
        echo "⚠️  $plugin 安装失败，可能已存在或有依赖问题"
    fi
done

echo ""
echo "🔄 重启Jenkins以激活插件..."
if java -jar jenkins-cli.jar -s "$JENKINS_URL" restart; then
    echo "✅ Jenkins重启命令已发送"
    echo "⏳ 等待Jenkins重启完成..."
    
    # 等待Jenkins重启
    sleep 30
    
    # 检查Jenkins是否重启完成
    for i in {1..12}; do
        if curl -s -f "$JENKINS_URL" > /dev/null 2>&1; then
            echo "✅ Jenkins重启完成！"
            break
        else
            echo "⏳ 等待Jenkins启动... ($i/12)"
            sleep 10
        fi
    done
else
    echo "❌ Jenkins重启失败"
    echo "💡 请手动重启Jenkins容器"
fi

echo ""
echo "🎉 插件安装完成！"
echo "📍 Jenkins地址: $JENKINS_URL"
echo ""
echo "下一步："
echo "1. 验证插件安装"
echo "2. 创建Pipeline任务"
echo "3. 配置GitLab集成"
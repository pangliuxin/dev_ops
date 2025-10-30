#!/bin/bash

# Jenkins插件验证脚本
set -e

JENKINS_URL="http://localhost:8082"

echo "🔍 验证Jenkins插件安装状态..."
echo "================================"

# 必要的插件列表
REQUIRED_PLUGINS=(
    "git"
    "workflow-aggregator"
    "pipeline-stage-view"
    "blueocean"
    "gitlab-plugin"
)

# 检查Jenkins服务状态
echo "📡 检查Jenkins服务状态..."
if curl -s -f "$JENKINS_URL" > /dev/null 2>&1; then
    echo "✅ Jenkins服务正常运行"
else
    echo "❌ Jenkins服务不可访问"
    exit 1
fi

echo ""
echo "🔌 检查插件安装状态:"
echo "-------------------"

# 获取已安装插件列表
INSTALLED_PLUGINS=$(java -jar jenkins-cli.jar -s "$JENKINS_URL" list-plugins 2>/dev/null || echo "")

if [ -z "$INSTALLED_PLUGINS" ]; then
    echo "❌ 无法获取插件列表"
    exit 1
fi

# 检查每个必要插件
MISSING_PLUGINS=()
for plugin in "${REQUIRED_PLUGINS[@]}"; do
    if echo "$INSTALLED_PLUGINS" | grep -q "^$plugin "; then
        echo "✅ $plugin - 已安装"
    else
        echo "❌ $plugin - 未安装"
        MISSING_PLUGINS+=("$plugin")
    fi
done

echo ""
echo "📊 插件安装总结:"
echo "---------------"
TOTAL_PLUGINS=${#REQUIRED_PLUGINS[@]}
INSTALLED_COUNT=$((TOTAL_PLUGINS - ${#MISSING_PLUGINS[@]}))

echo "总计插件: $TOTAL_PLUGINS"
echo "已安装: $INSTALLED_COUNT"
echo "缺失: ${#MISSING_PLUGINS[@]}"

if [ ${#MISSING_PLUGINS[@]} -eq 0 ]; then
    echo ""
    echo "🎉 所有必要插件已安装完成！"
    echo ""
    echo "🌟 可用功能:"
    echo "  ✅ Git集成"
    echo "  ✅ Pipeline工作流"
    echo "  ✅ Blue Ocean现代UI"
    echo "  ✅ GitLab集成"
    echo ""
    echo "🔗 访问地址:"
    echo "  Jenkins主页: $JENKINS_URL"
    echo "  Blue Ocean: $JENKINS_URL/blue"
else
    echo ""
    echo "⚠️  以下插件需要手动安装:"
    for plugin in "${MISSING_PLUGINS[@]}"; do
        echo "  - $plugin"
    done
    echo ""
    echo "💡 安装命令:"
    for plugin in "${MISSING_PLUGINS[@]}"; do
        echo "  java -jar jenkins-cli.jar -s $JENKINS_URL install-plugin $plugin"
    done
fi

echo ""
echo "🔧 下一步操作:"
echo "1. 访问Jenkins管理页面验证插件"
echo "2. 创建Pipeline任务"
echo "3. 配置GitLab webhook集成"
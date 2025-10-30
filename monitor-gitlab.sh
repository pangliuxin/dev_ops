#!/bin/bash

echo "=== GitLab 启动监控脚本 ==="
echo "监控GitLab Pod的启动状态..."
echo ""

# 获取GitLab Pod名称
GITLAB_POD=$(kubectl get pods -n devops-gitlab -l app=gitlab --no-headers | grep -v Terminating | awk '{print $1}')

if [ -z "$GITLAB_POD" ]; then
    echo "❌ 未找到GitLab Pod"
    exit 1
fi

echo "📦 GitLab Pod: $GITLAB_POD"
echo ""

# 监控循环
while true; do
    echo "⏰ $(date '+%H:%M:%S') - 检查GitLab状态..."
    
    # 获取Pod状态
    POD_STATUS=$(kubectl get pod $GITLAB_POD -n devops-gitlab --no-headers | awk '{print $3}')
    READY_STATUS=$(kubectl get pod $GITLAB_POD -n devops-gitlab --no-headers | awk '{print $2}')
    
    echo "📊 Pod状态: $POD_STATUS"
    echo "🔄 就绪状态: $READY_STATUS"
    
    # 检查是否就绪
    if [[ "$READY_STATUS" == "1/1" ]]; then
        echo ""
        echo "🎉 GitLab 已成功启动！"
        echo "🌐 访问地址: http://localhost:8083"
        echo "👤 用户名: root"
        echo "🔑 密码: admin"
        break
    fi
    
    # 显示最新日志
    echo "📝 最新日志:"
    kubectl logs $GITLAB_POD -n devops-gitlab --tail=3 2>/dev/null | sed 's/^/   /'
    
    echo "---"
    sleep 30
done
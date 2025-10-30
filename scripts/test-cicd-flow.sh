#!/bin/bash

# CI/CD流程测试脚本
# 这个脚本将测试完整的CI/CD流程

set -e

JENKINS_URL="http://localhost:8082"
GITLAB_URL="http://localhost:8081"
ARGOCD_URL="http://localhost:8080"

echo "🧪 开始测试CI/CD流程..."

# 1. 检查所有服务状态
echo "🔍 检查服务状态..."

echo "📊 Jenkins状态:"
JENKINS_STATUS=$(curl -s -o /dev/null -w "%{http_code}" "$JENKINS_URL" || echo "000")
if [ "$JENKINS_STATUS" = "200" ]; then
    echo "   ✅ Jenkins运行正常 ($JENKINS_URL)"
else
    echo "   ❌ Jenkins无法访问 (状态码: $JENKINS_STATUS)"
fi

echo "📊 GitLab状态:"
GITLAB_STATUS=$(curl -s -o /dev/null -w "%{http_code}" "$GITLAB_URL" || echo "000")
if [ "$GITLAB_STATUS" = "200" ] || [ "$GITLAB_STATUS" = "302" ]; then
    echo "   ✅ GitLab运行正常 ($GITLAB_URL)"
else
    echo "   ❌ GitLab无法访问 (状态码: $GITLAB_STATUS)"
fi

echo "📊 ArgoCD状态:"
ARGOCD_STATUS=$(curl -s -o /dev/null -w "%{http_code}" "$ARGOCD_URL" || echo "000")
if [ "$ARGOCD_STATUS" = "200" ]; then
    echo "   ✅ ArgoCD运行正常 ($ARGOCD_URL)"
else
    echo "   ❌ ArgoCD无法访问 (状态码: $ARGOCD_STATUS)"
fi

# 2. 检查Kubernetes资源
echo ""
echo "🔍 检查Kubernetes资源..."

echo "📊 Pod状态:"
kubectl get pods --all-namespaces | grep -E "(jenkins|gitlab|argocd)" | while read line; do
    echo "   $line"
done

# 3. 检查Jenkins任务
echo ""
echo "🔍 检查Jenkins任务..."
if [ "$JENKINS_STATUS" = "200" ]; then
    echo "📋 Jenkins任务列表:"
    curl -s "$JENKINS_URL/api/json?tree=jobs[name,url]" --user "admin:admin" | \
        grep -o '"name":"[^"]*"' | sed 's/"name":"//g' | sed 's/"//g' | while read job; do
        echo "   📝 $job"
    done
fi

# 4. 检查ArgoCD应用
echo ""
echo "🔍 检查ArgoCD应用..."
if [ "$ARGOCD_STATUS" = "200" ]; then
    echo "📋 ArgoCD应用状态:"
    echo "   🔗 访问ArgoCD: $ARGOCD_URL"
    echo "   📱 应用名称: sample-app"
fi

# 5. 生成测试报告
echo ""
echo "📋 CI/CD流程测试报告"
echo "===================="
echo "🌐 服务访问地址:"
echo "   Jenkins:  $JENKINS_URL"
echo "   GitLab:   $GITLAB_URL"
echo "   ArgoCD:   $ARGOCD_URL"
echo ""
echo "📝 手动测试步骤:"
echo "1. 访问Jenkins创建pipeline任务"
echo "2. 在GitLab中配置webhook"
echo "3. 提交代码测试自动构建"
echo "4. 检查ArgoCD应用同步状态"
echo ""
echo "🔧 故障排除:"
echo "- 检查端口转发是否正常运行"
echo "- 确认所有pod都处于Running状态"
echo "- 查看服务日志排查问题"
echo ""

# 6. 创建快速访问脚本
cat > /tmp/quick-access.sh << 'EOF'
#!/bin/bash
echo "🚀 DevOps平台快速访问"
echo "====================="
echo "Jenkins:  http://localhost:8082 (admin/admin)"
echo "GitLab:   http://localhost:8081 (root/password)"
echo "ArgoCD:   http://localhost:8080 (admin/admin)"
echo ""
echo "打开浏览器访问上述地址进行配置和测试"
EOF

chmod +x /tmp/quick-access.sh
echo "📖 快速访问脚本已创建: /tmp/quick-access.sh"

echo ""
echo "🎉 CI/CD流程测试完成！"
echo "💡 建议: 使用Web界面手动完成最后的配置步骤"
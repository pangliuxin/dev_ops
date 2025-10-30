#!/bin/bash

# ArgoCD Application Setup Script
# 这个脚本将在ArgoCD中创建sample-app应用程序

set -e

ARGOCD_SERVER="localhost:8080"
ARGOCD_USER="admin"
ARGOCD_PASSWORD="admin"
APP_NAME="sample-app"
GITLAB_REPO_URL="http://gitlab-service.devops-gitlab.svc.cluster.local:8081/root/sample-app.git"
TARGET_NAMESPACE="devops-sample"

echo "🚀 开始在ArgoCD中创建应用程序..."

# 1. 登录ArgoCD
echo "🔐 登录ArgoCD..."
LOGIN_RESPONSE=$(curl -s -X POST "http://${ARGOCD_SERVER}/api/v1/session" \
    -H "Content-Type: application/json" \
    -d "{\"username\":\"${ARGOCD_USER}\",\"password\":\"${ARGOCD_PASSWORD}\"}" \
    2>/dev/null || echo "")

if [ -n "$LOGIN_RESPONSE" ]; then
    TOKEN=$(echo "$LOGIN_RESPONSE" | grep -o '"token":"[^"]*"' | cut -d'"' -f4)
    if [ -n "$TOKEN" ]; then
        echo "✅ ArgoCD登录成功"
        AUTH_HEADER="Authorization: Bearer $TOKEN"
    else
        echo "❌ 无法获取ArgoCD令牌"
        exit 1
    fi
else
    echo "❌ ArgoCD登录失败"
    exit 1
fi

# 2. 检查应用是否已存在
echo "🔍 检查应用是否已存在..."
APP_CHECK=$(curl -s -H "$AUTH_HEADER" \
    "http://${ARGOCD_SERVER}/api/v1/applications/${APP_NAME}" \
    2>/dev/null || echo "")

if echo "$APP_CHECK" | grep -q "\"name\":\"${APP_NAME}\""; then
    echo "⚠️  应用 ${APP_NAME} 已存在，将更新配置..."
    UPDATE_MODE=true
else
    echo "📝 应用 ${APP_NAME} 不存在，将创建新应用..."
    UPDATE_MODE=false
fi

# 3. 添加GitLab仓库到ArgoCD
echo "🔗 添加GitLab仓库到ArgoCD..."
REPO_ADD_RESPONSE=$(curl -s -w "%{http_code}" -o /tmp/repo_add_response.json \
  -X POST \
  -H "$AUTH_HEADER" \
  -H "Content-Type: application/json" \
  -d "{
    \"repo\": \"$GITLAB_REPO_URL\",
    \"type\": \"git\",
    \"name\": \"sample-app-repo\"
  }" \
  "http://${ARGOCD_SERVER}/api/v1/repositories")

REPO_HTTP_CODE="${REPO_ADD_RESPONSE: -3}"
if [ "$REPO_HTTP_CODE" = "200" ] || [ "$REPO_HTTP_CODE" = "201" ]; then
  echo "✅ GitLab仓库添加成功"
elif [ "$REPO_HTTP_CODE" = "409" ]; then
  echo "ℹ️  GitLab仓库已存在"
else
  echo "⚠️  仓库添加可能失败，HTTP状态码: $REPO_HTTP_CODE"
  cat /tmp/repo_add_response.json 2>/dev/null || echo "无响应内容"
fi

# 4. 创建应用程序配置
echo "📋 准备应用程序配置..."
APP_CONFIG=$(cat << EOF
{
  "metadata": {
    "name": "${APP_NAME}",
    "namespace": "devops-argocd"
  },
  "spec": {
    "project": "default",
    "source": {
      "repoURL": "${GITLAB_REPO_URL}",
      "targetRevision": "HEAD",
      "path": "k8s"
    },
    "destination": {
      "server": "https://kubernetes.default.svc",
      "namespace": "${TARGET_NAMESPACE}"
    },
    "syncPolicy": {
      "automated": {
        "prune": true,
        "selfHeal": true
      },
      "syncOptions": [
        "CreateNamespace=true"
      ]
    }
  }
}
EOF
)

# 5. 创建或更新应用
if [ "$UPDATE_MODE" = "true" ]; then
    echo "🔄 更新ArgoCD应用..."
    UPDATE_RESPONSE=$(curl -s -w "%{http_code}" -o /tmp/argocd-update-response.txt \
        -H "$AUTH_HEADER" \
        -H "Content-Type: application/json" \
        -X PUT \
        "http://${ARGOCD_SERVER}/api/v1/applications/${APP_NAME}" \
        -d "$APP_CONFIG" \
        2>/dev/null || echo "000")
    
    HTTP_CODE="${UPDATE_RESPONSE: -3}"
    if [ "$HTTP_CODE" = "200" ]; then
        echo "✅ ArgoCD应用更新成功！"
    else
        echo "❌ 应用更新失败，HTTP状态码: $HTTP_CODE"
        cat /tmp/argocd-update-response.txt 2>/dev/null || echo "无响应内容"
    fi
else
    echo "🆕 创建ArgoCD应用..."
    CREATE_RESPONSE=$(curl -s -w "%{http_code}" -o /tmp/argocd-create-response.txt \
        -H "$AUTH_HEADER" \
        -H "Content-Type: application/json" \
        -X POST \
        "http://${ARGOCD_SERVER}/api/v1/applications" \
        -d "$APP_CONFIG" \
        2>/dev/null || echo "000")
    
    HTTP_CODE="${CREATE_RESPONSE: -3}"
    if [ "$HTTP_CODE" = "200" ]; then
        echo "✅ ArgoCD应用创建成功！"
    else
        echo "❌ 应用创建失败，HTTP状态码: $HTTP_CODE"
        cat /tmp/argocd-create-response.txt 2>/dev/null || echo "无响应内容"
    fi
fi

# 6. 同步应用
echo "🔄 同步ArgoCD应用..."
SYNC_RESPONSE=$(curl -s -w "%{http_code}" -o /tmp/argocd-sync-response.txt \
    -H "$AUTH_HEADER" \
    -H "Content-Type: application/json" \
    -X POST \
    "http://${ARGOCD_SERVER}/api/v1/applications/${APP_NAME}/sync" \
    -d '{"prune":true,"dryRun":false}' \
    2>/dev/null || echo "000")

SYNC_HTTP_CODE="${SYNC_RESPONSE: -3}"
if [ "$SYNC_HTTP_CODE" = "200" ]; then
    echo "✅ ArgoCD应用同步启动成功！"
else
    echo "⚠️  应用同步可能失败，HTTP状态码: $SYNC_HTTP_CODE"
    cat /tmp/argocd-sync-response.txt 2>/dev/null || echo "无响应内容"
fi

# 7. 检查应用状态
echo "🔍 检查应用状态..."
sleep 5
STATUS_RESPONSE=$(curl -s -H "$AUTH_HEADER" \
    "http://${ARGOCD_SERVER}/api/v1/applications/${APP_NAME}" \
    2>/dev/null || echo "")

if [ -n "$STATUS_RESPONSE" ]; then
    HEALTH_STATUS=$(echo "$STATUS_RESPONSE" | grep -o '"health":{"status":"[^"]*"' | cut -d'"' -f6)
    SYNC_STATUS=$(echo "$STATUS_RESPONSE" | grep -o '"sync":{"status":"[^"]*"' | cut -d'"' -f6)
    
    echo "📊 应用状态:"
    echo "   健康状态: ${HEALTH_STATUS:-Unknown}"
    echo "   同步状态: ${SYNC_STATUS:-Unknown}"
fi

# 清理临时文件
rm -f /tmp/argocd-*-response.txt

echo ""
echo "🎉 ArgoCD应用设置完成！"
echo "📍 应用地址: http://${ARGOCD_SERVER}/applications/${APP_NAME}"
echo ""
echo "下一步："
echo "1. 在Jenkins中手动创建流水线任务"
echo "2. 配置GitLab webhook"
echo "3. 测试完整的CI/CD流程"
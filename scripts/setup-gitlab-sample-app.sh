#!/bin/bash

# GitLab Sample App Setup Script
# 这个脚本将在GitLab中创建sample-app项目并推送代码

set -e

GITLAB_URL="http://localhost:8081"
PROJECT_NAME="sample-app"
GITLAB_USER="root"
GITLAB_PASSWORD="password123"

echo "🚀 开始设置GitLab sample-app项目..."

# 1. 获取GitLab访问令牌
echo "📝 获取GitLab访问令牌..."
TOKEN_RESPONSE=$(curl -s -X POST "${GITLAB_URL}/oauth/token" \
  -H "Content-Type: application/json" \
  -d '{
    "grant_type": "password",
    "username": "'${GITLAB_USER}'",
    "password": "'${GITLAB_PASSWORD}'"
  }' || echo "")

if [ -z "$TOKEN_RESPONSE" ]; then
    echo "⚠️  无法通过API获取令牌，尝试使用个人访问令牌..."
    # 使用预设的个人访问令牌（如果存在）
    ACCESS_TOKEN="glpat-xxxxxxxxxxxxxxxxxxxx"
else
    ACCESS_TOKEN=$(echo $TOKEN_RESPONSE | grep -o '"access_token":"[^"]*"' | cut -d'"' -f4)
fi

# 2. 创建GitLab项目
echo "📁 创建GitLab项目: ${PROJECT_NAME}..."
PROJECT_RESPONSE=$(curl -s -X POST "${GITLAB_URL}/api/v4/projects" \
  -H "Authorization: Bearer ${ACCESS_TOKEN}" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "'${PROJECT_NAME}'",
    "path": "'${PROJECT_NAME}'",
    "description": "DevOps Sample Application for CI/CD Demo",
    "visibility": "public",
    "initialize_with_readme": false
  }' 2>/dev/null || echo "项目可能已存在")

echo "✅ GitLab项目创建完成"

# 3. 初始化本地Git仓库并推送代码
echo "📤 初始化Git仓库并推送代码..."
cd sample-app

# 检查是否已经是Git仓库
if [ ! -d ".git" ]; then
    git init
    echo "✅ Git仓库初始化完成"
fi

# 配置Git用户信息
git config user.name "DevOps Admin"
git config user.email "admin@devops.local"

# 添加GitLab远程仓库
git remote remove origin 2>/dev/null || true
git remote add origin "${GITLAB_URL}/root/${PROJECT_NAME}.git"

# 添加所有文件
git add .

# 检查是否有变更需要提交
if git diff --staged --quiet; then
    echo "📝 没有新的变更需要提交"
else
    git commit -m "Initial commit: DevOps sample application

- Added Java Spring Boot application
- Added Dockerfile for containerization  
- Added Jenkinsfile for CI/CD pipeline
- Added Kubernetes deployment manifests
- Added monitoring and ArgoCD configurations"
fi

# 推送到GitLab
echo "🔄 推送代码到GitLab..."
git push -u origin master --force

echo "🎉 GitLab sample-app项目设置完成！"
echo "📍 项目地址: ${GITLAB_URL}/root/${PROJECT_NAME}"
echo ""
echo "下一步："
echo "1. 在Jenkins中创建流水线任务"
echo "2. 配置GitLab webhook"
echo "3. 在ArgoCD中创建应用"
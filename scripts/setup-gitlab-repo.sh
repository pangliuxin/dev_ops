#!/bin/bash

# GitLab仓库初始化脚本
# 用于建立完整的CI/CD GitOps流程

set -e

echo "🚀 开始配置GitLab仓库和CI/CD流程..."

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 项目路径
PROJECT_DIR="/Users/bytedance/Downloads/devops-k8s-project/sample-app"
GITLAB_URL="http://localhost:8081"
GITLAB_PROJECT_URL="${GITLAB_URL}/root/sample-app.git"

echo -e "${BLUE}📍 项目目录: ${PROJECT_DIR}${NC}"
echo -e "${BLUE}📍 GitLab URL: ${GITLAB_URL}${NC}"

# 检查GitLab是否可访问
echo -e "${YELLOW}🔍 检查GitLab服务状态...${NC}"
if curl -s -f "${GITLAB_URL}" > /dev/null; then
    echo -e "${GREEN}✅ GitLab服务正常运行${NC}"
else
    echo -e "${RED}❌ GitLab服务不可访问，请检查端口转发${NC}"
    echo -e "${YELLOW}💡 运行: kubectl port-forward -n devops-gitlab svc/gitlab-service 8081:8081${NC}"
    exit 1
fi

# 进入项目目录
cd "${PROJECT_DIR}"

# 检查是否已经是Git仓库
if [ ! -d ".git" ]; then
    echo -e "${YELLOW}🔧 初始化Git仓库...${NC}"
    git init
    echo -e "${GREEN}✅ Git仓库初始化完成${NC}"
else
    echo -e "${GREEN}✅ Git仓库已存在${NC}"
fi

# 检查是否有远程仓库
if git remote get-url origin > /dev/null 2>&1; then
    echo -e "${YELLOW}🔧 更新远程仓库URL...${NC}"
    git remote set-url origin "${GITLAB_PROJECT_URL}"
else
    echo -e "${YELLOW}🔧 添加远程仓库...${NC}"
    git remote add origin "${GITLAB_PROJECT_URL}"
fi

echo -e "${GREEN}✅ 远程仓库配置完成: ${GITLAB_PROJECT_URL}${NC}"

# 添加所有文件
echo -e "${YELLOW}📦 添加项目文件...${NC}"
git add .

# 检查是否有变更需要提交
if git diff --staged --quiet; then
    echo -e "${YELLOW}ℹ️  没有新的变更需要提交${NC}"
else
    echo -e "${YELLOW}💾 提交变更...${NC}"
    git commit -m "Initial commit: Spring Boot sample app for CI/CD pipeline

- 添加Spring Boot应用代码
- 包含Dockerfile用于容器化
- 包含Kubernetes部署文件
- 配置Jenkins Pipeline
- 准备GitOps流程"
    echo -e "${GREEN}✅ 代码提交完成${NC}"
fi

# 推送到GitLab
echo -e "${YELLOW}🚀 推送代码到GitLab...${NC}"
echo -e "${BLUE}📝 注意: 首次推送可能需要在GitLab中创建项目${NC}"
echo -e "${BLUE}📝 GitLab访问地址: ${GITLAB_URL}${NC}"
echo -e "${BLUE}📝 用户名: root${NC}"
echo -e "${BLUE}📝 密码: 需要在首次访问时设置${NC}"

# 尝试推送（可能需要手动创建项目）
if git push -u origin main 2>/dev/null; then
    echo -e "${GREEN}✅ 代码推送成功${NC}"
else
    echo -e "${YELLOW}⚠️  推送失败，可能需要先在GitLab中创建项目${NC}"
    echo -e "${BLUE}📋 手动步骤:${NC}"
    echo -e "${BLUE}   1. 访问 ${GITLAB_URL}${NC}"
    echo -e "${BLUE}   2. 使用root用户登录（首次需要设置密码）${NC}"
    echo -e "${BLUE}   3. 创建新项目 'sample-app'${NC}"
    echo -e "${BLUE}   4. 然后运行: git push -u origin main${NC}"
fi

echo ""
echo -e "${GREEN}🎉 GitLab仓库配置完成！${NC}"
echo ""
echo -e "${BLUE}📋 下一步操作:${NC}"
echo -e "${BLUE}   1. 访问GitLab: ${GITLAB_URL}${NC}"
echo -e "${BLUE}   2. 访问Jenkins: http://localhost:8082 (admin/admin)${NC}"
echo -e "${BLUE}   3. 访问ArgoCD: http://localhost:8080 (admin/admin)${NC}"
echo ""
echo -e "${YELLOW}🔄 完整CI/CD流程:${NC}"
echo -e "${YELLOW}   Git提交 → GitLab → Jenkins构建 → Docker镜像 → ArgoCD部署 → Kubernetes${NC}"
echo ""
echo -e "${GREEN}✨ 准备就绪！开始您的GitOps之旅吧！${NC}"
#!/bin/bash
set -e

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

GITHUB_OWNER=${GITHUB_OWNER:-}
GITHUB_REPO=${GITHUB_REPO:-devops-k8s-project}
GITHUB_TOKEN=${GITHUB_TOKEN:-}
GITHUB_REMOTE_URL=${GITHUB_REMOTE_URL:-}
TARGET_BRANCH=${TARGET_BRANCH:-devops-k8s-project}

if [ -z "$GITHUB_TOKEN" ]; then
  echo "❌ 缺少 GITHUB_TOKEN（需要 repo 权限的 PAT）"
  echo "👉 示例：export GITHUB_TOKEN=ghp_xxx"
  exit 1
fi

if [ -z "$GITHUB_OWNER" ]; then
  echo "🔎 正在通过 GitHub API 获取当前用户登录名..."
  GITHUB_OWNER=$(curl -s -H "Authorization: token $GITHUB_TOKEN" https://api.github.com/user | sed -n 's/.*"login":"\([^\"]*\)".*/\1/p')
  if [ -z "$GITHUB_OWNER" ]; then
    echo "❌ 无法获取用户登录名，请设置 GITHUB_OWNER"
    echo "👉 示例：export GITHUB_OWNER=your-username"
    exit 1
  fi
  echo "✅ 检测到 GitHub 用户：$GITHUB_OWNER"
fi

echo "🚀 准备推送到 GitHub：$GITHUB_OWNER/$GITHUB_REPO"

# 初始化 Git 仓库（如未初始化）
if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "📦 初始化Git仓库"
  git init
fi

# 切换到目标分支（避免覆盖远程默认分支）
git checkout -B "$TARGET_BRANCH"

# 确保 .gitignore 生效
echo "📄 添加所有文件（受 .gitignore 约束）"
git add .

# 若无更改也能继续
git commit -m "Initial commit: DevOps K8s CI/CD demo" || echo "ℹ️ 没有可提交的更改，跳过提交"

# 设置远程地址（使用 token 无交互推送）
REMOTE_URL="${GITHUB_REMOTE_URL}"
if [ -z "$REMOTE_URL" ]; then
  REMOTE_URL="https://${GITHUB_TOKEN}@github.com/${GITHUB_OWNER}/${GITHUB_REPO}.git"
fi
echo "🔗 检查仓库是否存在：$GITHUB_OWNER/$GITHUB_REPO"
REPO_STATUS=$(curl -s -o /dev/null -w "%{http_code}" -H "Authorization: token $GITHUB_TOKEN" "https://api.github.com/repos/${GITHUB_OWNER}/${GITHUB_REPO}")
if [ "$REPO_STATUS" != "200" ]; then
  echo "📦 仓库不存在，准备创建（private=true）"
  CREATE_STATUS=$(curl -s -o /tmp/create_repo_resp.json -w "%{http_code}" \
    -X POST -H "Authorization: token $GITHUB_TOKEN" \
    -H "Content-Type: application/json" \
    -d '{"name":"'"$GITHUB_REPO"'","private":true}' \
    https://api.github.com/user/repos)
  if [ "$CREATE_STATUS" != "201" ]; then
    echo "❌ 仓库创建失败（HTTP $CREATE_STATUS），返回："
    cat /tmp/create_repo_resp.json || true
    exit 1
  fi
  echo "✅ 仓库已创建：https://github.com/${GITHUB_OWNER}/${GITHUB_REPO}"
fi
if git remote get-url origin >/dev/null 2>&1; then
  git remote set-url origin "$REMOTE_URL"
else
  git remote add origin "$REMOTE_URL"
fi

echo "🌐 远程：$(git remote -v | head -n1)"

echo "⬆️ 推送到 GitHub 分支：$TARGET_BRANCH"
git push -u origin "$TARGET_BRANCH"

echo "✅ 推送完成：https://github.com/${GITHUB_OWNER}/${GITHUB_REPO}"
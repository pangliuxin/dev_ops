# 仓库整理与推送说明

本项目已添加根级 `.gitignore`，排除了日志、临时文件、敏感与二进制文件（如 `cookies.txt`、`logs/`、`jenkins-cli.jar`、`sample-app/target/` 等）。

## 推送到 GitHub

推荐使用脚本 `scripts/push-to-github.sh`，支持使用 `GITHUB_TOKEN` 无交互推送。

### 环境变量
- `GITHUB_OWNER`: 您的 GitHub 用户名或组织名（例如 `your-username`）
- `GITHUB_REPO`: 仓库名（默认：`devops-k8s-project`）
- `GITHUB_TOKEN`: GitHub Personal Access Token（需拥有 `repo` 权限）
 - `GITHUB_REMOTE_URL`: 可选，完整远程地址（例如 `https://github.com/<owner>/<repo>.git`），设置后覆盖上面 owner+repo 组合
 - `TARGET_BRANCH`: 可选，推送的分支名（默认：`devops-k8s-project`），避免覆盖远程默认分支

### 使用步骤
```bash
export GITHUB_OWNER=your-username
export GITHUB_TOKEN=ghp_xxx   # 需具备 repo 权限
# 可选：自定义仓库名
export GITHUB_REPO=devops-k8s-project

chmod +x scripts/push-to-github.sh
./scripts/push-to-github.sh
```

脚本会：
- 初始化 git 仓库（如未初始化）
- 创建 `main` 分支并做首次提交
- 设置 `origin` 远程地址为 GitHub 仓库
- 执行 `git push -u origin main`

若推送失败，请检查：
- `GITHUB_TOKEN` 是否有效并具备 `repo` 权限
- `GITHUB_OWNER` 是否填写正确
- 是否存在网络代理或防火墙阻挡

## 针对指定仓库示例（push 到 `pangliuxin/dev_ops`）

如果需要将当前项目推送到仓库 `https://github.com/pangliuxin/dev_ops`，建议使用如下命令（将创建或更新分支 `devops-k8s-project`）：

```bash
export GITHUB_TOKEN=ghp_xxx            # 需具备该仓库的写权限
export GITHUB_OWNER=pangliuxin
export GITHUB_REPO=dev_ops
export TARGET_BRANCH=devops-k8s-project

chmod +x scripts/push-to-github.sh
./scripts/push-to-github.sh
```

如果更偏好显式指定完整远程地址（例如您有 `repo` 权限但不希望脚本拼装 token URL），可以这样：

```bash
export GITHUB_TOKEN=ghp_xxx
export GITHUB_REMOTE_URL=https://${GITHUB_TOKEN}@github.com/pangliuxin/dev_ops.git
export TARGET_BRANCH=devops-k8s-project

chmod +x scripts/push-to-github.sh
./scripts/push-to-github.sh
```
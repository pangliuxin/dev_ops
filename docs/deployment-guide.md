# DevOps K8s 部署和使用指南

## 目录
1. [项目概述](#项目概述)
2. [系统要求](#系统要求)
3. [快速开始](#快速开始)
4. [详细部署步骤](#详细部署步骤)
5. [服务配置](#服务配置)
6. [访问服务](#访问服务)
7. [日常管理](#日常管理)
8. [备份和恢复](#备份和恢复)
9. [性能优化](#性能优化)
10. [常见问题](#常见问题)

## 项目概述

本项目提供了一个完整的DevOps解决方案，基于Kubernetes部署，包含以下核心组件：

- **GitLab CE**: 代码仓库和Git管理
- **Jenkins**: 持续集成和持续部署
- **SonarQube**: 代码质量分析
- **ArgoCD**: GitOps部署管理
- **Prometheus**: 监控和告警
- **Grafana**: 数据可视化和仪表板

### 架构特点

- **高可用**: 所有组件支持多副本部署
- **可扩展**: 支持水平扩容和负载均衡
- **监控完备**: 全面的监控和告警体系
- **自动化**: 一键部署和管理脚本
- **安全**: RBAC权限控制和网络隔离

## 系统要求

### 硬件要求

| 资源 | 最低要求 | 推荐配置 |
|------|----------|----------|
| CPU | 4核 | 8核+ |
| 内存 | 8GB | 16GB+ |
| 磁盘 | 50GB | 100GB+ |
| 网络 | 稳定互联网连接 | 高速网络 |

### 软件要求

- **操作系统**: macOS 12.0+
- **Docker Desktop**: 4.0+（启用Kubernetes）
- **kubectl**: 1.24+
- **Helm**: 3.8+（可选，推荐安装）

### 网络要求

- 稳定的互联网连接（用于拉取镜像）
- 以下端口不被占用：80, 443, 8080, 9000, 3000, 9090

## 快速开始

### 1. 环境检查

```bash
# 克隆项目
git clone <project-repo>
cd devops-k8s-project

# 检查环境
./scripts/check-environment.sh
```

### 2. 一键部署

```bash
# 部署所有组件
./scripts/deploy.sh

# 或者指定操作
./scripts/deploy.sh deploy    # 部署
./scripts/deploy.sh cleanup   # 清理
./scripts/deploy.sh status    # 状态检查
```

### 3. 访问服务

部署完成后，通过以下地址访问各服务：

- GitLab: http://gitlab.local
- Jenkins: http://jenkins.local
- SonarQube: http://sonarqube.local
- ArgoCD: http://argocd.local
- Grafana: http://grafana.local
- Prometheus: http://prometheus.local

## 详细部署步骤

### 步骤1: 准备环境

1. **安装Docker Desktop**
   ```bash
   # 下载并安装Docker Desktop
   # https://www.docker.com/products/docker-desktop
   
   # 启用Kubernetes
   # Docker Desktop -> Settings -> Kubernetes -> Enable Kubernetes
   ```

2. **配置资源**
   ```bash
   # 推荐Docker Desktop资源配置：
   # - CPU: 6核
   # - 内存: 12GB
   # - 磁盘: 100GB
   ```

3. **验证环境**
   ```bash
   docker --version
   kubectl version --client
   kubectl cluster-info
   ```

### 步骤2: 项目准备

1. **下载项目**
   ```bash
   git clone <project-repo>
   cd devops-k8s-project
   ```

2. **检查项目结构**
   ```
   devops-k8s-project/
   ├── namespaces/          # 命名空间配置
   ├── storage/             # 存储配置
   ├── network/             # 网络配置
   ├── gitlab/              # GitLab部署文件
   ├── jenkins/             # Jenkins部署文件
   ├── sonarqube/           # SonarQube部署文件
   ├── argocd/              # ArgoCD部署文件
   ├── prometheus/          # Prometheus部署文件
   ├── grafana/             # Grafana部署文件
   ├── scripts/             # 自动化脚本
   └── docs/                # 文档
   ```

### 步骤3: 执行部署

1. **环境检查**
   ```bash
   ./scripts/check-environment.sh
   ```

2. **开始部署**
   ```bash
   ./scripts/deploy.sh
   ```

3. **监控部署进度**
   ```bash
   # 查看所有Pod状态
   kubectl get pods --all-namespaces
   
   # 查看特定命名空间
   kubectl get pods -n devops-gitlab
   kubectl get pods -n devops-jenkins
   kubectl get pods -n devops-monitoring
   ```

### 步骤4: 配置主机名

部署脚本会提示配置/etc/hosts文件，或手动添加：

```bash
sudo vim /etc/hosts

# 添加以下内容：
127.0.0.1 gitlab.local
127.0.0.1 jenkins.local
127.0.0.1 sonarqube.local
127.0.0.1 argocd.local
127.0.0.1 grafana.local
127.0.0.1 prometheus.local
```

## 服务配置

### GitLab配置

1. **首次访问**
   - URL: http://gitlab.local
   - 用户名: root
   - 密码: admin

2. **创建项目**
   ```bash
   # 在GitLab中创建新项目
   # 配置SSH密钥
   # 推送代码到仓库
   ```

3. **配置Runner**
   ```bash
   # Runner会自动注册，检查状态：
   kubectl logs -f deployment/gitlab-runner -n devops-gitlab
   ```

### Jenkins配置

1. **首次访问**
   - URL: http://jenkins.local
   - 用户名: admin
   - 密码: admin

2. **安装插件**
   ```bash
   # 推荐插件已预装：
   # - Kubernetes Plugin
   # - GitLab Plugin
   # - SonarQube Scanner
   # - Docker Pipeline
   # - Blue Ocean
   ```

3. **配置Pipeline**
   ```groovy
   pipeline {
       agent {
           kubernetes {
               yaml """
               apiVersion: v1
               kind: Pod
               spec:
                 containers:
                 - name: docker
                   image: docker:20.10.16-dind
                   securityContext:
                     privileged: true
               """
           }
       }
       stages {
           stage('Checkout') {
               steps {
                   git 'http://gitlab-service.devops-gitlab/root/your-project.git'
               }
           }
           stage('Build') {
               steps {
                   container('docker') {
                       sh 'docker build -t your-app .'
                   }
               }
           }
           stage('Test') {
               steps {
                   sh 'mvn test'
               }
           }
           stage('SonarQube Analysis') {
               steps {
                   withSonarQubeEnv('sonarqube') {
                       sh 'mvn sonar:sonar'
                   }
               }
           }
           stage('Deploy') {
               steps {
                   sh 'kubectl apply -f k8s-manifests/'
               }
           }
       }
   }
   ```

### SonarQube配置

1. **首次访问**
   - URL: http://sonarqube.local
   - 用户名: admin
   - 密码: admin

2. **创建项目**
   ```bash
   # 在SonarQube中创建项目
   # 生成Token用于Jenkins集成
   # 配置质量门禁
   ```

### ArgoCD配置

1. **首次访问**
   - URL: http://argocd.local
   - 用户名: admin
   - 密码: admin

2. **添加仓库**
   ```bash
   # 通过UI或CLI添加Git仓库
   argocd repo add http://gitlab-service.devops-gitlab/root/your-config-repo.git
   ```

3. **创建应用**
   ```yaml
   apiVersion: argoproj.io/v1alpha1
   kind: Application
   metadata:
     name: sample-app
     namespace: devops-argocd
   spec:
     project: default
     source:
       repoURL: http://gitlab-service.devops-gitlab/root/your-config-repo.git
       targetRevision: HEAD
       path: manifests
     destination:
       server: https://kubernetes.default.svc
       namespace: default
     syncPolicy:
       automated:
         prune: true
         selfHeal: true
   ```

### Grafana配置

1. **首次访问**
   - URL: http://grafana.local
   - 用户名: admin
   - 密码: admin

2. **预置仪表板**
   - Kubernetes集群监控
   - DevOps流水线监控
   - 应用性能监控

## 访问服务

### 服务地址和凭据

| 服务 | 地址 | 用户名 | 密码 | 说明 |
|------|------|--------|------|------|
| GitLab | http://gitlab.local | root | admin | 代码仓库 |
| Jenkins | http://jenkins.local | admin | admin | CI/CD |
| SonarQube | http://sonarqube.local | admin | admin | 代码质量 |
| ArgoCD | http://argocd.local | admin | admin | GitOps |
| Grafana | http://grafana.local | admin | admin | 监控面板 |
| Prometheus | http://prometheus.local | - | - | 监控数据 |

### 端口转发访问

如果Ingress有问题，可以使用端口转发：

```bash
# GitLab
kubectl port-forward -n devops-gitlab service/gitlab-service 8080:80

# Jenkins
kubectl port-forward -n devops-jenkins service/jenkins-service 8081:8080

# SonarQube
kubectl port-forward -n devops-sonarqube service/sonarqube-service 9000:9000

# ArgoCD
kubectl port-forward -n devops-argocd service/argocd-server 8082:443

# Grafana
kubectl port-forward -n devops-monitoring service/grafana-service 3000:3000

# Prometheus
kubectl port-forward -n devops-monitoring service/prometheus-service 9090:9090
```

## 日常管理

### 使用管理脚本

```bash
# 查看所有组件状态
./scripts/manage-components.sh status all

# 重启特定组件
./scripts/manage-components.sh restart gitlab

# 扩容组件
./scripts/manage-components.sh scale jenkins 3

# 查看日志
./scripts/manage-components.sh logs grafana

# 进入容器
./scripts/manage-components.sh exec gitlab
```

### 手动管理

```bash
# 查看资源状态
kubectl get all --all-namespaces

# 查看Pod日志
kubectl logs -f <pod-name> -n <namespace>

# 进入Pod
kubectl exec -it <pod-name> -n <namespace> -- /bin/bash

# 扩缩容
kubectl scale deployment <deployment-name> -n <namespace> --replicas=3

# 更新配置
kubectl apply -f <config-file>
```

## 备份和恢复

### 数据备份

1. **GitLab备份**
   ```bash
   # 进入GitLab容器
   kubectl exec -it <gitlab-pod> -n devops-gitlab -- gitlab-backup create
   
   # 复制备份文件
   kubectl cp devops-gitlab/<gitlab-pod>:/var/opt/gitlab/backups/ ./backups/gitlab/
   ```

2. **Jenkins备份**
   ```bash
   # 备份Jenkins Home
   kubectl cp devops-jenkins/<jenkins-pod>:/var/jenkins_home ./backups/jenkins/
   ```

3. **数据库备份**
   ```bash
   # PostgreSQL备份
   kubectl exec -it <postgres-pod> -n devops-gitlab -- pg_dump -U postgres gitlab > gitlab_backup.sql
   ```

### 配置备份

```bash
# 备份Kubernetes配置
kubectl get all --all-namespaces -o yaml > k8s-backup.yaml

# 备份ConfigMaps和Secrets
kubectl get configmaps --all-namespaces -o yaml > configmaps-backup.yaml
kubectl get secrets --all-namespaces -o yaml > secrets-backup.yaml
```

## 性能优化

### 资源调优

1. **调整资源限制**
   ```yaml
   resources:
     requests:
       memory: "2Gi"
       cpu: "1000m"
     limits:
       memory: "4Gi"
       cpu: "2000m"
   ```

2. **配置HPA**
   ```yaml
   apiVersion: autoscaling/v2
   kind: HorizontalPodAutoscaler
   metadata:
     name: gitlab-hpa
   spec:
     scaleTargetRef:
       apiVersion: apps/v1
       kind: Deployment
       name: gitlab
     minReplicas: 2
     maxReplicas: 5
     metrics:
     - type: Resource
       resource:
         name: cpu
         target:
           type: Utilization
           averageUtilization: 70
   ```

### 存储优化

1. **使用SSD存储类**
   ```yaml
   storageClassName: fast-ssd
   ```

2. **配置存储回收策略**
   ```yaml
   reclaimPolicy: Retain
   ```

### 网络优化

1. **配置资源限制**
   ```yaml
   annotations:
     nginx.ingress.kubernetes.io/proxy-body-size: "100m"
     nginx.ingress.kubernetes.io/proxy-read-timeout: "600"
   ```

## 常见问题

### Q1: Pod一直处于Pending状态

**原因**: 资源不足或调度问题

**解决方案**:
```bash
# 检查节点资源
kubectl describe nodes

# 检查Pod事件
kubectl describe pod <pod-name> -n <namespace>

# 增加Docker Desktop资源配置
```

### Q2: 服务无法访问

**原因**: Ingress配置或hosts文件问题

**解决方案**:
```bash
# 检查Ingress状态
kubectl get ingress --all-namespaces

# 检查hosts文件
cat /etc/hosts | grep local

# 使用端口转发临时访问
kubectl port-forward service/<service-name> <local-port>:<service-port> -n <namespace>
```

### Q3: GitLab初始化失败

**原因**: 内存不足或数据库连接问题

**解决方案**:
```bash
# 检查GitLab日志
kubectl logs -f deployment/gitlab -n devops-gitlab

# 检查PostgreSQL状态
kubectl get pods -n devops-gitlab | grep postgres

# 重启GitLab
./scripts/manage-components.sh restart gitlab
```

### Q4: Jenkins插件安装失败

**原因**: 网络问题或插件兼容性

**解决方案**:
```bash
# 检查Jenkins日志
kubectl logs -f deployment/jenkins -n devops-jenkins

# 手动安装插件
# 通过Jenkins UI: Manage Jenkins -> Manage Plugins
```

### Q5: 监控数据不显示

**原因**: Prometheus配置或服务发现问题

**解决方案**:
```bash
# 检查Prometheus targets
# 访问 http://prometheus.local/targets

# 检查服务注解
kubectl get services --all-namespaces -o yaml | grep prometheus

# 重启Prometheus
./scripts/manage-components.sh restart prometheus
```

---

更多问题请参考[故障排查指南](troubleshooting-guide.md)或提交Issue。
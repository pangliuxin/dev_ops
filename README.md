# DevOps Kubernetes 项目

🚀 **完整的DevOps CI/CD平台，基于Kubernetes构建**

## 📋 项目概述

这是一个完整的DevOps平台项目，集成了现代软件开发和运维所需的核心工具链。通过Kubernetes编排，提供了从代码提交到生产部署的完整CI/CD流程。

## 🚀 项目概述

本项目提供了一套完整的、生产就绪的DevOps平台，包含以下核心组件：

### 核心组件

| 组件 | 版本 | 功能 | 高可用 |
|------|------|------|--------|
| **GitLab CE** | 16.5.0 | 代码仓库、CI/CD、项目管理 | ✅ 3副本 |
| **Jenkins** | 2.426.1 | 持续集成、流水线编排 | ✅ 2副本 |
| **SonarQube** | 10.3 | 代码质量分析、安全扫描 | ✅ 2副本 |
| **ArgoCD** | 2.9.0 | GitOps部署、应用管理 | ✅ 3副本 |
| **Prometheus** | 2.47.0 | 监控数据收集、告警 | ✅ 2副本 |
| **Grafana** | 10.2.0 | 数据可视化、仪表板 | ✅ 2副本 |

### 支撑组件

- **PostgreSQL 15**: 数据库服务
- **Redis 7**: 缓存服务  
- **NGINX Ingress**: 负载均衡和路由
- **Node Exporter**: 节点监控
- **kube-state-metrics**: 集群状态监控

## 🏗️ 架构特点

- **🔄 高可用**: 所有组件支持多副本部署，确保服务连续性
- **📈 可扩展**: 支持水平扩容和自动伸缩
- **🔍 监控完备**: 全面的监控告警体系，实时掌握系统状态  
- **🤖 自动化**: 一键部署和智能管理脚本
- **🔒 安全**: RBAC权限控制、网络隔离、数据加密
- **📊 可观测**: 完整的日志、指标、链路追踪

## 📋 系统要求

### 硬件要求

| 资源 | 最低配置 | 推荐配置 |
|------|----------|----------|
| **CPU** | 4核 | 8核+ |
| **内存** | 8GB | 16GB+ |
| **磁盘** | 50GB | 100GB+ |
| **网络** | 稳定互联网连接 | 高速网络 |

### 软件要求

- **macOS**: 12.0+
- **Docker Desktop**: 4.0+ (启用Kubernetes)
- **kubectl**: 1.24+
- **Helm**: 3.8+ (可选)

## ⚡ 快速开始

### 1️⃣ 环境准备

```bash
# 克隆项目
git clone <your-repo-url>
cd devops-k8s-project

# 检查环境
./scripts/check-environment.sh
```

### 2️⃣ 一键部署

```bash
# 部署所有组件
./scripts/deploy.sh

# 等待部署完成（约10-15分钟）
```

### 3️⃣ 访问服务

| 服务 | 地址 | 用户名 | 密码 |
|------|------|--------|------|
| 🦊 **GitLab** | http://gitlab.local | `root` | `admin` |
| 🚀 **Jenkins** | http://jenkins.local | `admin` | `admin` |
| 🔍 **SonarQube** | http://sonarqube.local | `admin` | `admin` |
| 📦 **ArgoCD** | http://argocd.local | `admin` | `admin` |
| 📊 **Grafana** | http://grafana.local | `admin` | `admin` |
| 📈 **Prometheus** | http://prometheus.local | - | - |

## 📁 项目结构

```
devops-k8s-project/
├── 📁 namespaces/           # Kubernetes命名空间配置
├── 📁 storage/              # 存储类和持久卷配置
├── 📁 network/              # 网络和Ingress配置
├── 📁 gitlab/               # GitLab部署配置
│   ├── postgresql.yaml      # PostgreSQL数据库
│   ├── redis.yaml          # Redis缓存
│   ├── gitlab.yaml         # GitLab主应用
│   └── gitlab-runner.yaml  # GitLab Runner
├── 📁 jenkins/              # Jenkins部署配置
├── 📁 sonarqube/           # SonarQube部署配置
├── 📁 argocd/              # ArgoCD部署配置
├── 📁 prometheus/          # Prometheus监控配置
│   ├── prometheus.yaml     # Prometheus主服务
│   ├── node-exporter.yaml # 节点监控
│   └── kube-state-metrics.yaml # 集群状态监控
├── 📁 grafana/             # Grafana可视化配置
├── 📁 scripts/             # 自动化脚本
│   ├── check-environment.sh    # 环境检查
│   ├── deploy.sh              # 一键部署
│   └── manage-components.sh   # 组件管理
└── 📁 docs/                # 项目文档
    ├── deployment-guide.md    # 部署指南
    └── troubleshooting-guide.md # 故障排查
```

## 🛠️ 使用指南

### 组件管理

```bash
# 查看所有组件状态
./scripts/manage-components.sh status all

# 重启特定组件
./scripts/manage-components.sh restart gitlab

# 扩容组件
./scripts/manage-components.sh scale jenkins 3

# 查看组件日志
./scripts/manage-components.sh logs grafana

# 进入组件容器
./scripts/manage-components.sh exec gitlab
```

### 部署管理

```bash
# 查看部署状态
./scripts/deploy.sh status

# 清理所有组件
./scripts/deploy.sh cleanup

# 重新部署
./scripts/deploy.sh deploy
```

### 手动操作

```bash
# 查看Pod状态
kubectl get pods --all-namespaces

# 查看服务状态
kubectl get services --all-namespaces

# 查看Ingress状态
kubectl get ingress --all-namespaces

# 端口转发访问（如果Ingress有问题）
kubectl port-forward -n devops-gitlab service/gitlab-service 8080:80
```

## 🔧 配置说明

### 资源配置

每个组件都有合理的资源请求和限制配置：

```yaml
resources:
  requests:
    memory: "2Gi"
    cpu: "1000m"
  limits:
    memory: "4Gi" 
    cpu: "2000m"
```

### 存储配置

使用三种存储类满足不同性能需求：

- **fast-ssd**: 高性能SSD，用于数据库和关键应用
- **standard-hdd**: 标准存储，用于日志和备份
- **high-iops**: 高IOPS存储，用于监控数据

### 网络配置

- **Ingress Controller**: NGINX，支持负载均衡和SSL终止
- **Service Mesh**: 服务间通信和流量管理
- **Network Policy**: 网络隔离和安全策略

## 📊 监控和告警

### Prometheus监控指标

- **基础设施**: CPU、内存、磁盘、网络
- **Kubernetes**: Pod、Service、Deployment状态
- **应用**: 各组件的业务指标
- **自定义**: 业务相关的关键指标

### Grafana仪表板

- **Kubernetes集群监控**: 节点和Pod状态
- **DevOps流水线监控**: CI/CD执行状态
- **应用性能监控**: 响应时间、错误率
- **资源使用监控**: 资源利用率趋势

### 告警规则

- **服务可用性**: 组件宕机告警
- **资源使用**: CPU/内存/磁盘使用率告警
- **性能指标**: 响应时间、错误率告警
- **业务指标**: 构建失败、部署异常告警

## 🔐 安全特性

### 访问控制

- **RBAC**: 基于角色的权限控制
- **Service Account**: 服务账户隔离
- **Network Policy**: 网络访问控制
- **Pod Security**: Pod安全策略

### 数据保护

- **Secrets管理**: 敏感信息加密存储
- **数据加密**: 传输和存储加密
- **备份策略**: 定期数据备份
- **审计日志**: 完整的操作审计

## 🚀 CI/CD流水线

### 标准流水线

1. **代码检出** → 从GitLab拉取代码
2. **质量检查** → SonarQube代码扫描
3. **单元测试** → 自动化测试执行
4. **构建镜像** → Docker镜像构建
5. **安全扫描** → 镜像安全检查
6. **部署应用** → ArgoCD自动部署
7. **验证测试** → 部署后验证

### Jenkins Pipeline示例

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
        stage('Code Quality') {
            steps {
                withSonarQubeEnv('sonarqube') {
                    sh 'mvn sonar:sonar'
                }
            }
        }
        stage('Build & Test') {
            steps {
                sh 'mvn clean package'
            }
        }
        stage('Build Image') {
            steps {
                container('docker') {
                    sh 'docker build -t your-app:${BUILD_NUMBER} .'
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

## 📚 文档

- **[部署指南](docs/deployment-guide.md)**: 详细的部署和配置说明
- **[故障排查](docs/troubleshooting-guide.md)**: 常见问题和解决方案
- **[架构设计](output/devops-architecture-design.lark.md)**: 完整的架构设计文档

## 🔧 故障排查

### 常见问题

1. **Pod无法启动**
   ```bash
   kubectl describe pod <pod-name> -n <namespace>
   kubectl logs <pod-name> -n <namespace>
   ```

2. **服务无法访问**
   ```bash
   kubectl get ingress --all-namespaces
   kubectl port-forward service/<service-name> <port>:<port> -n <namespace>
   ```

3. **资源不足**
   ```bash
   kubectl top nodes
   kubectl describe nodes
   ```

4. **存储问题**
   ```bash
   kubectl get pvc --all-namespaces
   kubectl describe pv <pv-name>
   ```

### 快速恢复

```bash
# 重启组件
./scripts/manage-components.sh restart <component>

# 清理重建
./scripts/deploy.sh cleanup
./scripts/deploy.sh deploy

# 检查状态
./scripts/deploy.sh status
```

## 🔄 备份和恢复

### 自动备份

```bash
# 配置备份
kubectl create cronjob backup-gitlab \
  --image=postgres:15 \
  --schedule="0 2 * * *" \
  -- pg_dump -h postgresql-service -U postgres gitlab

# 数据备份
kubectl exec -it <postgres-pod> -n devops-gitlab -- \
  pg_dump -U postgres gitlab > backup-$(date +%Y%m%d).sql
```

### 恢复操作

```bash
# 恢复数据库
kubectl exec -it <postgres-pod> -n devops-gitlab -- \
  psql -U postgres -d gitlab < backup.sql

# 恢复配置
kubectl apply -f backup-configs/
```

## 📈 性能优化

### 资源优化

- **HPA**: 自动水平扩容
- **VPA**: 垂直Pod自动扩容
- **Resource Quotas**: 资源配额管理
- **Limit Ranges**: 资源限制范围

### 存储优化

- **SSD存储**: 高性能存储类
- **数据压缩**: 减少存储占用
- **清理策略**: 自动清理旧数据
- **备份压缩**: 压缩备份文件

### 网络优化

- **CDN**: 静态资源加速
- **缓存**: Redis缓存策略
- **连接池**: 数据库连接优化
- **负载均衡**: 流量分发优化

## 🤝 贡献指南

1. **Fork项目** → 创建个人分支
2. **功能开发** → 在feature分支开发
3. **测试验证** → 确保所有测试通过
4. **提交PR** → 详细描述变更内容
5. **代码审查** → 等待审查和合并

### 开发规范

- 遵循Kubernetes最佳实践
- 使用语义化版本控制
- 编写完整的测试用例
- 更新相关文档

## 📄 许可证

本项目采用 [MIT License](LICENSE) 开源协议。

## 🙋‍♂️ 支持

### 获取帮助

- **文档**: 查看[部署指南](docs/deployment-guide.md)和[故障排查](docs/troubleshooting-guide.md)
- **Issues**: 提交问题到GitHub Issues
- **讨论**: 参与GitHub Discussions
- **社区**: 加入技术交流群

### 联系方式

- **邮箱**: devops-support@example.com
- **微信群**: 扫码加入技术交流群
- **钉钉群**: 企业技术支持群

---

## 🌟 致谢

感谢以下开源项目的支持：

- [Kubernetes](https://kubernetes.io/) - 容器编排平台
- [GitLab](https://gitlab.com/) - DevOps平台
- [Jenkins](https://jenkins.io/) - 持续集成工具
- [SonarQube](https://sonarqube.org/) - 代码质量平台
- [ArgoCD](https://argoproj.github.io/cd/) - GitOps部署工具
- [Prometheus](https://prometheus.io/) - 监控系统
- [Grafana](https://grafana.com/) - 可视化平台

---

**🚀 开始您的DevOps之旅吧！**

如果这个项目对您有帮助，请给我们一个 ⭐ Star！
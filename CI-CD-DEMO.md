# DevOps K8s 项目 - 完整CI/CD演示指南

## 🎯 项目概述

本项目展示了一个完整的DevOps CI/CD流水线，集成了以下组件：

- **GitLab**: 代码仓库和版本控制
- **Jenkins**: 持续集成和持续部署
- **SonarQube**: 代码质量分析
- **ArgoCD**: GitOps部署管理
- **Prometheus**: 监控和指标收集
- **Grafana**: 可视化监控仪表板
- **Kubernetes**: 容器编排平台

## 🏗️ 架构图

```
┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│   GitLab    │───▶│   Jenkins   │───▶│  SonarQube  │
│  (代码仓库)  │    │  (CI/CD)    │    │  (代码质量)  │
└─────────────┘    └─────────────┘    └─────────────┘
       │                   │                   │
       │                   ▼                   │
       │            ┌─────────────┐            │
       │            │  Docker     │            │
       │            │  Registry   │            │
       │            └─────────────┘            │
       │                   │                   │
       ▼                   ▼                   ▼
┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│   ArgoCD    │───▶│ Kubernetes  │◀───│ Prometheus  │
│  (GitOps)   │    │  Cluster    │    │  (监控)     │
└─────────────┘    └─────────────┘    └─────────────┘
                          │                   │
                          ▼                   ▼
                   ┌─────────────┐    ┌─────────────┐
                   │ Sample App  │    │   Grafana   │
                   │  (应用)     │    │  (可视化)   │
                   └─────────────┘    └─────────────┘
```

## 🚀 快速开始

### 1. 服务访问地址

| 服务 | 本地访问地址 | 用户名 | 密码 | 状态 |
|------|-------------|--------|------|------|
| GitLab | http://localhost:8083 | root | admin | 🟡 启动中 |
| Jenkins | http://localhost:8082 | admin | admin | 🟢 运行中 |
| SonarQube | http://localhost:9001 | admin | admin | 🟢 运行中 |
| ArgoCD | http://localhost:8080 | admin | [见下方获取] | 🟢 运行中 |
| Grafana | http://localhost:3001 | admin | admin | 🟢 运行中 |
| Prometheus | http://localhost:9091 | - | - | 🟢 运行中 |

### 2. 获取ArgoCD密码

```bash
kubectl get secret argocd-initial-admin-secret -n devops-argocd -o jsonpath='{.data.password}' | base64 -d
```

### 3. 检查所有服务状态

```bash
# 检查所有namespace的pod状态
kubectl get pods --all-namespaces

# 检查端口转发状态
ps aux | grep "kubectl port-forward"
```

## 📋 CI/CD流程演示

### 阶段1: 代码开发和提交

1. **克隆示例应用代码**
   ```bash
   cd sample-app
   ls -la
   ```

2. **查看Java应用结构**
   ```
   sample-app/
   ├── src/
   │   ├── main/java/com/devops/sampleapp/
   │   │   ├── SampleApplication.java      # Spring Boot主类
   │   │   ├── controller/
   │   │   │   ├── HealthController.java   # 健康检查控制器
   │   │   │   └── CalculatorController.java # 计算器API控制器
   │   │   └── service/
   │   │       └── CalculatorService.java  # 业务逻辑服务
   │   ├── main/resources/
   │   │   └── application.yml            # Spring Boot配置
   │   └── test/java/com/devops/sampleapp/
   │       ├── SampleApplicationTests.java # 应用测试
   │       ├── controller/
   │       │   └── HealthControllerTest.java # 控制器测试
   │       └── service/
   │           └── CalculatorServiceTest.java # 服务测试
   ├── k8s/
   │   └── deployment.yaml # Kubernetes部署配置
   ├── argocd/
   │   └── application.yaml # ArgoCD应用配置
   ├── monitoring/
   │   ├── servicemonitor.yaml # 监控配置
   │   └── grafana-dashboard.json # Grafana仪表板
   ├── pom.xml            # Maven依赖配置
   ├── Dockerfile         # 容器镜像构建
   ├── Jenkinsfile        # Jenkins流水线
   └── sonar-project.properties # SonarQube配置
   ```

3. **本地测试Java应用**
   ```bash
   cd sample-app
   mvn clean compile
   mvn test
   mvn spring-boot:run
   ```

### 阶段2: Jenkins CI流水线

1. **访问Jenkins**: http://localhost:8082
   - 用户名: `admin`
   - 密码: `admin`

2. **创建流水线任务**
   ```bash
   # 应用Jenkins配置
   kubectl apply -f jenkins/jenkins-config.yaml
   ```

3. **Java流水线步骤说明**:
   - ✅ **代码检出**: 从GitLab拉取最新代码
   - ✅ **编译构建**: 运行 `mvn clean compile` 编译Java代码
   - ✅ **单元测试**: 运行 `mvn test` 执行JUnit测试并生成JaCoCo覆盖率报告
   - ✅ **SonarQube分析**: 使用Maven SonarQube插件进行Java代码质量检查
   - ✅ **质量门检查**: 等待SonarQube质量门结果
   - ✅ **构建Docker镜像**: 多阶段构建Java应用镜像并推送到镜像仓库
   - ✅ **安全扫描**: 使用Trivy扫描Java容器安全漏洞
   - ✅ **更新部署清单**: 更新Kubernetes部署文件

### 阶段3: SonarQube代码质量分析

1. **访问SonarQube**: http://localhost:9001
   - 用户名: `admin`
   - 密码: `admin`

2. **查看分析结果**:
   - 代码覆盖率
   - 代码重复率
   - 安全漏洞
   - 代码异味
   - 技术债务

3. **质量门配置**:
   - 覆盖率 > 80%
   - 重复率 < 3%
   - 安全漏洞 = 0
   - 可靠性评级 = A

### 阶段4: ArgoCD GitOps部署

1. **访问ArgoCD**: http://localhost:8080
   - 用户名: `admin`
   - 密码: [使用上面的命令获取]

2. **查看应用状态**:
   ```bash
   # 查看ArgoCD应用
   kubectl get applications -n devops-argocd
   
   # 查看应用详情
   kubectl describe application sample-app -n devops-argocd
   ```

3. **GitOps工作流程**:
   - Jenkins更新Kubernetes清单文件
   - ArgoCD检测到Git仓库变更
   - 自动同步到Kubernetes集群
   - 应用健康检查和回滚机制

### 阶段5: 应用部署和监控

1. **查看应用部署状态**:
   ```bash
   # 查看应用pod
   kubectl get pods -n devops-sample
   
   # 查看应用服务
   kubectl get svc -n devops-sample
   
   # 查看应用日志
   kubectl logs -f deployment/sample-app -n devops-sample
   ```

2. **访问Java应用**:
   ```bash
   # 端口转发到本地
   kubectl port-forward svc/sample-app-service 8080:80 -n devops-sample
   
   # 访问应用
   curl http://localhost:8080
   curl http://localhost:8080/actuator/health
   curl http://localhost:8080/actuator/metrics
   curl http://localhost:8080/actuator/info
   
   # 测试计算器API
   curl "http://localhost:8080/api/calculator/add?a=10&b=5"
   curl "http://localhost:8080/api/calculator/factorial?n=5"
   curl "http://localhost:8080/api/calculator/isPrime?n=17"
   ```

### 阶段6: Prometheus监控

1. **访问Prometheus**: http://localhost:9091

2. **查看Java应用指标**:
   - `up{job="sample-app-service"}` - 应用状态
   - `http_server_requests_seconds_count` - HTTP请求总数
   - `http_server_requests_seconds_sum` - 请求响应时间总和
   - `jvm_memory_used_bytes` - JVM内存使用量
   - `jvm_gc_pause_seconds` - GC暂停时间
   - `tomcat_sessions_active_current` - 活跃会话数
   - `process_cpu_usage` - CPU使用率

3. **配置告警规则**:
   - 应用不可用告警
   - 高内存使用告警
   - 高响应时间告警
   - 高错误率告警

### 阶段7: Grafana可视化

1. **访问Grafana**: http://localhost:3001
   - 用户名: `admin`
   - 密码: `admin`

2. **导入仪表板**:
   ```bash
   # 导入示例应用仪表板
   curl -X POST http://admin:admin@localhost:3001/api/dashboards/db \
     -H "Content-Type: application/json" \
     -d @sample-app/monitoring/grafana-dashboard.json
   ```

3. **监控指标**:
   - 应用状态和可用性
   - 请求速率(RPS)
   - 响应时间分布
   - 错误率统计
   - 资源使用情况

## 🔄 完整演示流程

### 步骤1: 准备环境

```bash
# 确保所有服务正在运行
kubectl get pods --all-namespaces

# 检查端口转发
ps aux | grep "kubectl port-forward"
```

### 步骤2: 模拟Java代码变更

```bash
# 修改应用版本（在pom.xml中）
sed -i 's/<version>1.0.0<\/version>/<version>1.0.1<\/version>/g' sample-app/pom.xml

# 或者修改application.yml中的版本信息
sed -i 's/version: "1.0.0"/version: "1.0.1"/g' sample-app/src/main/resources/application.yml

# 提交变更（当GitLab可用时）
git add sample-app/pom.xml sample-app/src/main/resources/application.yml
git commit -m "🚀 Bump Java application version to 1.0.1"
git push origin main
```

### 步骤3: 观察CI/CD流程

1. **Jenkins**: 观察流水线自动触发和执行
2. **SonarQube**: 查看代码质量分析结果
3. **ArgoCD**: 观察应用自动部署过程
4. **Kubernetes**: 查看新版本pod的滚动更新
5. **Prometheus**: 监控部署过程中的指标变化
6. **Grafana**: 观察可视化仪表板的实时更新

### 步骤4: 验证Java应用部署结果

```bash
# 检查新版本是否部署成功
kubectl get pods -n devops-sample -o wide

# 验证Java应用版本和信息
curl http://localhost:8080/actuator/info

# 检查应用健康状态
curl http://localhost:8080/actuator/health

# 测试业务功能
curl "http://localhost:8080/api/calculator/add?a=15&b=25"
curl "http://localhost:8080/api/calculator/factorial?n=6"

# 查看应用指标
curl http://localhost:8080/actuator/metrics
```

## 🛠️ 故障排除

### 常见问题

1. **GitLab启动缓慢**
   ```bash
   # 查看GitLab pod状态
   kubectl describe pod -n devops-gitlab -l app=gitlab
   
   # 查看GitLab日志
   kubectl logs -f -n devops-gitlab -l app=gitlab
   ```

2. **Jenkins流水线失败**
   ```bash
   # 检查Jenkins pod日志
   kubectl logs -f -n devops-jenkins -l app=jenkins
   
   # 检查Jenkins配置
   kubectl get configmap -n devops-jenkins
   ```

3. **ArgoCD同步失败**
   ```bash
   # 查看ArgoCD应用状态
   kubectl get applications -n devops-argocd
   
   # 查看同步详情
   kubectl describe application sample-app -n devops-argocd
   ```

4. **监控数据缺失**
   ```bash
   # 检查Prometheus配置
   kubectl get configmap -n devops-monitoring
   
   # 验证服务发现
   curl http://localhost:9091/api/v1/targets
   ```

### 重启服务

```bash
# 重启Jenkins
kubectl rollout restart deployment jenkins -n devops-jenkins

# 重启ArgoCD
kubectl rollout restart deployment argocd-server -n devops-argocd

# 重启Prometheus
kubectl rollout restart deployment prometheus -n devops-monitoring

# 重启Grafana
kubectl rollout restart deployment grafana -n devops-monitoring
```

## 📊 性能指标

### 流水线性能

- **代码检出**: ~30秒
- **依赖安装**: ~60秒
- **单元测试**: ~30秒
- **SonarQube分析**: ~120秒
- **Docker构建**: ~180秒
- **部署更新**: ~60秒
- **总耗时**: ~8-10分钟

### 资源使用

| 组件 | CPU请求 | 内存请求 | CPU限制 | 内存限制 |
|------|---------|----------|---------|----------|
| GitLab | 1000m | 2Gi | 2000m | 4Gi |
| Jenkins | 500m | 1Gi | 1000m | 2Gi |
| SonarQube | 500m | 1Gi | 1000m | 2Gi |
| ArgoCD | 250m | 512Mi | 500m | 1Gi |
| Prometheus | 200m | 512Mi | 500m | 1Gi |
| Grafana | 100m | 256Mi | 200m | 512Mi |

## 🎉 总结

本项目成功演示了一个完整的DevOps CI/CD流水线，包括：

✅ **代码管理**: GitLab提供版本控制和协作
✅ **持续集成**: Jenkins自动化构建、测试和部署
✅ **代码质量**: SonarQube确保代码质量和安全性
✅ **GitOps部署**: ArgoCD实现声明式部署管理
✅ **监控告警**: Prometheus和Grafana提供全面监控
✅ **容器化**: Docker和Kubernetes提供现代化部署

这个完整的DevOps平台展示了现代软件开发和运维的最佳实践，为团队提供了高效、可靠、可扩展的CI/CD解决方案。

## 📚 扩展阅读

- [Jenkins Pipeline文档](https://www.jenkins.io/doc/book/pipeline/)
- [ArgoCD用户指南](https://argo-cd.readthedocs.io/en/stable/)
- [SonarQube质量门](https://docs.sonarqube.org/latest/user-guide/quality-gates/)
- [Prometheus监控指南](https://prometheus.io/docs/guides/)
- [Grafana仪表板](https://grafana.com/docs/grafana/latest/dashboards/)
- [Kubernetes最佳实践](https://kubernetes.io/docs/concepts/)
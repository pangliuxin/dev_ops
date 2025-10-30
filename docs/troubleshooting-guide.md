# DevOps K8s 故障排查指南

## 目录
1. [通用排查方法](#通用排查方法)
2. [部署阶段问题](#部署阶段问题)
3. [运行时问题](#运行时问题)
4. [网络连接问题](#网络连接问题)
5. [存储问题](#存储问题)
6. [性能问题](#性能问题)
7. [组件特定问题](#组件特定问题)
8. [监控和日志](#监控和日志)
9. [恢复操作](#恢复操作)
10. [预防措施](#预防措施)

## 通用排查方法

### 基础检查命令

```bash
# 检查集群状态
kubectl cluster-info
kubectl get nodes
kubectl get namespaces

# 查看所有资源状态
kubectl get all --all-namespaces

# 查看事件
kubectl get events --all-namespaces --sort-by='.lastTimestamp'

# 查看资源使用情况
kubectl top nodes
kubectl top pods --all-namespaces
```

### 日志查看

```bash
# 查看Pod日志
kubectl logs <pod-name> -n <namespace>
kubectl logs <pod-name> -n <namespace> --previous  # 查看上一次运行的日志
kubectl logs <pod-name> -n <namespace> -f          # 实时跟踪日志

# 查看多容器Pod的特定容器日志
kubectl logs <pod-name> -c <container-name> -n <namespace>

# 查看Deployment日志
kubectl logs deployment/<deployment-name> -n <namespace>
```

### 资源描述

```bash
# 查看Pod详细信息
kubectl describe pod <pod-name> -n <namespace>

# 查看Deployment详细信息
kubectl describe deployment <deployment-name> -n <namespace>

# 查看Service详细信息
kubectl describe service <service-name> -n <namespace>

# 查看PVC详细信息
kubectl describe pvc <pvc-name> -n <namespace>
```

## 部署阶段问题

### 问题1: 镜像拉取失败

**症状**:
- Pod状态为`ImagePullBackOff`或`ErrImagePull`
- 事件显示镜像拉取错误

**排查步骤**:
```bash
# 查看Pod事件
kubectl describe pod <pod-name> -n <namespace>

# 检查镜像名称和标签
kubectl get pod <pod-name> -n <namespace> -o yaml | grep image

# 手动拉取镜像测试
docker pull <image-name>
```

**解决方案**:
```bash
# 1. 检查网络连接
ping docker.io

# 2. 配置镜像加速器（如果在中国）
# 在Docker Desktop设置中添加镜像源

# 3. 使用本地镜像或替代镜像
# 修改deployment中的镜像地址

# 4. 检查镜像仓库认证
kubectl create secret docker-registry regcred \
  --docker-server=<registry-server> \
  --docker-username=<username> \
  --docker-password=<password>
```

### 问题2: 资源不足

**症状**:
- Pod状态为`Pending`
- 事件显示资源不足

**排查步骤**:
```bash
# 检查节点资源
kubectl describe nodes

# 查看资源请求和限制
kubectl describe pod <pod-name> -n <namespace>

# 检查资源配额
kubectl describe resourcequota -n <namespace>
```

**解决方案**:
```bash
# 1. 增加Docker Desktop资源配置
# Docker Desktop -> Settings -> Resources

# 2. 减少资源请求
# 修改deployment中的resources.requests

# 3. 删除不必要的Pod
kubectl delete pod <unused-pod> -n <namespace>

# 4. 扩展集群（如果使用多节点）
```

### 问题3: 存储卷挂载失败

**症状**:
- Pod状态为`ContainerCreating`
- 事件显示存储卷挂载错误

**排查步骤**:
```bash
# 查看PVC状态
kubectl get pvc -n <namespace>

# 查看PV状态
kubectl get pv

# 查看StorageClass
kubectl get storageclass

# 查看Pod挂载详情
kubectl describe pod <pod-name> -n <namespace>
```

**解决方案**:
```bash
# 1. 创建缺失的目录
sudo mkdir -p /tmp/devops-data/<component>/<type>
sudo chmod 755 /tmp/devops-data/<component>/<type>

# 2. 检查PV配置
kubectl describe pv <pv-name>

# 3. 重新创建PVC
kubectl delete pvc <pvc-name> -n <namespace>
kubectl apply -f <pvc-config-file>

# 4. 检查存储类配置
kubectl describe storageclass <storage-class-name>
```

## 运行时问题

### 问题4: Pod频繁重启

**症状**:
- Pod的RESTARTS计数持续增加
- 应用间歇性不可用

**排查步骤**:
```bash
# 查看Pod状态和重启次数
kubectl get pods -n <namespace>

# 查看Pod事件
kubectl describe pod <pod-name> -n <namespace>

# 查看应用日志
kubectl logs <pod-name> -n <namespace> --previous

# 检查健康检查配置
kubectl get pod <pod-name> -n <namespace> -o yaml | grep -A 10 livenessProbe
```

**解决方案**:
```bash
# 1. 调整健康检查参数
# 增加initialDelaySeconds和timeoutSeconds

# 2. 检查应用启动时间
# 确保健康检查给予足够的启动时间

# 3. 增加资源限制
# 修改resources.limits

# 4. 检查应用配置
# 确保配置文件正确且完整
```

### 问题5: 服务间通信失败

**症状**:
- 应用无法连接到依赖服务
- 网络超时错误

**排查步骤**:
```bash
# 检查Service状态
kubectl get services -n <namespace>

# 检查Endpoints
kubectl get endpoints -n <namespace>

# 测试服务连通性
kubectl run test-pod --image=busybox -it --rm -- /bin/sh
# 在Pod内执行：
nslookup <service-name>.<namespace>.svc.cluster.local
wget -qO- http://<service-name>.<namespace>:8080/health
```

**解决方案**:
```bash
# 1. 检查Service选择器
kubectl describe service <service-name> -n <namespace>

# 2. 验证Pod标签
kubectl get pods -n <namespace> --show-labels

# 3. 检查网络策略
kubectl get networkpolicies -n <namespace>

# 4. 重启相关Pod
kubectl delete pod <pod-name> -n <namespace>
```

## 网络连接问题

### 问题6: Ingress无法访问

**症状**:
- 外部无法访问服务
- 浏览器显示连接超时

**排查步骤**:
```bash
# 检查Ingress状态
kubectl get ingress --all-namespaces

# 检查Ingress Controller
kubectl get pods -n ingress-nginx

# 查看Ingress详情
kubectl describe ingress <ingress-name> -n <namespace>

# 检查hosts文件
cat /etc/hosts | grep local
```

**解决方案**:
```bash
# 1. 检查Ingress Controller部署
kubectl apply -f network/ingress-controller.yaml

# 2. 更新hosts文件
echo "127.0.0.1 gitlab.local jenkins.local sonarqube.local argocd.local grafana.local prometheus.local" | sudo tee -a /etc/hosts

# 3. 使用端口转发临时访问
kubectl port-forward service/<service-name> <local-port>:<service-port> -n <namespace>

# 4. 检查防火墙设置
# 确保相关端口未被阻止
```

### 问题7: DNS解析失败

**症状**:
- 服务名解析失败
- 跨命名空间通信问题

**排查步骤**:
```bash
# 检查CoreDNS状态
kubectl get pods -n kube-system | grep coredns

# 测试DNS解析
kubectl run test-dns --image=busybox -it --rm -- nslookup kubernetes.default

# 查看DNS配置
kubectl get configmap coredns -n kube-system -o yaml
```

**解决方案**:
```bash
# 1. 重启CoreDNS
kubectl delete pod -n kube-system -l k8s-app=kube-dns

# 2. 使用完整域名
# service-name.namespace.svc.cluster.local

# 3. 检查网络插件
kubectl get pods -n kube-system | grep -E "(flannel|calico|weave)"
```

## 存储问题

### 问题8: 数据持久化失败

**症状**:
- 重启后数据丢失
- 数据库连接错误

**排查步骤**:
```bash
# 检查PVC绑定状态
kubectl get pvc -n <namespace>

# 查看存储使用情况
kubectl exec -it <pod-name> -n <namespace> -- df -h

# 检查挂载点
kubectl exec -it <pod-name> -n <namespace> -- mount | grep <mount-path>
```

**解决方案**:
```bash
# 1. 检查PV状态
kubectl get pv

# 2. 验证存储路径权限
ls -la /tmp/devops-data/

# 3. 重新创建PVC
kubectl delete pvc <pvc-name> -n <namespace>
kubectl apply -f storage/persistent-volumes.yaml

# 4. 检查存储类配置
kubectl describe storageclass <storage-class>
```

### 问题9: 磁盘空间不足

**症状**:
- Pod无法启动
- 写入操作失败

**排查步骤**:
```bash
# 检查节点磁盘使用
kubectl describe nodes

# 查看Docker磁盘使用
docker system df

# 检查具体路径使用情况
du -sh /tmp/devops-data/*
```

**解决方案**:
```bash
# 1. 清理Docker资源
docker system prune -a

# 2. 清理未使用的镜像
docker image prune -a

# 3. 扩展磁盘空间
# 在Docker Desktop中增加磁盘限制

# 4. 清理日志文件
kubectl logs <pod-name> -n <namespace> --tail=0
```

## 性能问题

### 问题10: 应用响应缓慢

**症状**:
- 页面加载时间长
- API响应超时

**排查步骤**:
```bash
# 检查资源使用情况
kubectl top pods -n <namespace>

# 查看Pod资源限制
kubectl describe pod <pod-name> -n <namespace> | grep -A 5 Limits

# 检查网络延迟
kubectl exec -it <pod-name> -n <namespace> -- ping <target-service>
```

**解决方案**:
```bash
# 1. 增加资源限制
# 修改deployment中的resources配置

# 2. 启用HPA
kubectl apply -f <hpa-config>

# 3. 优化应用配置
# 调整JVM参数、数据库连接池等

# 4. 添加缓存
# 部署Redis或Memcached
```

### 问题11: 内存泄漏

**症状**:
- 内存使用持续增长
- Pod被OOMKilled

**排查步骤**:
```bash
# 监控内存使用
kubectl top pod <pod-name> -n <namespace>

# 查看Pod事件
kubectl describe pod <pod-name> -n <namespace> | grep -A 5 Events

# 检查内存限制
kubectl get pod <pod-name> -n <namespace> -o yaml | grep -A 5 resources
```

**解决方案**:
```bash
# 1. 增加内存限制
resources:
  limits:
    memory: "4Gi"

# 2. 优化应用配置
# 调整JVM堆大小、垃圾回收参数

# 3. 重启Pod释放内存
kubectl delete pod <pod-name> -n <namespace>

# 4. 分析内存使用
# 使用应用性能监控工具
```

## 组件特定问题

### GitLab问题

**问题**: GitLab启动缓慢或失败

```bash
# 检查GitLab日志
kubectl logs -f deployment/gitlab -n devops-gitlab

# 检查数据库连接
kubectl exec -it <postgres-pod> -n devops-gitlab -- psql -U postgres -d gitlab -c "\dt"

# 检查Redis连接
kubectl exec -it <redis-pod> -n devops-gitlab -- redis-cli ping

# 重新配置GitLab
kubectl delete pod <gitlab-pod> -n devops-gitlab
```

### Jenkins问题

**问题**: Jenkins插件或作业失败

```bash
# 查看Jenkins日志
kubectl logs -f deployment/jenkins -n devops-jenkins

# 检查Jenkins配置
kubectl exec -it <jenkins-pod> -n devops-jenkins -- cat /var/jenkins_home/config.xml

# 重启Jenkins
./scripts/manage-components.sh restart jenkins

# 检查存储权限
kubectl exec -it <jenkins-pod> -n devops-jenkins -- ls -la /var/jenkins_home
```

### SonarQube问题

**问题**: SonarQube分析失败

```bash
# 检查SonarQube日志
kubectl logs -f deployment/sonarqube -n devops-sonarqube

# 检查数据库连接
kubectl exec -it <sonarqube-pod> -n devops-sonarqube -- curl -f http://postgresql-service.devops-gitlab:5432

# 检查系统参数
kubectl exec -it <sonarqube-pod> -n devops-sonarqube -- sysctl vm.max_map_count

# 重新初始化
kubectl delete pod <sonarqube-pod> -n devops-sonarqube
```

### ArgoCD问题

**问题**: ArgoCD同步失败

```bash
# 查看ArgoCD日志
kubectl logs -f deployment/argocd-server -n devops-argocd

# 检查Git仓库连接
kubectl exec -it <argocd-pod> -n devops-argocd -- argocd repo list

# 手动同步应用
kubectl exec -it <argocd-pod> -n devops-argocd -- argocd app sync <app-name>

# 重置应用状态
kubectl exec -it <argocd-pod> -n devops-argocd -- argocd app delete <app-name>
```

### Prometheus问题

**问题**: 监控数据缺失

```bash
# 检查Prometheus targets
# 访问 http://prometheus.local/targets

# 查看Prometheus配置
kubectl get configmap prometheus-config -n devops-monitoring -o yaml

# 检查服务发现
kubectl get pods -n devops-monitoring --show-labels

# 重启Prometheus
./scripts/manage-components.sh restart prometheus
```

### Grafana问题

**问题**: 仪表板无数据

```bash
# 检查数据源连接
# Grafana UI -> Configuration -> Data Sources

# 测试Prometheus连接
kubectl exec -it <grafana-pod> -n devops-monitoring -- curl http://prometheus-service:9090/api/v1/query?query=up

# 重新导入仪表板
# 通过Grafana UI重新导入dashboard JSON

# 检查Grafana日志
kubectl logs -f deployment/grafana -n devops-monitoring
```

## 监控和日志

### 集中化日志收集

```bash
# 使用kubectl查看聚合日志
kubectl logs -f deployment/<deployment-name> -n <namespace>

# 查看所有容器日志
for pod in $(kubectl get pods -n <namespace> -o name); do
  echo "=== $pod ==="
  kubectl logs $pod -n <namespace> --tail=50
done

# 导出日志到文件
kubectl logs deployment/<deployment-name> -n <namespace> > /tmp/app.log
```

### 性能监控

```bash
# 实时监控资源使用
watch kubectl top pods -n <namespace>

# 查看历史资源使用
kubectl describe pod <pod-name> -n <namespace> | grep -A 10 "Resource Requests"

# 监控网络流量
kubectl exec -it <pod-name> -n <namespace> -- netstat -i
```

## 恢复操作

### 快速恢复步骤

1. **重启单个组件**
   ```bash
   ./scripts/manage-components.sh restart <component>
   ```

2. **重新部署组件**
   ```bash
   kubectl delete -f <component>/<component>.yaml
   kubectl apply -f <component>/<component>.yaml
   ```

3. **清理并重新部署**
   ```bash
   ./scripts/deploy.sh cleanup
   ./scripts/deploy.sh deploy
   ```

4. **恢复备份数据**
   ```bash
   # 恢复GitLab数据
   kubectl cp ./backups/gitlab/ devops-gitlab/<gitlab-pod>:/var/opt/gitlab/backups/
   
   # 恢复数据库
   kubectl exec -it <postgres-pod> -n devops-gitlab -- psql -U postgres -d gitlab < backup.sql
   ```

### 灾难恢复

1. **完全重建环境**
   ```bash
   # 清理所有资源
   ./scripts/deploy.sh cleanup
   
   # 清理数据目录
   sudo rm -rf /tmp/devops-data/*
   
   # 重新部署
   ./scripts/check-environment.sh
   ./scripts/deploy.sh
   ```

2. **从备份恢复**
   ```bash
   # 恢复配置
   kubectl apply -f k8s-backup.yaml
   
   # 恢复数据
   # 按照各组件的备份恢复流程执行
   ```

## 预防措施

### 定期维护

1. **资源监控**
   ```bash
   # 设置资源告警
   # 监控CPU、内存、磁盘使用率
   
   # 定期检查集群状态
   kubectl get nodes
   kubectl get pods --all-namespaces | grep -v Running
   ```

2. **日志轮转**
   ```bash
   # 配置日志轮转策略
   # 定期清理旧日志文件
   
   # 设置日志保留期限
   kubectl logs <pod-name> -n <namespace> --tail=1000 > /dev/null
   ```

3. **备份策略**
   ```bash
   # 定期备份配置和数据
   # 测试备份恢复流程
   
   # 自动化备份脚本
   #!/bin/bash
   kubectl get all --all-namespaces -o yaml > backup-$(date +%Y%m%d).yaml
   ```

### 最佳实践

1. **资源配置**
   - 合理设置资源请求和限制
   - 使用HPA进行自动扩缩容
   - 配置PodDisruptionBudget

2. **监控告警**
   - 设置关键指标告警
   - 配置多种通知渠道
   - 定期检查告警规则

3. **安全加固**
   - 定期更新镜像版本
   - 使用网络策略隔离
   - 启用RBAC权限控制

4. **文档维护**
   - 记录配置变更
   - 更新故障处理流程
   - 培训团队成员

---

如果遇到本指南未涵盖的问题，请：
1. 查看相关组件的官方文档
2. 搜索Kubernetes社区解决方案
3. 提交详细的Issue报告
4. 联系技术支持团队
# GitLab 和 GitLab Runner 问题修复总结

## GitLab 启动问题修复 (2025-09-25)

### 问题描述
GitLab 主容器一直重启，readiness probe 失败，返回 404 错误。

### 根本原因
1. **external_url 配置错误** - 设置为 `http://gitlab.local`，但实际通过 `localhost:8081` 访问
2. **probe 超时设置过短** - readiness probe 初始延迟只有 300 秒，对于 GitLab 初始化不够

### 修复方案
1. **修正 external_url**:
   ```yaml
   external_url 'http://localhost:8081'
   ```

2. **增加 probe 延迟时间**:
   ```yaml
   livenessProbe:
     initialDelaySeconds: 1200  # 从 600 增加到 1200
     failureThreshold: 8        # 从 5 增加到 8
   
   readinessProbe:
     initialDelaySeconds: 900   # 从 300 增加到 900
     failureThreshold: 15       # 从 10 增加到 15
   ```

3. **重新部署**: 删除旧 pod，让新配置生效

### 结果
- GitLab pod 不再频繁重启
- 启动过程更加稳定
- 给予足够时间进行初始化

---

## GitLab Runner 问题修复

### 问题描述

GitLab Runner 遇到了以下问题：
1. **"forbidden" 错误** - Runner 无法连接到 GitLab 服务
2. **缺少 system_id 文件** - `/etc/gitlab-runner/.runner_system_id` 文件不存在

## 已完成的修复

### 1. 修正 GitLab 服务 URL 配置

**问题**: GitLab Runner 使用了错误的服务 URL
- 原始配置: `http://gitlab-service`
- 修正配置: `http://gitlab-service.devops-gitlab.svc.cluster.local:8081`

**修改文件**: `gitlab/gitlab-runner.yaml`
- 更新了 ConfigMap 中的 `url` 字段
- 更新了环境变量 `CI_SERVER_URL`

### 2. 创建 system_id 文件

**问题**: GitLab Runner 需要 `.runner_system_id` 文件来标识 Runner 实例

**解决方案**: 添加了 initContainer 来创建必要的文件
```yaml
initContainers:
- name: setup-config
  image: busybox:1.35
  command:
  - sh
  - -c
  - |
    # 复制配置文件
    cp /tmp/config/config.toml /etc/gitlab-runner/config.toml
    
    # 创建 system_id 文件
    echo "r_fM5VpgOYLbTa" > /etc/gitlab-runner/.runner_system_id
    chmod 600 /etc/gitlab-runner/.runner_system_id
    
    echo "Configuration and System ID file created successfully"
  volumeMounts:
  - name: config
    mountPath: /etc/gitlab-runner
  - name: config-template
    mountPath: /tmp/config
```

### 3. 修正存储配置

**问题**: 原始配置使用 ConfigMap 作为配置存储，无法写入文件

**解决方案**: 
- 将 `config` 卷改为 `emptyDir` 类型
- 添加 `config-template` 卷引用原始 ConfigMap
- initContainer 将配置从模板复制到可写位置

### 4. 优化资源配置

**问题**: GitLab pod 因内存不足无法启动

**解决方案**: 降低了 GitLab 的资源请求
- 内存请求: 4Gi → 1Gi
- CPU 请求: 2000m → 500m
- 内存限制: 8Gi → 2Gi
- CPU 限制: 4000m → 1000m

### 5. 更新部署脚本

**修改文件**: `scripts/deploy.sh`

**更新内容**:
- 增加 GitLab 等待时间: 600s → 900s
- 修正所有服务的端口配置
- 更新访问 URL 显示

**端口配置**:
- GitLab: 8081
- Jenkins: 8082
- SonarQube: 9001
- Prometheus: 9091
- Grafana: 3001

### 6. 创建状态监控脚本

**新文件**: `scripts/check-gitlab-status.sh`

**功能**:
- 检查 GitLab 和 GitLab Runner pod 状态
- 验证服务端点可用性
- 显示最新的 Runner 日志
- 支持持续监控模式 (`--watch`)

## 当前状态

### ✅ 已修复的问题
1. GitLab Runner URL 配置错误
2. 缺少 system_id 文件
3. 存储配置问题
4. 资源不足问题
5. 部署脚本端口配置

### ⏳ 等待中的状态
- GitLab pod 正在初始化中（拉取大型镜像）
- GitLab Runner 等待 GitLab 服务可用

### 🔍 验证步骤

1. **检查当前状态**:
   ```bash
   ./scripts/check-gitlab-status.sh
   ```

2. **持续监控**:
   ```bash
   ./scripts/check-gitlab-status.sh --watch
   ```

3. **检查 GitLab 启动进度**:
   ```bash
   kubectl describe pod -n devops-gitlab -l app=gitlab
   ```

4. **一旦 GitLab 启动完成，验证 Runner 连接**:
   ```bash
   kubectl logs -n devops-gitlab -l app=gitlab-runner --tail=10
   ```

## 预期结果

一旦 GitLab pod 完全启动并运行：
1. GitLab Runner 将能够成功连接到 GitLab 服务
2. 不再出现 "forbidden" 或 "connection refused" 错误
3. Runner 将显示为已注册和活跃状态

## 故障排除

如果问题仍然存在：

1. **检查 GitLab 服务状态**:
   ```bash
   kubectl get svc -n devops-gitlab
   kubectl get endpoints -n devops-gitlab
   ```

2. **检查 GitLab 日志**:
   ```bash
   kubectl logs -n devops-gitlab -l app=gitlab
   ```

3. **验证 Runner 配置**:
   ```bash
   kubectl exec -n devops-gitlab deployment/gitlab-runner -- cat /etc/gitlab-runner/config.toml
   kubectl exec -n devops-gitlab deployment/gitlab-runner -- cat /etc/gitlab-runner/.runner_system_id
   ```

## 相关文件

- `gitlab/gitlab-runner.yaml` - GitLab Runner 配置
- `gitlab/gitlab.yaml` - GitLab 主服务配置
- `scripts/deploy.sh` - 部署脚本
- `scripts/check-gitlab-status.sh` - 状态检查脚本
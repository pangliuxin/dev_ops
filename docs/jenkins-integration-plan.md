# Jenkins 集成测试计划

## 🎯 测试目标
一旦Jenkins完成初始化，立即进行完整的CI/CD集成测试，验证GitLab → Jenkins → ArgoCD的完整流程。

## 📋 当前状态
- ✅ **GitLab**: 已就绪，运行在 http://localhost:8081
- ✅ **ArgoCD**: 已就绪，运行在 http://localhost:8080
- ✅ **Kubernetes**: 集群正常运行
- ⏳ **Jenkins**: 正在初始化中 (Init:1/2)
- ✅ **监控脚本**: 已启动自动监控Jenkins状态

## 🔄 自动化流程
当前运行的 `jenkins-integration-test.sh` 脚本将：
1. 持续监控Jenkins Pod状态
2. 等待Jenkins服务完全可用
3. 自动启动端口转发
4. 执行基础连接测试
5. 提供下一步操作指导

## 📝 Jenkins就绪后的集成测试步骤

### 1. 基础验证 (自动执行)
- [x] Jenkins Web界面可访问性测试
- [x] Jenkins API连接测试
- [x] GitLab服务连接验证

### 2. GitLab项目设置 (手动)
```bash
# 访问GitLab Web界面
open http://localhost:8081

# 登录信息
用户名: root
密码: admin123 (首次登录需要设置)

# 创建项目
项目名: sample-app
可见性: Private
初始化: 不勾选README
```

### 3. Jenkins配置 (手动)
```bash
# 访问Jenkins Web界面
open http://localhost:8082

# 登录信息
用户名: admin
密码: admin

# 验证预配置项目
1. 检查GitLab连接配置
2. 验证凭据设置
3. 确认Kubernetes集成
```

### 4. 代码推送测试
```bash
cd sample-app
git remote set-url origin http://localhost:8081/root/sample-app.git
git push -u origin main
```

### 5. Jenkins Pipeline创建
- 创建新的Pipeline项目
- 配置GitLab webhook
- 设置构建触发器
- 测试手动构建

### 6. 完整CI/CD流程测试
1. **代码提交** → GitLab仓库
2. **Webhook触发** → Jenkins构建
3. **构建流程**:
   - 代码检出
   - Maven编译
   - 单元测试
   - SonarQube代码质量检查
   - Docker镜像构建
   - 镜像推送到Registry
   - 更新Kubernetes部署文件
4. **ArgoCD同步** → 自动部署到Kubernetes

## 🔧 预期配置

### Jenkins Pipeline配置
- **源码管理**: GitLab (http://gitlab-service.devops-gitlab.svc.cluster.local:8081)
- **构建触发器**: GitLab webhook
- **构建环境**: Kubernetes Pod Template
- **构建步骤**: 参考 `sample-app/Jenkinsfile`

### GitLab Webhook配置
```
URL: http://jenkins-service.devops-jenkins.svc.cluster.local:8082/project/sample-app
触发事件: Push events, Merge request events
Secret Token: (Jenkins生成)
```

### ArgoCD应用配置
```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: sample-app
spec:
  source:
    repoURL: http://gitlab-service.devops-gitlab.svc.cluster.local:8081/root/sample-app.git
    path: k8s
    targetRevision: main
  destination:
    server: https://kubernetes.default.svc
    namespace: default
```

## 🚨 故障排除

### Jenkins初始化问题
- 检查网络连接
- 查看插件下载日志
- 验证资源配置

### GitLab连接问题
- 确认服务发现
- 检查网络策略
- 验证凭据配置

### ArgoCD同步问题
- 检查Git仓库访问权限
- 验证Kubernetes RBAC
- 查看同步日志

## 📊 成功指标
- [ ] Jenkins成功启动并可访问
- [ ] GitLab项目创建成功
- [ ] Jenkins Pipeline配置完成
- [ ] 代码推送触发构建
- [ ] 构建流程全部通过
- [ ] ArgoCD自动同步部署
- [ ] 应用在Kubernetes中正常运行

## 🎉 完成标志
当所有测试步骤完成且应用成功部署到Kubernetes集群时，CI/CD集成测试即告完成。

---
*此文档将根据测试进展实时更新*
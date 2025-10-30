# Jenkins手动配置指南

## 1. 创建新的Pipeline任务

1. 访问 http://localhost:8082
2. 点击 "新建任务" 或 "New Item"
3. 输入任务名称: `sample-app-pipeline`
4. 选择 "Pipeline" 类型
5. 点击 "确定" 或 "OK"

## 2. 配置Pipeline

### General设置
- 描述: `Sample App CI/CD Pipeline`
- 勾选 "GitHub project" (如果有的话)

### Build Triggers
- 勾选 "Build when a change is pushed to GitLab"
- GitLab webhook URL: `http://localhost:8082/project/sample-app-pipeline`

### Pipeline设置
- Definition: `Pipeline script from SCM`
- SCM: `Git`
- Repository URL: `http://gitlab-service.devops-gitlab.svc.cluster.local:8081/root/sample-app.git`
  - 如果集群内访问有问题，可以先用: `http://localhost:8081/root/sample-app.git`
- Credentials: 暂时选择 "None" (因为是内部访问)
- Branch Specifier: `*/main`
- Script Path: `Jenkinsfile`

### Additional Behaviours
- 可以添加 "Clean before checkout" 确保干净的构建环境

## 3. 保存配置

点击 "保存" 或 "Save" 完成配置

## 4. 测试构建

1. 点击 "立即构建" 或 "Build Now" 测试流水线
2. 查看构建日志确认配置正确

## 注意事项

- 如果GitLab还未完全启动，可能需要等待
- 确保Jenkinsfile在sample-app项目的根目录
- 后续需要配置GitLab webhook来触发自动构建
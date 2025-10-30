# 完整的CI/CD GitOps流程配置指南

## 🎯 目标流程
```
代码提交 → GitLab → Jenkins CI → Docker镜像构建 → ArgoCD → Kubernetes部署
```

## 📋 前置条件检查

### 1. 服务状态确认
```bash
# 检查所有服务状态
kubectl get pods --all-namespaces | grep -E "(gitlab|jenkins|argocd)"

# 确认端口转发
ps aux | grep "port-forward"
```

### 2. 当前运行的服务
- **GitLab**: http://localhost:8081 (用户名: root, 密码: admin)
- **Jenkins**: http://localhost:8082 (用户名: admin, 密码: admin)
- **ArgoCD**: http://localhost:8080 (用户名: admin, 密码: admin)
- **Grafana**: http://localhost:3000 (用户名: admin, 密码: admin)
- **SonarQube**: http://localhost:9000 (用户名: admin, 密码: admin)

## 🚀 完整配置步骤

### 步骤1: 配置GitLab仓库

1. **访问GitLab**: http://localhost:8081
2. **设置root密码** (首次访问时)
3. **创建新项目**: `sample-app`
4. **推送代码到GitLab**:

```bash
cd /Users/bytedance/Downloads/devops-k8s-project/sample-app

# 初始化Git仓库
git init
git add .
git commit -m "Initial commit: Spring Boot sample app"

# 添加GitLab远程仓库
git remote add origin http://localhost:8081/root/sample-app.git

# 推送代码
git push -u origin main
```

### 步骤2: 配置Jenkins CI流水线

1. **访问Jenkins**: http://localhost:8082
2. **安装必要插件**:
   - GitLab Plugin
   - Docker Pipeline Plugin
   - Kubernetes Plugin

3. **创建新的Pipeline任务**:
   - 任务名称: `sample-app-ci`
   - 类型: Pipeline
   - 源码管理: Git
   - 仓库URL: `http://gitlab-service.devops-gitlab.svc.cluster.local:8081/root/sample-app.git`

4. **配置Jenkinsfile** (已存在于项目中):

```groovy
pipeline {
    agent any
    
    environment {
        DOCKER_REGISTRY = "localhost:5000"
        IMAGE_NAME = "sample-app"
        IMAGE_TAG = "${BUILD_NUMBER}"
    }
    
    stages {
        stage('Checkout') {
            steps {
                git branch: 'main', 
                    url: 'http://gitlab-service.devops-gitlab.svc.cluster.local:8081/root/sample-app.git'
            }
        }
        
        stage('Test') {
            steps {
                sh 'mvn clean test'
            }
        }
        
        stage('SonarQube Analysis') {
            steps {
                sh 'mvn sonar:sonar'
            }
        }
        
        stage('Build') {
            steps {
                sh 'mvn clean package -DskipTests'
            }
        }
        
        stage('Docker Build') {
            steps {
                script {
                    def image = docker.build("${DOCKER_REGISTRY}/${IMAGE_NAME}:${IMAGE_TAG}")
                    docker.withRegistry("http://${DOCKER_REGISTRY}") {
                        image.push()
                        image.push("latest")
                    }
                }
            }
        }
        
        stage('Update Kubernetes Manifests') {
            steps {
                script {
                    // 更新k8s部署文件中的镜像标签
                    sh """
                        sed -i 's|image: .*|image: ${DOCKER_REGISTRY}/${IMAGE_NAME}:${IMAGE_TAG}|' k8s/deployment.yaml
                        git add k8s/deployment.yaml
                        git commit -m "Update image tag to ${IMAGE_TAG}"
                        git push origin main
                    """
                }
            }
        }
    }
    
    post {
        always {
            cleanWs()
        }
    }
}
```

### 步骤3: 配置ArgoCD GitOps

1. **获取ArgoCD密码**:
```bash
kubectl -n devops-argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d
```

2. **访问ArgoCD**: http://localhost:8080

3. **创建Application**:
```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: sample-app
  namespace: devops-argocd
spec:
  project: default
  source:
    repoURL: http://gitlab-service.devops-gitlab.svc.cluster.local:8081/root/sample-app.git
    targetRevision: main
    path: k8s
  destination:
    server: https://kubernetes.default.svc
    namespace: devops-sample
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    syncOptions:
    - CreateNamespace=true
```

### 步骤4: 配置Docker Registry

1. **启动本地Docker Registry**:
```bash
kubectl apply -f - <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: docker-registry
  namespace: devops-tools
spec:
  replicas: 1
  selector:
    matchLabels:
      app: docker-registry
  template:
    metadata:
      labels:
        app: docker-registry
    spec:
      containers:
      - name: registry
        image: registry:2
        ports:
        - containerPort: 5000
        env:
        - name: REGISTRY_STORAGE_FILESYSTEM_ROOTDIRECTORY
          value: /var/lib/registry
        volumeMounts:
        - name: registry-storage
          mountPath: /var/lib/registry
      volumes:
      - name: registry-storage
        emptyDir: {}
---
apiVersion: v1
kind: Service
metadata:
  name: docker-registry-service
  namespace: devops-tools
spec:
  selector:
    app: docker-registry
  ports:
  - port: 5000
    targetPort: 5000
  type: ClusterIP
EOF
```

2. **端口转发Registry**:
```bash
kubectl port-forward -n devops-tools svc/docker-registry-service 5000:5000 &
```

## 🔄 完整流程测试

### 1. 代码修改测试
```bash
# 修改代码
echo "// Updated at $(date)" >> src/main/java/com/devops/sampleapp/SampleAppApplication.java

# 提交到GitLab
git add .
git commit -m "Test CI/CD pipeline"
git push origin main
```

### 2. 监控流程
1. **GitLab**: 查看代码提交
2. **Jenkins**: 观察自动触发的构建
3. **ArgoCD**: 监控自动部署状态
4. **Kubernetes**: 验证新版本部署

### 3. 验证部署
```bash
# 检查应用状态
kubectl get pods -n devops-sample

# 测试应用
curl http://localhost:8085/actuator/health
```

## 🔧 故障排除

### GitLab连接问题
```bash
# 检查GitLab pod状态
kubectl logs -n devops-gitlab -l app=gitlab

# 重启GitLab
kubectl rollout restart deployment gitlab -n devops-gitlab
```

### Jenkins构建失败
```bash
# 检查Jenkins日志
kubectl logs -n devops-jenkins -l app=jenkins

# 验证GitLab连接
kubectl exec -n devops-jenkins -it <jenkins-pod> -- curl http://gitlab-service.devops-gitlab.svc.cluster.local:8081
```

### ArgoCD同步问题
```bash
# 检查ArgoCD应用状态
kubectl get applications -n devops-argocd

# 手动同步
argocd app sync sample-app
```

## 📊 监控和观察

- **Prometheus**: http://localhost:9090 - 监控指标
- **Grafana**: http://localhost:3000 - 可视化仪表板
- **应用健康检查**: http://localhost:8085/actuator/health

## 🎉 成功标志

当您看到以下情况时，说明CI/CD流程配置成功：

1. ✅ 代码推送到GitLab后，Jenkins自动开始构建
2. ✅ Jenkins构建成功后，Docker镜像被推送到Registry
3. ✅ ArgoCD检测到Git仓库变化，自动同步部署
4. ✅ Kubernetes中的应用自动更新到新版本
5. ✅ Grafana显示应用监控数据

这就是完整的GitOps流程：**Git → GitLab → Jenkins → ArgoCD → Kubernetes**
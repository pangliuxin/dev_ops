#!/bin/bash

# DevOps平台本地访问脚本
# 使用kubectl port-forward将Kubernetes服务转发到本地端口

echo "🚀 启动DevOps平台本地访问..."
echo "=================================="

# 检查kubectl是否可用
if ! command -v kubectl &> /dev/null; then
    echo "❌ kubectl未找到，请先安装kubectl"
    exit 1
fi

# 创建日志目录
mkdir -p logs

# 定义服务和端口映射
declare -A services=(
    ["grafana"]="devops-monitoring:grafana-service:3001:3001"
    ["prometheus"]="devops-monitoring:prometheus-service:9091:9091"
    ["sonarqube"]="devops-sonarqube:sonarqube-service:9001:9001"
    ["argocd"]="devops-argocd:argocd-server:443:8080"
    ["jenkins"]="devops-jenkins:jenkins-service:8082:8082"
    ["gitlab"]="devops-gitlab:gitlab-service:8081:8081"
)

# 启动端口转发
pids=()
for service_name in "${!services[@]}"; do
    IFS=':' read -r namespace service_k8s remote_port local_port <<< "${services[$service_name]}"
    
    echo "🔗 启动 $service_name 端口转发: localhost:$local_port -> $service_k8s:$remote_port"
    
    # 检查服务是否存在
    if kubectl get service -n "$namespace" "$service_k8s" &> /dev/null; then
        # 启动端口转发并记录PID
        kubectl port-forward -n "$namespace" "service/$service_k8s" "$local_port:$remote_port" > "logs/$service_name.log" 2>&1 &
        pid=$!
        pids+=($pid)
        echo "   ✅ $service_name 端口转发已启动 (PID: $pid)"
        sleep 1
    else
        echo "   ⚠️  $service_name 服务不存在或未运行"
    fi
done

echo ""
echo "🌐 本地访问地址:"
echo "=================================="
echo "📊 Grafana (监控面板):     http://localhost:3001"
echo "📈 Prometheus (指标收集):  http://localhost:9091"
echo "🔍 SonarQube (代码质量):   http://localhost:9001"
echo "🚀 ArgoCD (GitOps):       https://localhost:8080"
echo "🔧 Jenkins (CI/CD):       http://localhost:8082"
echo "🦊 GitLab (代码仓库):      http://localhost:8081"
echo ""

echo "📝 默认登录信息:"
echo "=================================="
echo "Grafana:   admin / admin"
echo "SonarQube: admin / admin"
echo "ArgoCD:    admin / (需要获取密码)"
echo "Jenkins:   admin / (需要获取密码)"
echo "GitLab:    root / (需要设置密码)"
echo ""

echo "🔑 获取密码命令:"
echo "=================================="
echo "ArgoCD密码:  kubectl -n devops-argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d"
echo "Jenkins密码: kubectl -n devops-jenkins get secret jenkins-secret -o jsonpath='{.data.jenkins-admin-password}' | base64 -d"
echo ""

echo "⚡ 端口转发已启动，按 Ctrl+C 停止所有转发"
echo "📋 进程ID: ${pids[*]}"

# 保存PID到文件
echo "${pids[*]}" > logs/port-forward-pids.txt

# 等待用户中断
trap 'echo ""; echo "🛑 停止所有端口转发..."; kill ${pids[*]} 2>/dev/null; rm -f logs/port-forward-pids.txt; echo "✅ 已停止"; exit 0' INT

# 保持脚本运行
wait
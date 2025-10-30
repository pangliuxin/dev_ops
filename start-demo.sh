#!/bin/bash

# DevOps K8s 项目快速启动脚本
# 作者: DevOps Team
# 版本: 1.0.0

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 日志函数
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# 检查依赖
check_dependencies() {
    log_info "检查依赖..."
    
    if ! command -v kubectl &> /dev/null; then
        log_error "kubectl 未安装，请先安装 kubectl"
        exit 1
    fi
    
    if ! command -v docker &> /dev/null; then
        log_error "docker 未安装，请先安装 Docker"
        exit 1
    fi
    
    log_success "依赖检查完成"
}

# 检查Kubernetes集群
check_cluster() {
    log_info "检查Kubernetes集群连接..."
    
    if ! kubectl cluster-info &> /dev/null; then
        log_error "无法连接到Kubernetes集群，请检查kubeconfig配置"
        exit 1
    fi
    
    log_success "Kubernetes集群连接正常"
}

# 部署所有服务
deploy_services() {
    log_info "开始部署DevOps服务..."
    
    # 部署GitLab
    log_info "部署GitLab..."
    kubectl apply -f gitlab/ -R
    
    # 部署Jenkins
    log_info "部署Jenkins..."
    kubectl apply -f jenkins/ -R
    
    # 部署SonarQube
    log_info "部署SonarQube..."
    kubectl apply -f sonarqube/ -R
    
    # 部署ArgoCD
    log_info "部署ArgoCD..."
    kubectl apply -f argocd/ -R
    
    # 部署监控
    log_info "部署Prometheus和Grafana..."
    kubectl apply -f monitoring/ -R
    
    log_success "所有服务部署完成"
}

# 等待服务就绪
wait_for_services() {
    log_info "等待服务启动..."
    
    # 等待Jenkins
    log_info "等待Jenkins启动..."
    kubectl wait --for=condition=ready pod -l app=jenkins -n devops-jenkins --timeout=300s
    
    # 等待SonarQube
    log_info "等待SonarQube启动..."
    kubectl wait --for=condition=ready pod -l app=sonarqube -n devops-sonarqube --timeout=300s
    
    # 等待ArgoCD
    log_info "等待ArgoCD启动..."
    kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=argocd-server -n devops-argocd --timeout=300s
    
    # 等待Prometheus
    log_info "等待Prometheus启动..."
    kubectl wait --for=condition=ready pod -l app=prometheus -n devops-monitoring --timeout=300s
    
    # 等待Grafana
    log_info "等待Grafana启动..."
    kubectl wait --for=condition=ready pod -l app=grafana -n devops-monitoring --timeout=300s
    
    log_success "所有服务已就绪"
}

# 启动端口转发
start_port_forwarding() {
    log_info "启动端口转发..."
    
    # 停止现有的端口转发
    pkill -f "kubectl port-forward" || true
    sleep 2
    
    # GitLab
    log_info "启动GitLab端口转发 (8083:8081)..."
    kubectl port-forward -n devops-gitlab service/gitlab-service 8083:8081 &
    
    # Jenkins
    log_info "启动Jenkins端口转发 (8082:8082)..."
    kubectl port-forward -n devops-jenkins service/jenkins-service 8082:8082 &
    
    # SonarQube
    log_info "启动SonarQube端口转发 (9001:9001)..."
    kubectl port-forward -n devops-sonarqube service/sonarqube-service 9001:9001 &
    
    # ArgoCD
    log_info "启动ArgoCD端口转发 (8080:80)..."
    kubectl port-forward -n devops-argocd service/argocd-server 8080:80 &
    
    # Grafana
    log_info "启动Grafana端口转发 (3001:3001)..."
    kubectl port-forward -n devops-monitoring service/grafana-service 3001:3001 &
    
    # Prometheus
    log_info "启动Prometheus端口转发 (9091:9091)..."
    kubectl port-forward -n devops-monitoring service/prometheus-service 9091:9091 &
    
    sleep 5
    log_success "端口转发已启动"
}

# 部署示例应用
deploy_sample_app() {
    log_info "部署示例应用..."
    
    # 应用Kubernetes配置
    kubectl apply -f sample-app/k8s/deployment.yaml
    
    # 应用ArgoCD配置
    kubectl apply -f sample-app/argocd/application.yaml
    
    # 应用监控配置
    kubectl apply -f sample-app/monitoring/servicemonitor.yaml
    
    log_success "示例应用部署完成"
}

# 获取访问信息
get_access_info() {
    log_info "获取服务访问信息..."
    
    echo ""
    echo "🎉 DevOps平台部署完成！"
    echo ""
    echo "📋 服务访问地址："
    echo "┌─────────────┬─────────────────────────┬──────────┬─────────────┐"
    echo "│    服务     │        访问地址         │  用户名  │    密码     │"
    echo "├─────────────┼─────────────────────────┼──────────┼─────────────┤"
    echo "│ GitLab      │ http://localhost:8083   │ root     │ admin       │"
echo "│ Jenkins     │ http://localhost:8082   │ admin    │ admin       │"
    echo "│ SonarQube   │ http://localhost:9001   │ admin    │ admin       │"
    echo "│ ArgoCD      │ http://localhost:8080   │ admin    │ [见下方]    │"
    echo "│ Grafana     │ http://localhost:3001   │ admin    │ admin       │"
    echo "│ Prometheus  │ http://localhost:9091   │ -        │ -           │"
    echo "└─────────────┴─────────────────────────┴──────────┴─────────────┘"
    echo ""
    
    # 获取ArgoCD密码
    log_info "获取ArgoCD管理员密码..."
    ARGOCD_PASSWORD=$(kubectl get secret argocd-initial-admin-secret -n devops-argocd -o jsonpath='{.data.password}' 2>/dev/null | base64 -d 2>/dev/null || echo "密码获取失败，请稍后重试")
    echo "🔑 ArgoCD密码: ${ARGOCD_PASSWORD}"
    echo ""
    
    echo "📚 更多信息请查看: CI-CD-DEMO.md"
    echo ""
    echo "🚀 开始您的DevOps之旅！"
}

# 检查服务状态
check_services_status() {
    log_info "检查服务状态..."
    
    echo ""
    echo "📊 服务状态："
    
    # 检查各个服务
    services=(
        "devops-gitlab:gitlab-service:8083"
        "devops-jenkins:jenkins-service:8082"
        "devops-sonarqube:sonarqube-service:9001"
        "devops-argocd:argocd-server:8080"
        "devops-monitoring:grafana-service:3001"
        "devops-monitoring:prometheus-service:9091"
    )
    
    for service in "${services[@]}"; do
        IFS=':' read -r namespace svc_name port <<< "$service"
        service_name=$(echo $svc_name | sed 's/-service//')
        
        if curl -s -o /dev/null -w "%{http_code}" "http://localhost:$port" | grep -q "200\|302"; then
            echo "✅ $service_name: 运行中"
        else
            echo "❌ $service_name: 不可用"
        fi
    done
    echo ""
}

# 主函数
main() {
    echo "🚀 DevOps K8s 项目快速启动"
    echo "================================"
    
    check_dependencies
    check_cluster
    
    case "${1:-deploy}" in
        "deploy")
            deploy_services
            wait_for_services
            start_port_forwarding
            deploy_sample_app
            get_access_info
            ;;
        "start")
            start_port_forwarding
            get_access_info
            ;;
        "status")
            check_services_status
            ;;
        "stop")
            log_info "停止端口转发..."
            pkill -f "kubectl port-forward" || true
            log_success "端口转发已停止"
            ;;
        "clean")
            log_warning "清理所有资源..."
            kubectl delete namespace devops-gitlab devops-jenkins devops-sonarqube devops-argocd devops-monitoring devops-sample --ignore-not-found=true
            pkill -f "kubectl port-forward" || true
            log_success "清理完成"
            ;;
        *)
            echo "用法: $0 [deploy|start|status|stop|clean]"
            echo ""
            echo "命令说明:"
            echo "  deploy  - 部署所有服务并启动端口转发（默认）"
            echo "  start   - 仅启动端口转发"
            echo "  status  - 检查服务状态"
            echo "  stop    - 停止端口转发"
            echo "  clean   - 清理所有资源"
            exit 1
            ;;
    esac
}

# 执行主函数
main "$@"
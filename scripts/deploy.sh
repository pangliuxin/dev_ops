#!/bin/bash

# DevOps K8s One-Click Deployment Script
# 一键部署完整的DevOps解决方案

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m' # No Color

# 配置变量
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
DEPLOYMENT_ORDER=(
    "namespaces"
    "storage" 
    "network"
    "gitlab"
    "jenkins"
    "sonarqube"
    "argocd"
    "prometheus"
    "grafana"
)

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

log_step() {
    echo -e "${PURPLE}[STEP]${NC} $1"
}

# 显示横幅
show_banner() {
    echo "========================================"
    echo "    DevOps K8s 一键部署工具"
    echo "========================================"
    echo "本工具将部署以下组件："
    echo "  • GitLab CE (代码仓库)"
    echo "  • Jenkins (CI/CD)"
    echo "  • SonarQube (代码质量)"
    echo "  • ArgoCD (GitOps部署)"
    echo "  • Prometheus (监控)"
    echo "  • Grafana (可视化)"
    echo "========================================"
    echo ""
}

# 检查前置条件
check_prerequisites() {
    log_step "检查前置条件..."
    
    # 检查kubectl
    if ! command -v kubectl &> /dev/null; then
        log_error "kubectl未安装，请先安装kubectl"
        exit 1
    fi
    
    # 检查集群连接
    if ! kubectl cluster-info &> /dev/null; then
        log_error "无法连接到Kubernetes集群，请检查配置"
        exit 1
    fi
    
    # 检查项目文件
    if [[ ! -d "$PROJECT_ROOT" ]]; then
        log_error "项目目录不存在: $PROJECT_ROOT"
        exit 1
    fi
    
    log_success "前置条件检查通过 ✓"
}

# 等待Pod就绪
wait_for_pods() {
    local namespace=$1
    local timeout=${2:-300}
    
    log_info "等待命名空间 $namespace 中的Pod就绪..."
    
    local start_time=$(date +%s)
    while true; do
        local current_time=$(date +%s)
        local elapsed=$((current_time - start_time))
        
        if [[ $elapsed -gt $timeout ]]; then
            log_error "等待超时 ($timeout 秒)"
            return 1
        fi
        
        # 检查是否有Pod
        if ! kubectl get pods -n "$namespace" &> /dev/null; then
            log_info "命名空间 $namespace 中暂无Pod，继续等待..."
            sleep 5
            continue
        fi
        
        # 获取Pod状态
        local pending_pods=$(kubectl get pods -n "$namespace" --field-selector=status.phase=Pending --no-headers 2>/dev/null | wc -l)
        local running_pods=$(kubectl get pods -n "$namespace" --field-selector=status.phase=Running --no-headers 2>/dev/null | wc -l)
        local failed_pods=$(kubectl get pods -n "$namespace" --field-selector=status.phase=Failed --no-headers 2>/dev/null | wc -l)
        
        if [[ $failed_pods -gt 0 ]]; then
            log_error "发现失败的Pod，请检查日志"
            kubectl get pods -n "$namespace" --field-selector=status.phase=Failed
            return 1
        fi
        
        if [[ $pending_pods -eq 0 ]] && [[ $running_pods -gt 0 ]]; then
            # 检查Pod是否Ready
            local not_ready=$(kubectl get pods -n "$namespace" --no-headers 2>/dev/null | awk '$2 !~ /([0-9]+)\/\1/ {print $1}' | wc -l)
            if [[ $not_ready -eq 0 ]]; then
                log_success "命名空间 $namespace 中所有Pod已就绪 ✓"
                return 0
            fi
        fi
        
        log_info "等待Pod就绪... (已等待 ${elapsed}s)"
        sleep 10
    done
}

# 等待服务可用
wait_for_service() {
    local namespace=$1
    local service=$2
    local port=$3
    local timeout=${4:-120}
    
    log_info "等待服务 $service 在命名空间 $namespace 中可用..."
    
    local start_time=$(date +%s)
    while true; do
        local current_time=$(date +%s)
        local elapsed=$((current_time - start_time))
        
        if [[ $elapsed -gt $timeout ]]; then
            log_error "服务等待超时 ($timeout 秒)"
            return 1
        fi
        
        if kubectl get service "$service" -n "$namespace" &> /dev/null; then
            # 尝试端口转发测试连接
            if timeout 5 kubectl port-forward -n "$namespace" "service/$service" "$port:$port" &> /dev/null & then
                local pf_pid=$!
                sleep 2
                if kill -0 $pf_pid 2>/dev/null; then
                    kill $pf_pid 2>/dev/null
                    log_success "服务 $service 已可用 ✓"
                    return 0
                fi
            fi
        fi
        
        log_info "等待服务可用... (已等待 ${elapsed}s)"
        sleep 5
    done
}

# 部署组件
deploy_component() {
    local component=$1
    log_step "部署组件: $component"
    
    local component_dir="$PROJECT_ROOT/$component"
    if [[ ! -d "$component_dir" ]]; then
        log_error "组件目录不存在: $component_dir"
        return 1
    fi
    
    # 应用所有YAML文件
    for yaml_file in "$component_dir"/*.yaml; do
        if [[ -f "$yaml_file" ]]; then
            log_info "应用配置文件: $(basename "$yaml_file")"
            if kubectl apply -f "$yaml_file"; then
                log_success "应用成功: $(basename "$yaml_file") ✓"
            else
                log_error "应用失败: $(basename "$yaml_file")"
                return 1
            fi
        fi
    done
    
    # 根据组件类型等待就绪
    case $component in
        "namespaces"|"storage"|"network")
            log_info "基础组件部署完成，无需等待Pod"
            ;;
        "gitlab")
            wait_for_pods "devops-gitlab" 900
            wait_for_service "devops-gitlab" "gitlab-service" 8081
            ;;
        "jenkins")
            wait_for_pods "devops-jenkins" 300
            wait_for_service "devops-jenkins" "jenkins-service" 8082
            ;;
        "sonarqube")
            wait_for_pods "devops-sonarqube" 300
            wait_for_service "devops-sonarqube" "sonarqube-service" 9001
            ;;
        "argocd")
            wait_for_pods "devops-argocd" 300
            wait_for_service "devops-argocd" "argocd-server" 443
            ;;
        "prometheus")
            wait_for_pods "devops-monitoring" 300
            wait_for_service "devops-monitoring" "prometheus-service" 9091
            ;;
        "grafana")
            wait_for_pods "devops-monitoring" 300
            wait_for_service "devops-monitoring" "grafana-service" 3001
            ;;
    esac
    
    log_success "组件 $component 部署完成 ✓"
}

# 配置Ingress主机名
setup_hosts() {
    log_step "配置本地主机名解析..."
    
    local hosts_entries=(
        "127.0.0.1 gitlab.local"
        "127.0.0.1 jenkins.local"
        "127.0.0.1 sonarqube.local"
        "127.0.0.1 argocd.local"
        "127.0.0.1 grafana.local"
        "127.0.0.1 prometheus.local"
    )
    
    log_info "需要添加以下条目到 /etc/hosts 文件："
    for entry in "${hosts_entries[@]}"; do
        echo "  $entry"
    done
    
    echo ""
    read -p "是否自动添加到 /etc/hosts？ (y/n): " -n 1 -r
    echo ""
    
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        log_info "添加主机名解析..."
        
        # 备份hosts文件
        sudo cp /etc/hosts /etc/hosts.backup.$(date +%Y%m%d_%H%M%S)
        
        # 添加条目
        for entry in "${hosts_entries[@]}"; do
            if ! grep -q "$entry" /etc/hosts; then
                echo "$entry" | sudo tee -a /etc/hosts > /dev/null
                log_success "添加: $entry ✓"
            else
                log_info "已存在: $entry"
            fi
        done
    else
        log_warning "请手动添加上述条目到 /etc/hosts 文件"
    fi
}

# 显示访问信息
show_access_info() {
    log_step "部署完成！访问信息如下："
    
    echo ""
    echo "========================================"
    echo "           服务访问信息"
    echo "========================================"
    
    cat << EOF
🔧 GitLab CE
   URL: http://gitlab.local:8081
   用户名: root
   密码: admin
   
🚀 Jenkins
   URL: http://jenkins.local:8082
   用户名: admin
   密码: admin
   
🔍 SonarQube
   URL: http://sonarqube.local:9001
   用户名: admin
   密码: admin
   
📦 ArgoCD
   URL: http://argocd.local
   用户名: admin
   密码: admin
   
📊 Grafana
   URL: http://grafana.local:3001
   用户名: admin
   密码: admin
   
📈 Prometheus
   URL: http://prometheus.local:9091
   (无需认证)

========================================"
EOF

    echo ""
    log_info "注意事项："
    echo "  1. 首次访问某些服务可能需要等待几分钟完成初始化"
    echo "  2. 如果服务无法访问，请检查 /etc/hosts 配置"
    echo "  3. 可以使用以下命令检查服务状态："
    echo "     kubectl get pods --all-namespaces"
    echo "  4. 查看服务日志："
    echo "     kubectl logs -f <pod-name> -n <namespace>"
    echo ""
}

# 清理部署
cleanup_deployment() {
    log_step "清理现有部署..."
    
    for component in "${DEPLOYMENT_ORDER[@]}"; do
        local component_dir="$PROJECT_ROOT/$component"
        if [[ -d "$component_dir" ]]; then
            log_info "清理组件: $component"
            for yaml_file in "$component_dir"/*.yaml; do
                if [[ -f "$yaml_file" ]]; then
                    kubectl delete -f "$yaml_file" --ignore-not-found=true &> /dev/null || true
                fi
            done
        fi
    done
    
    log_success "清理完成 ✓"
}

# 主函数
main() {
    local action=${1:-"deploy"}
    
    case $action in
        "deploy")
            show_banner
            check_prerequisites
            
            echo ""
            read -p "是否继续部署？ (y/n): " -n 1 -r
            echo ""
            
            if [[ ! $REPLY =~ ^[Yy]$ ]]; then
                log_info "部署已取消"
                exit 0
            fi
            
            # 开始部署
            log_step "开始部署DevOps平台..."
            
            for component in "${DEPLOYMENT_ORDER[@]}"; do
                deploy_component "$component"
                echo ""
            done
            
            setup_hosts
            show_access_info
            ;;
        "cleanup")
            log_warning "这将删除所有已部署的组件！"
            read -p "确认清理？ (y/n): " -n 1 -r
            echo ""
            
            if [[ $REPLY =~ ^[Yy]$ ]]; then
                cleanup_deployment
            else
                log_info "清理已取消"
            fi
            ;;
        "status")
            log_info "检查部署状态..."
            kubectl get pods --all-namespaces | grep -E "(devops-|ingress-)"
            ;;
        *)
            echo "用法: $0 [deploy|cleanup|status]"
            echo "  deploy  - 部署所有组件 (默认)"
            echo "  cleanup - 清理所有组件"
            echo "  status  - 查看部署状态"
            exit 1
            ;;
    esac
}

# 执行主函数
main "$@"
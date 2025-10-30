#!/bin/bash

# DevOps K8s Component Management Script
# 组件管理工具：启动、停止、重启、扩缩容等操作

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m' # No Color

# 组件配置
declare -A COMPONENTS=(
    ["gitlab"]="devops-gitlab"
    ["jenkins"]="devops-jenkins" 
    ["sonarqube"]="devops-sonarqube"
    ["argocd"]="devops-argocd"
    ["prometheus"]="devops-monitoring"
    ["grafana"]="devops-monitoring"
    ["node-exporter"]="devops-monitoring"
    ["kube-state-metrics"]="devops-monitoring"
)

declare -A DEPLOYMENTS=(
    ["gitlab"]="gitlab"
    ["jenkins"]="jenkins"
    ["sonarqube"]="sonarqube"
    ["argocd"]="argocd-server argocd-application-controller argocd-repo-server"
    ["prometheus"]="prometheus"
    ["grafana"]="grafana"
    ["node-exporter"]="node-exporter"
    ["kube-state-metrics"]="kube-state-metrics"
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

# 显示帮助信息
show_help() {
    cat << EOF
DevOps K8s 组件管理工具

用法: $0 <操作> <组件> [参数]

操作:
  status     - 查看组件状态
  start      - 启动组件
  stop       - 停止组件
  restart    - 重启组件
  scale      - 扩缩容组件
  logs       - 查看组件日志
  describe   - 查看组件详细信息
  exec       - 进入组件容器

组件:
  gitlab     - GitLab CE
  jenkins    - Jenkins
  sonarqube  - SonarQube
  argocd     - ArgoCD
  prometheus - Prometheus
  grafana    - Grafana
  all        - 所有组件

示例:
  $0 status all                    # 查看所有组件状态
  $0 restart gitlab               # 重启GitLab
  $0 scale jenkins 2              # 将Jenkins扩容到2个副本
  $0 logs grafana                 # 查看Grafana日志
  $0 exec gitlab                  # 进入GitLab容器

EOF
}

# 检查组件是否存在
check_component() {
    local component=$1
    
    if [[ "$component" == "all" ]]; then
        return 0
    fi
    
    if [[ ! ${COMPONENTS[$component]+_} ]]; then
        log_error "未知组件: $component"
        log_info "可用组件: ${!COMPONENTS[@]}"
        exit 1
    fi
}

# 获取组件状态
get_component_status() {
    local component=$1
    local namespace=${COMPONENTS[$component]}
    local deployments=${DEPLOYMENTS[$component]}
    
    log_info "组件: $component (命名空间: $namespace)"
    
    for deployment in $deployments; do
        if kubectl get deployment "$deployment" -n "$namespace" &> /dev/null; then
            local status=$(kubectl get deployment "$deployment" -n "$namespace" -o jsonpath='{.status.conditions[?(@.type=="Available")].status}')
            local replicas=$(kubectl get deployment "$deployment" -n "$namespace" -o jsonpath='{.status.replicas}')
            local ready_replicas=$(kubectl get deployment "$deployment" -n "$namespace" -o jsonpath='{.status.readyReplicas}')
            
            if [[ "$status" == "True" ]]; then
                log_success "  $deployment: 运行中 ($ready_replicas/$replicas)"
            else
                log_warning "  $deployment: 异常 ($ready_replicas/$replicas)"
            fi
        else
            log_error "  $deployment: 未找到"
        fi
    done
    
    # 显示Pod状态
    echo "  Pods:"
    kubectl get pods -n "$namespace" --no-headers 2>/dev/null | while read line; do
        local pod_name=$(echo $line | awk '{print $1}')
        local pod_status=$(echo $line | awk '{print $3}')
        local pod_ready=$(echo $line | awk '{print $2}')
        
        if [[ "$pod_status" == "Running" ]]; then
            echo -e "    ${GREEN}✓${NC} $pod_name ($pod_ready) - $pod_status"
        elif [[ "$pod_status" == "Pending" ]]; then
            echo -e "    ${YELLOW}⏳${NC} $pod_name ($pod_ready) - $pod_status"
        else
            echo -e "    ${RED}✗${NC} $pod_name ($pod_ready) - $pod_status"
        fi
    done
}

# 查看所有组件状态
status_all() {
    log_step "查看所有组件状态"
    
    for component in "${!COMPONENTS[@]}"; do
        get_component_status "$component"
        echo ""
    done
    
    # 显示服务状态
    log_info "服务状态:"
    kubectl get services --all-namespaces | grep -E "(gitlab|jenkins|sonar|argocd|prometheus|grafana)" | while read line; do
        echo "  $line"
    done
}

# 启动组件
start_component() {
    local component=$1
    local namespace=${COMPONENTS[$component]}
    local deployments=${DEPLOYMENTS[$component]}
    
    log_step "启动组件: $component"
    
    for deployment in $deployments; do
        log_info "启动部署: $deployment"
        kubectl scale deployment "$deployment" -n "$namespace" --replicas=1
    done
    
    # 等待Pod就绪
    log_info "等待Pod就绪..."
    sleep 10
    
    local max_wait=120
    local wait_time=0
    
    while [[ $wait_time -lt $max_wait ]]; do
        local all_ready=true
        
        for deployment in $deployments; do
            local ready_replicas=$(kubectl get deployment "$deployment" -n "$namespace" -o jsonpath='{.status.readyReplicas}' 2>/dev/null || echo "0")
            local replicas=$(kubectl get deployment "$deployment" -n "$namespace" -o jsonpath='{.status.replicas}' 2>/dev/null || echo "0")
            
            if [[ "$ready_replicas" != "$replicas" ]] || [[ "$replicas" == "0" ]]; then
                all_ready=false
                break
            fi
        done
        
        if [[ "$all_ready" == "true" ]]; then
            log_success "组件 $component 启动成功 ✓"
            return 0
        fi
        
        sleep 5
        wait_time=$((wait_time + 5))
        log_info "等待中... (${wait_time}s/${max_wait}s)"
    done
    
    log_error "组件 $component 启动超时"
    return 1
}

# 停止组件
stop_component() {
    local component=$1
    local namespace=${COMPONENTS[$component]}
    local deployments=${DEPLOYMENTS[$component]}
    
    log_step "停止组件: $component"
    
    for deployment in $deployments; do
        log_info "停止部署: $deployment"
        kubectl scale deployment "$deployment" -n "$namespace" --replicas=0
    done
    
    log_success "组件 $component 已停止 ✓"
}

# 重启组件
restart_component() {
    local component=$1
    
    log_step "重启组件: $component"
    
    stop_component "$component"
    sleep 5
    start_component "$component"
}

# 扩缩容组件
scale_component() {
    local component=$1
    local replicas=$2
    local namespace=${COMPONENTS[$component]}
    local deployments=${DEPLOYMENTS[$component]}
    
    if [[ -z "$replicas" ]] || [[ ! "$replicas" =~ ^[0-9]+$ ]]; then
        log_error "请提供有效的副本数"
        exit 1
    fi
    
    log_step "扩缩容组件: $component 到 $replicas 个副本"
    
    for deployment in $deployments; do
        log_info "扩缩容部署: $deployment"
        kubectl scale deployment "$deployment" -n "$namespace" --replicas="$replicas"
    done
    
    if [[ "$replicas" -gt 0 ]]; then
        log_info "等待Pod就绪..."
        sleep 10
        
        local max_wait=120
        local wait_time=0
        
        while [[ $wait_time -lt $max_wait ]]; do
            local all_ready=true
            
            for deployment in $deployments; do
                local ready_replicas=$(kubectl get deployment "$deployment" -n "$namespace" -o jsonpath='{.status.readyReplicas}' 2>/dev/null || echo "0")
                local current_replicas=$(kubectl get deployment "$deployment" -n "$namespace" -o jsonpath='{.status.replicas}' 2>/dev/null || echo "0")
                
                if [[ "$ready_replicas" != "$current_replicas" ]]; then
                    all_ready=false
                    break
                fi
            done
            
            if [[ "$all_ready" == "true" ]]; then
                log_success "组件 $component 扩缩容成功 ✓"
                return 0
            fi
            
            sleep 5
            wait_time=$((wait_time + 5))
            log_info "等待中... (${wait_time}s/${max_wait}s)"
        done
        
        log_error "组件 $component 扩缩容超时"
        return 1
    else
        log_success "组件 $component 已停止 ✓"
    fi
}

# 查看组件日志
show_logs() {
    local component=$1
    local namespace=${COMPONENTS[$component]}
    local deployments=${DEPLOYMENTS[$component]}
    local lines=${2:-100}
    
    log_step "查看组件日志: $component"
    
    # 获取第一个部署的Pod
    local first_deployment=$(echo $deployments | awk '{print $1}')
    local pod=$(kubectl get pods -n "$namespace" -l app="$first_deployment" -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)
    
    if [[ -n "$pod" ]]; then
        log_info "显示Pod日志: $pod"
        kubectl logs "$pod" -n "$namespace" --tail="$lines" -f
    else
        log_error "未找到运行中的Pod"
        exit 1
    fi
}

# 查看组件详细信息
describe_component() {
    local component=$1
    local namespace=${COMPONENTS[$component]}
    local deployments=${DEPLOYMENTS[$component]}
    
    log_step "查看组件详细信息: $component"
    
    for deployment in $deployments; do
        log_info "部署详细信息: $deployment"
        kubectl describe deployment "$deployment" -n "$namespace"
        echo ""
        
        log_info "Pod详细信息:"
        kubectl get pods -n "$namespace" -l app="$deployment" -o wide
        echo ""
    done
}

# 进入组件容器
exec_component() {
    local component=$1
    local namespace=${COMPONENTS[$component]}
    local deployments=${DEPLOYMENTS[$component]}
    
    log_step "进入组件容器: $component"
    
    # 获取第一个部署的Pod
    local first_deployment=$(echo $deployments | awk '{print $1}')
    local pod=$(kubectl get pods -n "$namespace" -l app="$first_deployment" -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)
    
    if [[ -n "$pod" ]]; then
        log_info "进入Pod: $pod"
        kubectl exec -it "$pod" -n "$namespace" -- /bin/bash || kubectl exec -it "$pod" -n "$namespace" -- /bin/sh
    else
        log_error "未找到运行中的Pod"
        exit 1
    fi
}

# 主函数
main() {
    local action=$1
    local component=$2
    local param=$3
    
    if [[ -z "$action" ]] || [[ -z "$component" ]]; then
        show_help
        exit 1
    fi
    
    # 检查kubectl连接
    if ! kubectl cluster-info &> /dev/null; then
        log_error "无法连接到Kubernetes集群"
        exit 1
    fi
    
    case $action in
        "status")
            if [[ "$component" == "all" ]]; then
                status_all
            else
                check_component "$component"
                get_component_status "$component"
            fi
            ;;
        "start")
            if [[ "$component" == "all" ]]; then
                for comp in "${!COMPONENTS[@]}"; do
                    start_component "$comp"
                    echo ""
                done
            else
                check_component "$component"
                start_component "$component"
            fi
            ;;
        "stop")
            if [[ "$component" == "all" ]]; then
                for comp in "${!COMPONENTS[@]}"; do
                    stop_component "$comp"
                    echo ""
                done
            else
                check_component "$component"
                stop_component "$component"
            fi
            ;;
        "restart")
            if [[ "$component" == "all" ]]; then
                for comp in "${!COMPONENTS[@]}"; do
                    restart_component "$comp"
                    echo ""
                done
            else
                check_component "$component"
                restart_component "$component"
            fi
            ;;
        "scale")
            check_component "$component"
            scale_component "$component" "$param"
            ;;
        "logs")
            check_component "$component"
            show_logs "$component" "$param"
            ;;
        "describe")
            check_component "$component"
            describe_component "$component"
            ;;
        "exec")
            check_component "$component"
            exec_component "$component"
            ;;
        *)
            log_error "未知操作: $action"
            show_help
            exit 1
            ;;
    esac
}

# 执行主函数
main "$@"
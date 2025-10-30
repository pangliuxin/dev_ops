#!/bin/bash

# GitLab状态检查脚本
# 用于监控GitLab和GitLab Runner的状态

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 打印带颜色的消息
print_status() {
    local color=$1
    local message=$2
    echo -e "${color}${message}${NC}"
}

# 检查pod状态
check_pod_status() {
    local namespace=$1
    local pod_name=$2
    
    local status=$(kubectl get pod $pod_name -n $namespace -o jsonpath='{.status.phase}' 2>/dev/null || echo "NotFound")
    local ready=$(kubectl get pod $pod_name -n $namespace -o jsonpath='{.status.containerStatuses[0].ready}' 2>/dev/null || echo "false")
    
    echo "$status:$ready"
}

# 检查服务连通性
check_service_connectivity() {
    local namespace=$1
    local service_name=$2
    local port=$3
    
    kubectl run test-connectivity --image=busybox --rm -i --restart=Never -n $namespace -- \
        sh -c "nc -z $service_name.$namespace.svc.cluster.local $port" 2>/dev/null && echo "Connected" || echo "Failed"
}

# 主检查函数
main() {
    print_status $BLUE "🔍 GitLab 状态检查"
    echo "=================================="
    
    # 检查GitLab pod
    print_status $YELLOW "📋 检查 GitLab Pod 状态..."
    gitlab_pods=$(kubectl get pods -n devops-gitlab -l app=gitlab -o name 2>/dev/null | head -1)
    
    if [ -n "$gitlab_pods" ]; then
        pod_name=$(echo $gitlab_pods | cut -d'/' -f2)
        status_info=$(check_pod_status "devops-gitlab" "$pod_name")
        status=$(echo $status_info | cut -d':' -f1)
        ready=$(echo $status_info | cut -d':' -f2)
        
        case $status in
            "Running")
                if [ "$ready" = "true" ]; then
                    print_status $GREEN "✅ GitLab Pod: $pod_name - 运行中且就绪"
                else
                    print_status $YELLOW "⏳ GitLab Pod: $pod_name - 运行中但未就绪"
                fi
                ;;
            "PodInitializing")
                print_status $YELLOW "⏳ GitLab Pod: $pod_name - 初始化中"
                ;;
            "Pending")
                print_status $RED "❌ GitLab Pod: $pod_name - 等待中"
                ;;
            *)
                print_status $RED "❌ GitLab Pod: $pod_name - 状态: $status"
                ;;
        esac
    else
        print_status $RED "❌ 未找到 GitLab Pod"
    fi
    
    echo ""
    
    # 检查GitLab Runner pods
    print_status $YELLOW "🏃 检查 GitLab Runner Pod 状态..."
    runner_pods=$(kubectl get pods -n devops-gitlab -l app=gitlab-runner -o name 2>/dev/null)
    
    if [ -n "$runner_pods" ]; then
        while IFS= read -r pod; do
            pod_name=$(echo $pod | cut -d'/' -f2)
            status_info=$(check_pod_status "devops-gitlab" "$pod_name")
            status=$(echo $status_info | cut -d':' -f1)
            ready=$(echo $status_info | cut -d':' -f2)
            
            case $status in
                "Running")
                    if [ "$ready" = "true" ]; then
                        print_status $GREEN "✅ GitLab Runner: $pod_name - 运行中且就绪"
                    else
                        print_status $YELLOW "⏳ GitLab Runner: $pod_name - 运行中但未就绪"
                    fi
                    ;;
                *)
                    print_status $RED "❌ GitLab Runner: $pod_name - 状态: $status"
                    ;;
            esac
        done <<< "$runner_pods"
    else
        print_status $RED "❌ 未找到 GitLab Runner Pod"
    fi
    
    echo ""
    
    # 检查服务状态
    print_status $YELLOW "🌐 检查服务状态..."
    
    # 检查GitLab服务
    gitlab_service=$(kubectl get service gitlab-service -n devops-gitlab -o name 2>/dev/null || echo "")
    if [ -n "$gitlab_service" ]; then
        print_status $GREEN "✅ GitLab Service: 存在"
        
        # 检查服务端点
        endpoints=$(kubectl get endpoints gitlab-service -n devops-gitlab -o jsonpath='{.subsets[*].addresses[*].ip}' 2>/dev/null || echo "")
        if [ -n "$endpoints" ]; then
            print_status $GREEN "✅ GitLab Service Endpoints: $endpoints"
        else
            print_status $RED "❌ GitLab Service: 无可用端点"
        fi
    else
        print_status $RED "❌ GitLab Service: 不存在"
    fi
    
    echo ""
    
    # 检查最近的GitLab Runner日志
    print_status $YELLOW "📝 检查 GitLab Runner 最新日志..."
    latest_runner=$(kubectl get pods -n devops-gitlab -l app=gitlab-runner --sort-by=.metadata.creationTimestamp -o name 2>/dev/null | tail -1)
    
    if [ -n "$latest_runner" ]; then
        pod_name=$(echo $latest_runner | cut -d'/' -f2)
        print_status $BLUE "最新 Runner Pod: $pod_name"
        
        # 获取最后几行日志
        echo "最近的日志:"
        kubectl logs $pod_name -n devops-gitlab --tail=3 2>/dev/null || echo "无法获取日志"
    fi
    
    echo ""
    print_status $BLUE "=================================="
    print_status $BLUE "检查完成"
}

# 如果提供了 --watch 参数，则持续监控
if [ "$1" = "--watch" ]; then
    print_status $BLUE "🔄 持续监控模式 (按 Ctrl+C 退出)"
    while true; do
        clear
        main
        sleep 30
    done
else
    main
fi
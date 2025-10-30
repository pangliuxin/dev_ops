#!/bin/bash

# DevOps K8s Environment Check Script
# 检查Mac本地K8s环境是否满足部署要求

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

# 检查系统要求
check_system() {
    log_info "检查系统要求..."
    
    # 检查操作系统
    if [[ "$OSTYPE" == "darwin"* ]]; then
        log_success "操作系统: macOS ✓"
        
        # 检查macOS版本
        macos_version=$(sw_vers -productVersion)
        log_info "macOS版本: $macos_version"
        
        # 检查是否为Apple Silicon或Intel
        arch=$(uname -m)
        if [[ "$arch" == "arm64" ]]; then
            log_info "架构: Apple Silicon (M1/M2) ✓"
        elif [[ "$arch" == "x86_64" ]]; then
            log_info "架构: Intel ✓"
        else
            log_warning "未知架构: $arch"
        fi
    else
        log_error "此脚本仅支持macOS系统"
        exit 1
    fi
}

# 检查Docker Desktop
check_docker() {
    log_info "检查Docker Desktop..."
    
    if command -v docker &> /dev/null; then
        docker_version=$(docker --version)
        log_success "Docker已安装: $docker_version"
        
        # 检查Docker是否运行
        if docker info &> /dev/null; then
            log_success "Docker服务正在运行 ✓"
            
            # 检查Docker资源配置
            docker_info=$(docker system info --format "{{.MemTotal}} {{.NCPU}}")
            memory_bytes=$(echo $docker_info | awk '{print $1}')
            cpu_count=$(echo $docker_info | awk '{print $2}')
            
            # 转换内存为GB
            memory_gb=$((memory_bytes / 1024 / 1024 / 1024))
            
            log_info "Docker资源配置:"
            log_info "  - CPU: $cpu_count 核"
            log_info "  - 内存: ${memory_gb}GB"
            
            # 检查资源是否足够
            if [[ $cpu_count -ge 4 ]]; then
                log_success "CPU资源充足 ✓"
            else
                log_warning "建议分配至少4核CPU给Docker Desktop"
            fi
            
            if [[ $memory_gb -ge 8 ]]; then
                log_success "内存资源充足 ✓"
            else
                log_warning "建议分配至少8GB内存给Docker Desktop"
            fi
        else
            log_error "Docker服务未运行，请启动Docker Desktop"
            exit 1
        fi
    else
        log_error "Docker未安装，请安装Docker Desktop"
        log_info "下载地址: https://www.docker.com/products/docker-desktop"
        exit 1
    fi
}

# 检查Kubernetes
check_kubernetes() {
    log_info "检查Kubernetes..."
    
    if command -v kubectl &> /dev/null; then
        kubectl_version=$(kubectl version --client --short 2>/dev/null || kubectl version --client)
        log_success "kubectl已安装: $kubectl_version"
        
        # 检查集群连接
        if kubectl cluster-info &> /dev/null; then
            log_success "Kubernetes集群连接正常 ✓"
            
            # 获取集群信息
            cluster_info=$(kubectl cluster-info)
            log_info "集群信息:"
            echo "$cluster_info" | while read line; do
                log_info "  $line"
            done
            
            # 检查节点状态
            log_info "检查节点状态..."
            kubectl get nodes --no-headers | while read line; do
                node_name=$(echo $line | awk '{print $1}')
                node_status=$(echo $line | awk '{print $2}')
                if [[ "$node_status" == "Ready" ]]; then
                    log_success "节点 $node_name: $node_status ✓"
                else
                    log_warning "节点 $node_name: $node_status"
                fi
            done
            
            # 检查存储类
            log_info "检查存储类..."
            if kubectl get storageclass &> /dev/null; then
                storage_classes=$(kubectl get storageclass --no-headers | wc -l)
                log_success "发现 $storage_classes 个存储类 ✓"
            else
                log_warning "未发现存储类，可能需要手动配置"
            fi
        else
            log_error "无法连接到Kubernetes集群"
            log_info "请确保Docker Desktop中的Kubernetes已启用"
            exit 1
        fi
    else
        log_error "kubectl未安装"
        log_info "请安装kubectl或启用Docker Desktop中的Kubernetes"
        exit 1
    fi
}

# 检查Helm
check_helm() {
    log_info "检查Helm..."
    
    if command -v helm &> /dev/null; then
        helm_version=$(helm version --short)
        log_success "Helm已安装: $helm_version"
    else
        log_warning "Helm未安装，建议安装以便管理复杂应用"
        log_info "安装命令: brew install helm"
    fi
}

# 检查网络连接
check_network() {
    log_info "检查网络连接..."
    
    # 检查互联网连接
    if ping -c 1 google.com &> /dev/null; then
        log_success "互联网连接正常 ✓"
    else
        log_error "无法连接到互联网，请检查网络设置"
        exit 1
    fi
    
    # 检查Docker Hub连接
    if docker pull hello-world &> /dev/null; then
        log_success "Docker Hub连接正常 ✓"
        docker rmi hello-world &> /dev/null
    else
        log_warning "Docker Hub连接可能存在问题"
    fi
}

# 检查磁盘空间
check_disk_space() {
    log_info "检查磁盘空间..."
    
    # 获取根目录可用空间（GB）
    available_space=$(df -h / | awk 'NR==2 {print $4}' | sed 's/Gi//g' | sed 's/G//g')
    
    log_info "可用磁盘空间: ${available_space}GB"
    
    # 检查是否有足够空间（建议至少50GB）
    if [[ $(echo "$available_space > 50" | bc -l) -eq 1 ]]; then
        log_success "磁盘空间充足 ✓"
    elif [[ $(echo "$available_space > 20" | bc -l) -eq 1 ]]; then
        log_warning "磁盘空间较少，建议清理或扩容"
    else
        log_error "磁盘空间不足，至少需要20GB可用空间"
        exit 1
    fi
}

# 检查端口占用
check_ports() {
    log_info "检查关键端口占用..."
    
    # 更新端口列表，避免常见端口冲突
    # 原端口 -> 新端口映射:
    # 80 -> 8081 (GitLab HTTP)
    # 443 -> 8443 (HTTPS/TLS)
    # 8080 -> 8082 (Jenkins)
    # 9000 -> 9001 (SonarQube)
    # 3000 -> 3001 (Grafana)
    # 9090 -> 9091 (Prometheus)
    ports=(8081 8443 8082 9001 3001 9091)
    
    for port in "${ports[@]}"; do
        if lsof -i :$port &> /dev/null; then
            process=$(lsof -i :$port | tail -n 1 | awk '{print $1}')
            log_warning "端口 $port 被进程 $process 占用"
        else
            log_success "端口 $port 可用 ✓"
        fi
    done
    
    # 显示端口映射信息
    log_info "端口映射说明："
    log_info "  - GitLab HTTP: 8081 (原80)"
    log_info "  - HTTPS/TLS: 8443 (原443)"
    log_info "  - Jenkins: 8082 (原8080)"
    log_info "  - SonarQube: 9001 (原9000)"
    log_info "  - Grafana: 3001 (原3000)"
    log_info "  - Prometheus: 9091 (原9090)"
}

# 创建必要目录
create_directories() {
    log_info "创建数据存储目录..."
    
    base_dir="/tmp/devops-data"
    dirs=(
        "$base_dir/gitlab/data"
        "$base_dir/gitlab/config"
        "$base_dir/gitlab/logs"
        "$base_dir/jenkins/home"
        "$base_dir/sonarqube/data"
        "$base_dir/sonarqube/extensions"
        "$base_dir/argocd/data"
        "$base_dir/prometheus/data"
        "$base_dir/grafana/data"
        "$base_dir/postgresql/data"
        "$base_dir/redis/data"
    )
    
    for dir in "${dirs[@]}"; do
        if mkdir -p "$dir" 2>/dev/null; then
            log_success "创建目录: $dir ✓"
        else
            log_error "无法创建目录: $dir"
            exit 1
        fi
    done
    
    # 设置权限
    chmod -R 755 "$base_dir"
    log_success "设置目录权限 ✓"
}

# 主函数
main() {
    echo "========================================"
    echo "    DevOps K8s 环境检查工具"
    echo "========================================"
    echo ""
    
    check_system
    echo ""
    
    check_docker
    echo ""
    
    check_kubernetes
    echo ""
    
    check_helm
    echo ""
    
    check_network
    echo ""
    
    check_disk_space
    echo ""
    
    check_ports
    echo ""
    
    create_directories
    echo ""
    
    echo "========================================"
    log_success "环境检查完成！"
    echo "========================================"
    echo ""
    log_info "如果所有检查都通过，您可以运行部署脚本："
    log_info "  ./scripts/deploy.sh"
    echo ""
}

# 执行主函数
main "$@"
#!/bin/bash

# Jenkins集成测试脚本
# 等待Jenkins就绪后立即进行集成测试

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

JENKINS_NAMESPACE="devops-jenkins"
JENKINS_SERVICE="jenkins-service"
JENKINS_PORT="8082"
GITLAB_URL="http://localhost:8081"
MAX_WAIT_TIME=1800  # 30分钟

echo -e "${BLUE}🚀 Jenkins集成测试脚本启动${NC}"
echo -e "${YELLOW}⏳ 等待Jenkins完成初始化...${NC}"

# 函数：检查Jenkins pod状态
check_jenkins_pod() {
    kubectl -n $JENKINS_NAMESPACE get pods -l app=jenkins --no-headers | grep -v Completed | awk '{print $3}'
}

# 函数：检查Jenkins服务可用性
check_jenkins_service() {
    kubectl -n $JENKINS_NAMESPACE port-forward svc/$JENKINS_SERVICE $JENKINS_PORT:$JENKINS_PORT &
    local pf_pid=$!
    sleep 3
    
    if curl -s -f http://localhost:$JENKINS_PORT/login > /dev/null 2>&1; then
        kill $pf_pid 2>/dev/null || true
        return 0
    else
        kill $pf_pid 2>/dev/null || true
        return 1
    fi
}

# 等待Jenkins pod就绪
start_time=$(date +%s)
while true; do
    current_time=$(date +%s)
    elapsed=$((current_time - start_time))
    
    if [ $elapsed -gt $MAX_WAIT_TIME ]; then
        echo -e "${RED}❌ 等待超时，Jenkins初始化失败${NC}"
        exit 1
    fi
    
    pod_status=$(check_jenkins_pod)
    echo -e "${YELLOW}📊 Jenkins Pod状态: $pod_status (已等待: ${elapsed}s)${NC}"
    
    if [ "$pod_status" = "Running" ]; then
        echo -e "${GREEN}✅ Jenkins Pod已运行${NC}"
        break
    fi
    
    sleep 30
done

# 等待Jenkins服务可用
echo -e "${YELLOW}🔍 等待Jenkins服务可用...${NC}"
sleep 60  # 给Jenkins一些时间完全启动

retry_count=0
max_retries=10

while [ $retry_count -lt $max_retries ]; do
    if check_jenkins_service; then
        echo -e "${GREEN}✅ Jenkins服务已可用${NC}"
        break
    else
        retry_count=$((retry_count + 1))
        echo -e "${YELLOW}⏳ Jenkins服务尚未就绪，重试 $retry_count/$max_retries${NC}"
        sleep 30
    fi
done

if [ $retry_count -eq $max_retries ]; then
    echo -e "${RED}❌ Jenkins服务启动失败${NC}"
    exit 1
fi

# 开始集成测试
echo -e "${BLUE}🧪 开始Jenkins集成测试${NC}"

# 1. 启动Jenkins端口转发
echo -e "${YELLOW}🔗 启动Jenkins端口转发...${NC}"
kubectl -n $JENKINS_NAMESPACE port-forward svc/$JENKINS_SERVICE $JENKINS_PORT:$JENKINS_PORT &
JENKINS_PF_PID=$!
sleep 5

# 2. 测试Jenkins Web界面
echo -e "${YELLOW}🌐 测试Jenkins Web界面...${NC}"
if curl -s -f http://localhost:$JENKINS_PORT/login > /dev/null; then
    echo -e "${GREEN}✅ Jenkins Web界面可访问${NC}"
else
    echo -e "${RED}❌ Jenkins Web界面不可访问${NC}"
    kill $JENKINS_PF_PID 2>/dev/null || true
    exit 1
fi

# 3. 测试Jenkins API
echo -e "${YELLOW}🔌 测试Jenkins API...${NC}"
if curl -s -u admin:admin http://localhost:$JENKINS_PORT/api/json > /dev/null; then
    echo -e "${GREEN}✅ Jenkins API可访问${NC}"
else
    echo -e "${YELLOW}⚠️  Jenkins API需要进一步配置${NC}"
fi

# 4. 检查GitLab连接
echo -e "${YELLOW}🔗 检查GitLab连接...${NC}"
if curl -s -f $GITLAB_URL > /dev/null; then
    echo -e "${GREEN}✅ GitLab服务可访问${NC}"
else
    echo -e "${RED}❌ GitLab服务不可访问${NC}"
fi

echo -e "${GREEN}🎉 Jenkins集成测试完成！${NC}"
echo -e "${BLUE}📋 下一步操作:${NC}"
echo -e "   1. 访问Jenkins: http://localhost:$JENKINS_PORT (admin/admin)"
echo -e "   2. 访问GitLab: $GITLAB_URL (root/admin123)"
echo -e "   3. 在GitLab中创建sample-app项目"
echo -e "   4. 配置Jenkins-GitLab webhook"
echo -e "   5. 测试完整CI/CD流程"

# 保持端口转发运行
echo -e "${YELLOW}🔄 保持Jenkins端口转发运行 (PID: $JENKINS_PF_PID)${NC}"
echo -e "${YELLOW}💡 按Ctrl+C停止端口转发${NC}"

# 等待用户中断
trap "echo -e '${YELLOW}🛑 停止端口转发...${NC}'; kill $JENKINS_PF_PID 2>/dev/null || true; exit 0" INT
wait $JENKINS_PF_PID
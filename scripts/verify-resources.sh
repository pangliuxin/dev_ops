#!/bin/bash

echo "=== Docker Desktop资源验证脚本 ==="
echo ""

echo "1. 检查节点资源配置..."
kubectl describe nodes | grep -A 10 "Allocatable:"

echo ""
echo "2. 检查当前资源使用情况..."
kubectl describe nodes | grep -A 15 "Allocated resources:"

echo ""
echo "3. 检查所有DevOps服务Pod状态..."
kubectl get pods --all-namespaces | grep -E "(devops|prometheus|grafana)" | grep -v "Running"

echo ""
echo "4. 检查Pending状态的Pod..."
kubectl get pods --all-namespaces --field-selector=status.phase=Pending

echo ""
echo "5. 如果还有Pending的Pod，查看详细原因..."
PENDING_PODS=$(kubectl get pods --all-namespaces --field-selector=status.phase=Pending -o jsonpath='{range .items[*]}{.metadata.namespace}{" "}{.metadata.name}{"\n"}{end}')

if [ ! -z "$PENDING_PODS" ]; then
    echo "发现Pending状态的Pod，正在检查原因..."
    echo "$PENDING_PODS" | while read namespace pod; do
        if [ ! -z "$pod" ]; then
            echo "--- $namespace/$pod ---"
            kubectl describe pod $pod -n $namespace | grep -A 5 "Events:"
        fi
    done
else
    echo "✅ 没有发现Pending状态的Pod！"
fi

echo ""
echo "=== 验证完成 ==="
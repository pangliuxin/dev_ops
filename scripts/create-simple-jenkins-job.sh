#!/bin/bash

# 创建简单的Jenkins Freestyle任务
set -e

JENKINS_URL="http://localhost:8082"
JOB_NAME="sample-app-build"

echo "🚀 创建简单的Jenkins构建任务..."

# 创建Freestyle项目配置
cat > /tmp/freestyle-config.xml << 'EOF'
<?xml version='1.1' encoding='UTF-8'?>
<project>
  <actions/>
  <description>Sample App Build Job</description>
  <keepDependencies>false</keepDependencies>
  <properties/>
  <scm class="hudson.scm.NullSCM"/>
  <canRoam>true</canRoam>
  <disabled>false</disabled>
  <blockBuildWhenDownstreamBuilding>false</blockBuildWhenDownstreamBuilding>
  <blockBuildWhenUpstreamBuilding>false</blockBuildWhenUpstreamBuilding>
  <triggers/>
  <concurrentBuild>false</concurrentBuild>
  <builders>
    <hudson.tasks.Shell>
      <command>
echo "🚀 开始构建 Sample App"
echo "📅 构建时间: $(date)"
echo "🔧 模拟构建过程..."
sleep 5
echo "✅ 构建完成！"
      </command>
    </hudson.tasks.Shell>
  </builders>
  <publishers/>
  <buildWrappers/>
</project>
EOF

echo "📋 创建基本构建任务..."
if java -jar jenkins-cli.jar -s "$JENKINS_URL" create-job "$JOB_NAME" < /tmp/freestyle-config.xml; then
    echo "✅ Jenkins任务创建成功！"
    echo "📍 任务地址: $JENKINS_URL/job/$JOB_NAME"
    
    # 触发构建测试
    echo "🔄 触发测试构建..."
    if java -jar jenkins-cli.jar -s "$JENKINS_URL" build "$JOB_NAME"; then
        echo "✅ 测试构建已触发"
        echo "⏳ 等待构建完成..."
        sleep 10
        
        # 检查构建状态
        echo "📊 检查构建状态..."
        java -jar jenkins-cli.jar -s "$JENKINS_URL" console "$JOB_NAME" 1 || echo "构建日志获取失败"
    else
        echo "⚠️  测试构建触发失败"
    fi
else
    echo "❌ Jenkins任务创建失败"
fi

# 清理
rm -f /tmp/freestyle-config.xml

echo ""
echo "🎉 基本Jenkins任务配置完成！"
echo "📍 Jenkins地址: $JENKINS_URL"
echo "📍 任务地址: $JENKINS_URL/job/$JOB_NAME"
echo ""
echo "💡 这是一个基本的构建任务，可以在Web界面中进一步配置Git集成"
#!/bin/bash

# 简化的Jenkins任务创建脚本
set -e

JENKINS_URL="http://localhost:8082"
JOB_NAME="sample-app-pipeline"

echo "🚀 开始创建Jenkins流水线任务..."

# 创建简单的Pipeline配置
cat > /tmp/simple-pipeline-config.xml << 'EOF'
<?xml version='1.1' encoding='UTF-8'?>
<flow-definition plugin="workflow-job@2.40">
  <actions/>
  <description>Sample App CI/CD Pipeline</description>
  <keepDependencies>false</keepDependencies>
  <properties/>
  <definition class="org.jenkinsci.plugins.workflow.cps.CpsScmFlowDefinition" plugin="workflow-cps@2.87">
    <scm class="hudson.plugins.git.GitSCM" plugin="git@4.8.3">
      <configVersion>2</configVersion>
      <userRemoteConfigs>
        <hudson.plugins.git.UserRemoteConfig>
          <url>http://localhost:8081/root/sample-app.git</url>
        </hudson.plugins.git.UserRemoteConfig>
      </userRemoteConfigs>
      <branches>
        <hudson.plugins.git.BranchSpec>
          <name>*/main</name>
        </hudson.plugins.git.BranchSpec>
      </branches>
      <doGenerateSubmoduleConfigurations>false</doGenerateSubmoduleConfigurations>
      <submoduleCfg class="list"/>
      <extensions/>
    </scm>
    <scriptPath>Jenkinsfile</scriptPath>
    <lightweight>true</lightweight>
  </definition>
  <triggers/>
  <disabled>false</disabled>
</flow-definition>
EOF

echo "📋 配置文件已创建"

# 使用Jenkins CLI创建任务
echo "🔧 使用Jenkins CLI创建任务..."
if java -jar jenkins-cli.jar -s "$JENKINS_URL" create-job "$JOB_NAME" < /tmp/simple-pipeline-config.xml; then
    echo "✅ Jenkins任务创建成功！"
    echo "📍 任务地址: $JENKINS_URL/job/$JOB_NAME"
    
    # 触发首次构建
    echo "🔄 触发首次构建..."
    if java -jar jenkins-cli.jar -s "$JENKINS_URL" build "$JOB_NAME"; then
        echo "✅ 首次构建已触发"
    else
        echo "⚠️  首次构建触发失败，可以手动触发"
    fi
else
    echo "❌ Jenkins任务创建失败"
    echo "💡 请手动在Jenkins Web界面创建任务"
    echo "📖 参考配置指南: jenkins-manual-setup-guide.md"
fi

# 清理临时文件
rm -f /tmp/simple-pipeline-config.xml

echo ""
echo "🎉 Jenkins配置完成！"
echo "📍 Jenkins地址: $JENKINS_URL"
echo "📍 任务地址: $JENKINS_URL/job/$JOB_NAME"
echo ""
echo "下一步："
echo "1. 等待GitLab完全启动"
echo "2. 配置GitLab webhook"
echo "3. 创建ArgoCD应用"
echo "4. 测试完整的CI/CD流程"
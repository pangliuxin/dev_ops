#!/bin/bash

# Jenkins与GitLab Webhook集成配置脚本
# 这个脚本将配置Jenkins pipeline任务并设置GitLab webhook

set -e

JENKINS_URL="http://localhost:8082"
GITLAB_URL="http://localhost:8081"
JENKINS_USER="admin"
JENKINS_PASSWORD="admin"
GITLAB_USER="root"
GITLAB_PASSWORD="password"

echo "🚀 开始配置Jenkins与GitLab的webhook集成..."

# 1. 创建Jenkins Pipeline任务
echo "📝 创建Jenkins Pipeline任务..."

# 创建pipeline配置XML
cat > /tmp/sample-app-pipeline.xml << 'EOF'
<?xml version='1.1' encoding='UTF-8'?>
<flow-definition plugin="workflow-job@2.40">
  <actions/>
  <description>Sample App CI/CD Pipeline</description>
  <keepDependencies>false</keepDependencies>
  <properties>
    <org.jenkinsci.plugins.workflow.job.properties.PipelineTriggersJobProperty>
      <triggers>
        <com.dabsquared.gitlabjenkins.GitLabPushTrigger plugin="gitlab-plugin@1.5.13">
          <spec></spec>
          <gitlabConnection></gitlabConnection>
          <jobToBuildName></jobToBuildName>
          <triggerOnPush>true</triggerOnPush>
          <triggerOnMergeRequest>true</triggerOnMergeRequest>
          <triggerOpenMergeRequestOnPush>never</triggerOpenMergeRequestOnPush>
          <triggerOnNoteRequest>true</triggerOnNoteRequest>
          <noteRegex>Jenkins please retry a build</noteRegex>
          <ciSkip>true</ciSkip>
          <skipWorkInProgressMergeRequest>true</skipWorkInProgressMergeRequest>
          <setBuildDescription>true</setBuildDescription>
          <branchFilterType>All</branchFilterType>
          <includeBranchesSpec></includeBranchesSpec>
          <excludeBranchesSpec></excludeBranchesSpec>
          <sourceBranchRegex></sourceBranchRegex>
          <targetBranchRegex></targetBranchRegex>
          <secretToken></secretToken>
          <pendingBuildName></pendingBuildName>
          <cancelPendingBuildsOnUpdate>false</cancelPendingBuildsOnUpdate>
        </com.dabsquared.gitlabjenkins.GitLabPushTrigger>
      </triggers>
    </org.jenkinsci.plugins.workflow.job.properties.PipelineTriggersJobProperty>
  </properties>
  <definition class="org.jenkinsci.plugins.workflow.cps.CpsScmFlowDefinition" plugin="workflow-cps@2.80">
    <scm class="hudson.plugins.git.GitSCM" plugin="git@4.4.4">
      <configVersion>2</configVersion>
      <userRemoteConfigs>
        <hudson.plugins.git.UserRemoteConfig>
          <url>http://gitlab-service.devops-gitlab.svc.cluster.local:8081/root/sample-app.git</url>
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

# 创建Jenkins任务
echo "🔧 在Jenkins中创建pipeline任务..."
curl -X POST "${JENKINS_URL}/createItem?name=sample-app-pipeline" \
    --user "${JENKINS_USER}:${JENKINS_PASSWORD}" \
    --data-binary @/tmp/sample-app-pipeline.xml \
    -H "Content-Type: application/xml" \
    -s -o /dev/null -w "HTTP状态码: %{http_code}\n" || echo "任务可能已存在"

# 2. 获取Jenkins webhook URL
JENKINS_WEBHOOK_URL="${JENKINS_URL}/project/sample-app-pipeline"
echo "📍 Jenkins Webhook URL: ${JENKINS_WEBHOOK_URL}"

# 3. 配置GitLab webhook（需要先获取项目ID）
echo "🔗 配置GitLab webhook..."

# 获取GitLab访问令牌（简化版，实际环境中应该使用API token）
echo "📋 GitLab配置信息："
echo "   项目URL: ${GITLAB_URL}/root/sample-app"
echo "   Webhook URL: ${JENKINS_WEBHOOK_URL}"
echo "   触发事件: Push events, Merge request events"

# 4. 创建webhook配置指南
cat > /tmp/gitlab-webhook-setup.md << 'EOF'
# GitLab Webhook配置指南

## 手动配置步骤：

1. 访问GitLab项目: http://localhost:8081/root/sample-app
2. 进入 Settings > Webhooks
3. 添加新的webhook:
   - URL: http://host.docker.internal:8082/project/sample-app-pipeline
   - 触发事件: 
     ✅ Push events
     ✅ Merge request events
   - SSL验证: 禁用（开发环境）

## 测试webhook：
1. 在sample-app项目中进行代码提交
2. 检查Jenkins是否自动触发构建
3. 查看ArgoCD应用同步状态

## 故障排除：
- 确保Jenkins和GitLab服务都在运行
- 检查网络连接性
- 查看Jenkins和GitLab日志
EOF

echo "📖 Webhook配置指南已创建: /tmp/gitlab-webhook-setup.md"
cat /tmp/gitlab-webhook-setup.md

# 5. 验证Jenkins任务
echo "🔍 验证Jenkins任务..."
JENKINS_JOB_STATUS=$(curl -s "${JENKINS_URL}/job/sample-app-pipeline/api/json" \
    --user "${JENKINS_USER}:${JENKINS_PASSWORD}" \
    -w "%{http_code}" -o /tmp/jenkins-job-response.json)

if [ "$JENKINS_JOB_STATUS" = "200" ]; then
    echo "✅ Jenkins pipeline任务创建成功"
    echo "📍 任务地址: ${JENKINS_URL}/job/sample-app-pipeline"
else
    echo "⚠️  Jenkins任务状态检查失败，HTTP状态码: $JENKINS_JOB_STATUS"
fi

# 清理临时文件
rm -f /tmp/sample-app-pipeline.xml

echo ""
echo "🎉 Jenkins与GitLab webhook集成配置完成！"
echo ""
echo "下一步："
echo "1. 手动在GitLab中配置webhook（参考上面的指南）"
echo "2. 测试代码提交触发CI/CD流程"
echo "3. 检查ArgoCD应用自动同步"
echo ""
echo "🌐 访问地址："
echo "   Jenkins: ${JENKINS_URL}"
echo "   GitLab: ${GITLAB_URL}"
echo "   ArgoCD: http://localhost:8080"
#!/bin/bash

# Jenkins Pipeline Setup Script
# 这个脚本将在Jenkins中创建sample-app流水线任务

set -e

JENKINS_URL="http://localhost:8082"
JENKINS_USER="admin"
JENKINS_PASSWORD="admin"
JOB_NAME="sample-app-pipeline"
GITLAB_URL="http://localhost:8081/root/sample-app.git"

echo "🚀 开始设置Jenkins流水线任务..."

# 1. 获取Jenkins Crumb（CSRF保护）
echo "🔐 获取Jenkins CSRF令牌..."
CRUMB_RESPONSE=$(curl -s -u "${JENKINS_USER}:${JENKINS_PASSWORD}" \
    "${JENKINS_URL}/crumbIssuer/api/json" \
    2>/dev/null || echo "")

if [ -n "$CRUMB_RESPONSE" ]; then
    CRUMB_FIELD=$(echo "$CRUMB_RESPONSE" | grep -o '"crumbRequestField":"[^"]*"' | cut -d'"' -f4)
    CRUMB_VALUE=$(echo "$CRUMB_RESPONSE" | grep -o '"crumb":"[^"]*"' | cut -d'"' -f4)
    CRUMB_HEADER="-H ${CRUMB_FIELD}:${CRUMB_VALUE}"
    echo "✅ CSRF令牌获取成功: ${CRUMB_FIELD}=${CRUMB_VALUE}"
else
    CRUMB_HEADER=""
    echo "⚠️  跳过CSRF令牌"
fi

# 2. 创建Jenkins流水线任务配置XML
echo "📝 创建Jenkins任务配置..."
cat > /tmp/jenkins-job-config.xml << 'EOF'
<?xml version='1.1' encoding='UTF-8'?>
<flow-definition plugin="workflow-job@1316.vd2290d3341a_f">
  <actions/>
  <description>DevOps Sample App CI/CD Pipeline - 连接GitLab和ArgoCD的完整流水线</description>
  <keepDependencies>false</keepDependencies>
  <properties>
    <org.jenkinsci.plugins.workflow.job.properties.PipelineTriggersJobProperty>
      <triggers>
        <com.dabsquared.gitlabjenkins.GitLabPushTrigger plugin="gitlab-plugin@1.7.15">
          <spec></spec>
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
  <definition class="org.jenkinsci.plugins.workflow.cps.CpsScmFlowDefinition" plugin="workflow-cps@3659.v582dc37621d8">
    <scm class="hudson.plugins.git.GitSCM" plugin="git@5.0.0">
      <configVersion>2</configVersion>
      <userRemoteConfigs>
        <hudson.plugins.git.UserRemoteConfig>
          <url>http://localhost:8081/root/sample-app.git</url>
          <credentialsId></credentialsId>
        </hudson.plugins.git.UserRemoteConfig>
      </userRemoteConfigs>
      <branches>
        <hudson.plugins.git.BranchSpec>
          <name>*/master</name>
        </hudson.plugins.git.BranchSpec>
      </branches>
      <doGenerateSubmoduleConfigurations>false</doGenerateSubmoduleConfigurations>
      <submoduleCfg class="empty-list"/>
      <extensions/>
    </scm>
    <scriptPath>Jenkinsfile</scriptPath>
    <lightweight>true</lightweight>
  </definition>
  <triggers/>
  <disabled>false</disabled>
</flow-definition>
EOF

# 3. 创建Jenkins任务
echo "🔧 创建Jenkins流水线任务: ${JOB_NAME}..."
CREATE_RESPONSE=$(curl -s -w "%{http_code}" -o /tmp/jenkins-create-response.txt \
    -u "${JENKINS_USER}:${JENKINS_PASSWORD}" \
    $CRUMB_HEADER \
    -X POST \
    "${JENKINS_URL}/createItem?name=${JOB_NAME}" \
    -H "Content-Type: application/xml" \
    --data-binary @/tmp/jenkins-job-config.xml \
    2>/dev/null || echo "000")

HTTP_CODE="${CREATE_RESPONSE: -3}"

if [ "$HTTP_CODE" = "200" ]; then
    echo "✅ Jenkins流水线任务创建成功！"
elif [ "$HTTP_CODE" = "400" ]; then
    echo "⚠️  任务可能已存在，尝试更新..."
    # 尝试更新现有任务
    UPDATE_RESPONSE=$(curl -s -w "%{http_code}" -o /tmp/jenkins-update-response.txt \
        -u "${JENKINS_USER}:${JENKINS_PASSWORD}" \
        $CRUMB_HEADER \
        -X POST \
        "${JENKINS_URL}/job/${JOB_NAME}/config.xml" \
        -H "Content-Type: application/xml" \
        --data-binary @/tmp/jenkins-job-config.xml \
        2>/dev/null || echo "000")
    
    UPDATE_HTTP_CODE="${UPDATE_RESPONSE: -3}"
    if [ "$UPDATE_HTTP_CODE" = "200" ]; then
        echo "✅ Jenkins流水线任务更新成功！"
    else
        echo "❌ 任务更新失败，HTTP状态码: $UPDATE_HTTP_CODE"
        cat /tmp/jenkins-update-response.txt 2>/dev/null || echo "无响应内容"
    fi
else
    echo "❌ 任务创建失败，HTTP状态码: $HTTP_CODE"
    cat /tmp/jenkins-create-response.txt 2>/dev/null || echo "无响应内容"
fi

# 4. 验证任务是否创建成功
echo "🔍 验证Jenkins任务..."
JOB_CHECK=$(curl -s -u "${JENKINS_USER}:${JENKINS_PASSWORD}" \
    "${JENKINS_URL}/job/${JOB_NAME}/api/json" \
    2>/dev/null || echo "")

if echo "$JOB_CHECK" | grep -q "\"name\":\"${JOB_NAME}\""; then
    echo "✅ Jenkins任务验证成功！"
    echo "📍 任务地址: ${JENKINS_URL}/job/${JOB_NAME}"
    
    # 获取Webhook URL
    WEBHOOK_URL="${JENKINS_URL}/project/${JOB_NAME}"
    echo "🔗 GitLab Webhook URL: ${WEBHOOK_URL}"
    
else
    echo "❌ Jenkins任务验证失败"
fi

# 清理临时文件
rm -f /tmp/jenkins-job-config.xml /tmp/jenkins-create-response.txt /tmp/jenkins-update-response.txt

echo ""
echo "🎉 Jenkins流水线设置完成！"
echo ""
echo "下一步："
echo "1. 在GitLab中配置Webhook: ${WEBHOOK_URL}"
echo "2. 在ArgoCD中创建应用"
echo "3. 测试完整的CI/CD流程"
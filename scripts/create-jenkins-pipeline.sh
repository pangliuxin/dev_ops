#!/bin/bash

# Jenkins配置
JENKINS_URL="http://localhost:8082"
JENKINS_USER="admin"
JENKINS_PASS="admin"
JOB_NAME="sample-app-pipeline"

# GitLab配置
GITLAB_URL="http://localhost:8081"
REPO_URL="http://gitlab-service.devops-gitlab.svc.cluster.local:8081/root/sample-app.git"

echo "创建Jenkins流水线任务..."

# 创建Jenkins任务配置
cat > /tmp/jenkins-pipeline-config.xml << 'EOF'
<?xml version='1.1' encoding='UTF-8'?>
<flow-definition plugin="workflow-job@2.40">
  <actions/>
  <description>DevOps Sample Application CI/CD Pipeline</description>
  <keepDependencies>false</keepDependencies>
  <properties>
    <org.jenkinsci.plugins.workflow.job.properties.PipelineTriggersJobProperty>
      <triggers/>
    </org.jenkinsci.plugins.workflow.job.properties.PipelineTriggersJobProperty>
  </properties>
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

# 获取CSRF token
echo "获取CSRF token..."
CRUMB=$(curl -s -u "${JENKINS_USER}:${JENKINS_PASS}" "${JENKINS_URL}/crumbIssuer/api/xml?xpath=concat(//crumbRequestField,\":\",//crumb)")

# 使用curl创建任务
echo "通过Jenkins API创建任务..."
curl -X POST \
  -H "Content-Type: application/xml" \
  -H "${CRUMB}" \
  -u "${JENKINS_USER}:${JENKINS_PASS}" \
  --data-binary @/tmp/jenkins-pipeline-config.xml \
  "${JENKINS_URL}/createItem?name=${JOB_NAME}"

if [ $? -eq 0 ]; then
    echo "Jenkins流水线任务创建成功！"
    echo "任务名称: ${JOB_NAME}"
    echo "Jenkins URL: ${JENKINS_URL}/job/${JOB_NAME}"
else
    echo "Jenkins流水线任务创建失败！"
    exit 1
fi

# 清理临时文件
rm -f /tmp/jenkins-pipeline-config.xml

echo "Jenkins配置完成！"
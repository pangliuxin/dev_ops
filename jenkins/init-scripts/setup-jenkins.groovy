import jenkins.model.*
import hudson.security.*
import hudson.plugins.git.*
import org.jenkinsci.plugins.gitlabjenkins.connection.*
import com.cloudbees.plugins.credentials.*
import com.cloudbees.plugins.credentials.common.*
import com.cloudbees.plugins.credentials.domains.*
import com.cloudbees.plugins.credentials.impl.*
import hudson.util.Secret
import hudson.plugins.sonar.*
import hudson.plugins.sonar.model.*

def instance = Jenkins.getInstance()

println "=== 开始配置Jenkins ==="

// 1. 配置GitLab连接
println "配置GitLab连接..."
def gitlabConnections = GitLabConnectionConfig.get()
def gitlabConnection = new GitLabConnection(
    "gitlab",
    "http://gitlab-service.devops-gitlab.svc.cluster.local:8081",
    "gitlab-api-token",
    false,
    10,
    10
)
gitlabConnections.addConnection(gitlabConnection)
gitlabConnections.save()

// 2. 添加GitLab凭据
println "添加GitLab凭据..."
def domain = Domain.global()
def store = instance.getExtensionList('com.cloudbees.plugins.credentials.SystemCredentialsProvider')[0].getStore()

// GitLab API Token
def gitlabApiToken = new StringCredentialsImpl(
    CredentialsScope.GLOBAL,
    "gitlab-api-token",
    "GitLab API Token",
    Secret.fromString("glpat-xxxxxxxxxxxxxxxxxxxx")
)

// GitLab用户名密码
def gitlabCredentials = new UsernamePasswordCredentialsImpl(
    CredentialsScope.GLOBAL,
    "gitlab-credentials",
    "GitLab用户凭据",
    "root",
    "admin"
)

// Kubernetes配置
def kubeConfig = new StringCredentialsImpl(
    CredentialsScope.GLOBAL,
    "kubeconfig",
    "Kubernetes配置文件",
    Secret.fromString("""
apiVersion: v1
kind: Config
clusters:
- cluster:
    server: https://kubernetes.default.svc
    certificate-authority: /var/run/secrets/kubernetes.io/serviceaccount/ca.crt
  name: kubernetes
contexts:
- context:
    cluster: kubernetes
    user: jenkins
  name: jenkins@kubernetes
current-context: jenkins@kubernetes
users:
- name: jenkins
  user:
    tokenFile: /var/run/secrets/kubernetes.io/serviceaccount/token
""")
)

// SonarQube Token
def sonarToken = new StringCredentialsImpl(
    CredentialsScope.GLOBAL,
    "sonar-token",
    "SonarQube Token",
    Secret.fromString("squ_xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx")
)

store.addCredentials(domain, gitlabApiToken)
store.addCredentials(domain, gitlabCredentials)
store.addCredentials(domain, kubeConfig)
store.addCredentials(domain, sonarToken)

// 3. 配置SonarQube
println "配置SonarQube..."
def sonarGlobalConfig = SonarGlobalConfiguration.get()
def sonarInstallation = new SonarInstallation(
    "SonarQube",
    "http://sonarqube-service.devops-sonarqube.svc.cluster.local:9001",
    "sonar-token",
    "",
    "",
    "",
    "",
    "",
    new TriggersConfig()
)
sonarGlobalConfig.setInstallations(sonarInstallation)
sonarGlobalConfig.save()

// 4. 配置全局工具
println "配置全局工具..."
def globalNodeJS = instance.getDescriptor("jenkins.plugins.nodejs.tools.NodeJSInstallation")
def nodeInstallations = [
    new jenkins.plugins.nodejs.tools.NodeJSInstallation("NodeJS-18", "/usr/local/bin/node", [])
]
globalNodeJS.setInstallations(nodeInstallations as jenkins.plugins.nodejs.tools.NodeJSInstallation[])
globalNodeJS.save()

// 5. 配置Docker
println "配置Docker..."
def dockerGlobal = instance.getDescriptor("org.jenkinsci.plugins.docker.commons.tools.DockerTool")
def dockerInstallations = [
    new org.jenkinsci.plugins.docker.commons.tools.DockerTool("Docker", "/usr/bin/docker", [])
]
dockerGlobal.setInstallations(dockerInstallations as org.jenkinsci.plugins.docker.commons.tools.DockerTool[])
dockerGlobal.save()

// 6. 安全配置
println "配置安全设置..."
def hudsonRealm = new HudsonPrivateSecurityRealm(false)
instance.setSecurityRealm(hudsonRealm)

def strategy = new FullControlOnceLoggedInAuthorizationStrategy()
strategy.setAllowAnonymousRead(false)
instance.setAuthorizationStrategy(strategy)

// 7. 保存配置
instance.save()

println "=== Jenkins配置完成 ==="
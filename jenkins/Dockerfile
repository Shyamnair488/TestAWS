# Jenkins with the Docker CLI and Terraform already installed
FROM jenkins/jenkins:lts-jdk21
COPY --from=docker:27-cli /usr/local/bin/docker /usr/local/bin/docker
COPY --from=docker:27-cli /usr/local/libexec/docker/cli-plugins/docker-buildx /usr/local/libexec/docker/cli-plugins/docker-buildx
COPY --from=hashicorp/terraform:1.10 /bin/terraform /usr/local/bin/terraform

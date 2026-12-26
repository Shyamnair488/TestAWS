pipeline {
    agent any

    options {
        disableConcurrentBuilds()
    }

    parameters {
        choice(name: 'ACTION', choices: ['deploy', 'destroy'], description: 'destroy removes the AWS resources')
    }

    environment {
        // EDIT THESE TWO before pushing to GitHub
        AWS_REGION      = 'ap-south-1'
        TF_STATE_BUCKET = 'change-me-unique-bucket-name'

        AWS_ACCESS_KEY_ID     = credentials('aws-access-key-id')
        AWS_SECRET_ACCESS_KEY = credentials('aws-secret-access-key')
        DOCKER                = credentials('dockerhub-creds')
        TF_IN_AUTOMATION      = 'true'
    }

    stages {
        stage('Test') {
            when { expression { params.ACTION == 'deploy' } }
            steps {
                sh 'docker build --target test -t flask-hello:test .'
            }
        }

        stage('Build and push image') {
            when { expression { params.ACTION == 'deploy' } }
            steps {
                sh '''
                    IMAGE="$DOCKER_USR/flask-hello:$BUILD_NUMBER"
                    echo "$DOCKER_PSW" | docker login -u "$DOCKER_USR" --password-stdin
                    docker build --platform linux/amd64 --target runtime -t "$IMAGE" .
                    docker push "$IMAGE"
                '''
            }
        }

        stage('Terraform init') {
            steps {
                sh '''
                    terraform -chdir=terraform init -input=false -reconfigure \
                      -backend-config="bucket=$TF_STATE_BUCKET" \
                      -backend-config="region=$AWS_REGION"
                    terraform -chdir=terraform validate
                '''
            }
        }

        stage('Deploy') {
            when { expression { params.ACTION == 'deploy' } }
            steps {
                sh '''
                    terraform -chdir=terraform apply -input=false -auto-approve \
                      -var="region=$AWS_REGION" \
                      -var="image=$DOCKER_USR/flask-hello:$BUILD_NUMBER" \
                      -var="app_version=$BUILD_NUMBER"
                '''
            }
        }

        stage('Smoke test') {
            when { expression { params.ACTION == 'deploy' } }
            steps {
                sh '''
                    URL=$(terraform -chdir=terraform output -raw url)
                    for i in $(seq 1 40); do
                        if curl -fsS --max-time 5 "$URL/health" | grep -q "\\"version\\":\\"$BUILD_NUMBER\\""; then
                            echo "Live at $URL"
                            exit 0
                        fi
                        sleep 10
                    done
                    echo "Application did not become healthy at $URL"
                    exit 1
                '''
            }
        }

        stage('Destroy') {
            when { expression { params.ACTION == 'destroy' } }
            steps {
                sh '''
                    terraform -chdir=terraform destroy -input=false -auto-approve \
                      -var="region=$AWS_REGION" -var="image=unused"
                '''
            }
        }
    }

    post {
        always {
            sh 'docker logout || true'
        }
    }
}

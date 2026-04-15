pipeline {
    agent any

    environment {
        // Change to your Docker Hub ID
        DOCKER_USER = "mk5695"
        IMAGE_NAME  = "trend-app"
        DOCKER_IMAGE = "${DOCKER_USER}/${IMAGE_NAME}:${env.BUILD_NUMBER}"
        DOCKER_LATEST = "${DOCKER_USER}/${IMAGE_NAME}:latest"
    }

    stages {
        stage('Checkout') {
            steps {
                // This ensures we are on the 'main' branch
                checkout scm
            }
        }

        stage('Docker Build') {
            steps {
                echo "Building Docker Image: ${DOCKER_IMAGE}"
                sh "docker build -t ${DOCKER_IMAGE} -t ${DOCKER_LATEST} ."
            }
        }

        stage('Docker Push') {
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'dockerhub-creds', 
                    usernameVariable: 'USER', 
                    passwordVariable: 'PASS'
                )]) {
                    sh "echo ${PASS} | docker login -u ${USER} --password-stdin"
                    sh "docker push ${DOCKER_IMAGE}"
                    sh "docker push ${DOCKER_LATEST}"
                    sh "docker logout"
                }
            }
        }

        stage('K8s Deploy') {
            steps {
                script {
                    // Update the image tag in deployment.yaml
                    sh "sed -i 's|image:.*|image: ${DOCKER_IMAGE}|g' deployment.yaml"
                    
                    // Explicitly point to the kubeconfig file
                    sh "kubectl apply -f deployment.yaml --kubeconfig=/var/lib/jenkins/.kube/config"
                    sh "kubectl apply -f service.yaml --kubeconfig=/var/lib/jenkins/.kube/config"
                }
            }
        }
    }

    post {
        always {
            // Clean up local images to save disk space
            sh "docker rmi ${DOCKER_IMAGE} ${DOCKER_LATEST} || true"
            cleanWs()
        }
        success {
            echo "Successfully deployed build ${env.BUILD_NUMBER}"
        }
        failure {
            echo "Pipeline failed at build ${env.BUILD_NUMBER}. Check console output."
        }
    }
}

pipeline {
    agent any

    environment {
        // Use your Docker Hub username
        DOCKER_IMAGE = "mk5695/trend-app:${env.BUILD_NUMBER}"
        DOCKER_LATEST = "mk5695/trend-app:latest"
    }

    stages {
        stage('Clone') {
            steps {
                // Ensure this matches your repo URL
                git 'https://github.com/mahesh050695/trend.git'
            }
        }

        stage('Docker Build') {
            steps {
                sh "docker build -t $DOCKER_IMAGE -t $DOCKER_LATEST ."
            }
        }

        stage('Docker Push') {
            steps {
                withCredentials([usernamePassword(credentialsId: 'dockerhub-creds', usernameVariable: 'USER', passwordVariable: 'PASS')]) {
                    sh "echo $PASS | docker login -u $USER --password-stdin"
                    sh "docker push $DOCKER_IMAGE"
                    sh "docker push $DOCKER_LATEST"
                }
            }
        }

        stage('K8s Deploy') {
            steps {
                // This updates the image tag in your yaml before applying
                sh "sed -i 's|image:.*|image: $DOCKER_IMAGE|g' deployment.yaml"
                sh "kubectl apply -f deployment.yaml"
                sh "kubectl apply -f service.yaml"
            }
        }
    }

    post {
        always {
            // Clean up images to save disk space
            sh "docker rmi $DOCKER_IMAGE $DOCKER_LATEST || true"
        }
    }
}
pipeline {
    agent any
    tools {
        maven 'Maven3'
    }
    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }
        stage('Build Image') {
            steps {
                sh 'docker build -t rmrf-trader-app .'
            }
        }
        stage('Smoke Test') {
            steps {
                sh 'docker run --rm rmrf-trader-app'
            }
        }
    }
}

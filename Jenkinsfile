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
                // sh 'mvn -B clean package'
                sh 'docker build -t rmrf-trader-app .'
            }
        }
        stage('Smoke Test') {
            steps {
                sh 'docker run --rm rmrf-trader-app'
            }
            // post {
            //     always {
            //         junit 'target/surefire-reports/*.xml'
            //     }
            // }
        }
        // stage('Archive') {
        //     steps {
        //         archiveArtifacts artifacts: 'target/*.jar', fingerprint: true
        //     }
        // }
    }
}

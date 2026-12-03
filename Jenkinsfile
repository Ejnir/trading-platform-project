pipeline {
    agent none
    options { timestamps() }
    stages {
        stage('Checkout') {
            agent any
            steps {
                checkout scm
                stash name: 'src', includes: '**'
            }
        }
        stage('Build & Test') {
            parallel {
                stage('Backend') {
                    agent { docker { image 'maven:3.9-eclipse-temurin-21' } }
                    steps {
                        unstash 'src'
                        dir('nasduqBackend') {
                            sh 'mvn -B clean verify'
                        }
                    }
                    post {
                        always { junit allowEmptyResults: true, testResults: 'nasduqBackend/target/surefire-reports/*.xml' }
                    }
                }
                stage('Frontend') {
                    agent { docker { image 'node:22' } }
                    steps {
                        unstash 'src'
                        dir('nasduqFrontend') {
                            sh 'npm ci'
                            sh 'npm run build'
                            sh 'npm test -- --no-watch'
                        }
                    }
                }
                stage('Auth') {
                    agent { docker { image 'node:22' } }
                    steps {
                        unstash 'src'
                        dir('nasduqAuth') {
                            sh 'npm ci'
                            sh 'npm run build'
                        }
                    }
                }
            }
        }
    }
}

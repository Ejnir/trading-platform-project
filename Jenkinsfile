pipeline {
    agent none
    options {
        timestamps()
        disableConcurrentBuilds()
    }
    stages {
        stage('Checkout') {
            agent any
            steps {
                deleteDir()
                checkout scm
                stash name: 'src', includes: '**', excludes: '**/node_modules/**'
            }
        }
        stage('Build & Test') {
            parallel {
                stage('Backend') {
                    agent { docker { image 'maven:3.9-eclipse-temurin-21' } }
                    steps {
                        unstash 'src'
                        dir('nasduqBackend') {
                            sh 'mvn -B -Dmaven.repo.local=$WORKSPACE/.m2/repository clean verify'
                        }
                    }
                    post {
                        always { junit allowEmptyResults: true, testResults: 'nasduqBackend/target/surefire-reports/*.xml' }
                    }
                }
                stage('Frontend') {
                    agent { docker { image 'node:22' } }
                    environment {
                        npm_config_cache = "${WORKSPACE}/.npm"
                    }
                    steps {
                        unstash 'src'
                        dir('nasduqFrontend') {
                            sh 'npm ci'
                            sh 'npm run build'
                            sh 'npm test -- --no-watch --reporters=default --reporters=junit --output-file=test-results/junit.xml --isolate'
                        }
                    }
                    post {
                        always { junit allowEmptyResults: true, testResults: 'nasduqFrontend/test-results/junit.xml' }
                    }
                }
                stage('Insights') {
                    agent { docker { image 'python:3.12-slim' } }
                    environment {
                        MPLBACKEND = 'Agg'
                        MPLCONFIGDIR = "${WORKSPACE}/.mplconfig"
                    }
                    steps {
                        unstash 'src'
                        dir('nasduqInsightsService') {
                            sh 'python -m venv .venv'
                            sh '.venv/bin/pip install --no-cache-dir -r requirements-dev.txt'
                            sh '.venv/bin/python -m pytest -p no:cacheprovider --junitxml=test-results/junit.xml'
                        }
                    }
                    post {
                        always { junit allowEmptyResults: true, testResults: 'nasduqInsightsService/test-results/junit.xml' }
                    }
                }
                stage('Analytics Sync') {
                    agent { docker { image 'python:3.12-slim' } }
                    steps {
                        unstash 'src'
                        dir('nasduqAnalyticsSync') {
                            sh 'python -m venv .venv'
                            sh '.venv/bin/pip install --no-cache-dir -r requirements-dev.txt'
                            sh 'mkdir -p test-results && .venv/bin/python -m pytest -p no:cacheprovider --junitxml=test-results/junit.xml'
                        }
                    }
                    post {
                        always { junit allowEmptyResults: true, testResults: 'nasduqAnalyticsSync/test-results/junit.xml' }
                    }
                }
                stage('Auth') {
                    agent { docker { image 'node:22' } }
                    environment {
                        npm_config_cache = "${WORKSPACE}/.npm"
                    }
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

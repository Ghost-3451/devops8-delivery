pipeline {
    agent any

    options {
        skipDefaultCheckout(true)
        disableConcurrentBuilds()
        disableRestartFromStage()
        timeout(time: 20, unit: 'MINUTES')
    }

    environment {
        DOCKER_HOST = 'unix:///var/run/docker.sock'
    }

    triggers {
        pollSCM('H/2 * * * *')
    }

    stages {
        stage('Checkout') {
            steps {
                deleteDir()
                checkout scm
                sh 'bash ci.sh info'
            }
        }
        stage('Tools') {
            steps { sh 'bash ci.sh tools' }
        }
        stage('Code scan') {
            steps { sh 'bash ci.sh lint' }
        }
        stage('Dependency audit') {
            steps { sh 'bash ci.sh audit' }
        }
        stage('Candidate') {
            steps { sh 'bash ci.sh build' }
        }
        stage('Tests') {
            steps { sh 'bash ci.sh test' }
        }
        stage('Smoke') {
            steps { sh 'bash ci.sh smoke' }
        }
        stage('Release') {
            steps {
                sh 'bash ci.sh package'
                archiveArtifacts artifacts: 'dist/*', fingerprint: true
                sh 'bash ci.sh publish'
            }
        }
    }

    post {
        always {
            archiveArtifacts artifacts: 'reports/*', allowEmptyArchive: true
        }
        failure {
            echo 'Pipeline failed. Check the first failed stage and its log.'
        }
        success {
            echo 'Release completed.'
        }
        cleanup {
            script {
                if (fileExists('ci.sh') && fileExists('reports/build.txt')) {
                    sh(returnStatus: true, script: 'bash ci.sh cleanup')
                }
            }
        }
    }
}

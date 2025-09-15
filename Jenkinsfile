pipeline {
  agent any

  environment {
    REGISTRY    = 'registry.checkmk.com/checkmk'
    DEPLOY_USER = 'odoo-deploy'

    DEV_HOST    = 'dev.app.checkmk.com'
    STG_HOST    = 'staging.app.checkmk.com'
    PROD_HOSTS  = 'prod1.app.checkmk.com prod2.app.checkmk.com'
  }

  options {
    timestamps()
    ansiColor('xterm')
    disableConcurrentBuilds()
    buildDiscarder(logRotator(numToKeepStr: '10'))
  }

  stages {
    stage('Checkout') {
      steps {
        checkout scm
        script {
          env.GIT_SHORT_SHA = sh(script: "git rev-parse --short HEAD", returnStdout: true).trim()
        }
      }
    }

    stage('Version & Image Tag') {
      steps {
        script {
          def now  = new Date()
          def week = now.format('ww', TimeZone.getTimeZone('CET'))
          def year = now.format('yy', TimeZone.getTimeZone('CET'))
          env.BUILD_VER = "${year}${week}.${env.BUILD_NUMBER}"
          env.IMAGE_TAG = "${REGISTRY}:${BUILD_VER}-${GIT_SHORT_SHA}"
          echo "Image: ${env.IMAGE_TAG}"
        }
      }
    }

    stage('Docker Build & Push') {
      steps {
        withCredentials([usernamePassword(credentialsId: 'docker-registry-creds',
                                         usernameVariable: 'DOCKER_USER',
                                         passwordVariable: 'DOCKER_PASS')]) {
          sh '''
            echo "$DOCKER_PASS" | docker login -u "$DOCKER_USER" --password-stdin registry.checkmk.com
            docker build -f Dockerfile.deploy -t ${IMAGE_TAG} .
            docker push ${IMAGE_TAG}
            docker logout registry.checkmk.com
          '''
        }
      }
    }

    // ---------- DEV ----------
    stage('DEV: Lint + Unit + Security') {
      when { branch 'development' }
      steps {
        sh '''
          python3 -m venv .venv
          . .venv/bin/activate
          pip install -U pip pytest pylint black isort bandit safety
          black --check . || true
          isort --check-only . || true
          pylint modules/t29_custom_1 modules/t29_custom_2 modules/t29_custom_3
          pytest -q --maxfail=1 --disable-warnings
          bandit -q -r modules || true
          safety check --full-report || true
        '''
      }
    }

    stage('DEV: Deploy') {
      when { branch 'development' }
      steps {
        sshagent(['odoo-deploy-ssh']) { 
          withCredentials([string(credentialsId: 'pg_password_dev', variable: 'PGPASSWORD'),
                          string(credentialsId: 'odoo_admin_dev', variable: 'ODOO_ADMIN_PASSWD')]) {
            sh '''
              cat > env/dev.env <<EOF
              PGHOST=dev-db.checkmk.com
              PGPORT=5432
              PGUSER=odoo
              PGPASSWORD=${PGPASSWORD}
              PGDATABASE=odoo_dev
              ODOO_ADMIN_PASSWD=${ODOO_ADMIN_PASSWD}
              ODOO_WORKERS=0
              EOF
              IMAGE_TAG=${IMAGE_TAG} scripts/deploy.sh $DEV_HOST env/dev.env
              rm -f env/dev.env
            '''
          }
        }
      }
    }

    stage('DEV: Smoke') {
      when { branch 'development' }
      steps {
        sh 'scripts/smoke_test.sh $DEV_HOST || true'
      }
    }

    // ---------- STAGING ----------
    stage('STG: Lint + Unit + Security') {
      when { anyOf { branch 'staging'; expression { return env.BRANCH_NAME?.startsWith('release/') } } }
      steps {
        sh '''
          python3 -m venv .venv
          . .venv/bin/activate
          pip install -U pip pytest pylint black isort bandit safety
          black --check . || true
          isort --check-only . || true
          pylint modules/t29_custom_1 modules/t29_custom_2 modules/t29_custom_3
          pytest -q --maxfail=1 --disable-warnings
          bandit -q -r modules || true
          safety check --full-report || true
        '''
      }
    }

    stage('STG: Deploy') {
      when { anyOf { branch 'staging'; expression { return env.BRANCH_NAME?.startsWith('release/') } } }
      steps {
        sshagent(['odoo-deploy-ssh']) {
          withCredentials([string(credentialsId: 'pg_password_stg', variable: 'PGPASSWORD'),
                          string(credentialsId: 'odoo_admin_stg', variable: 'ODOO_ADMIN_PASSWD')]) {
            sh '''
              cat > env/staging.env <<EOF
              PGHOST=staging-db.checkmk.com
              PGPORT=5432
              PGUSER=odoo
              PGPASSWORD=${PGPASSWORD}
              PGDATABASE=odoo_staging
              ODOO_ADMIN_PASSWD=${ODOO_ADMIN_PASSWD}
              ODOO_WORKERS=2
              EOF
              IMAGE_TAG=${IMAGE_TAG} scripts/deploy.sh $STG_HOST env/staging.env
              rm -f env/staging.env
            '''
          }
        }
      }
    }

    stage('STG: Integration Tests') {
      when { anyOf { branch 'staging'; expression { return env.BRANCH_NAME?.startsWith('release/') } } }
      steps {
        sh 'scripts/integration_test.sh $STG_HOST'
      }
    }

    stage('STG: Smoke Tests') {
      when { anyOf { branch 'staging'; expression { return env.BRANCH_NAME?.startsWith('release/') } } }
      steps {
        sshagent(['odoo-deploy-ssh']) {
          sh 'scripts/smoke_test.sh $STG_HOST'
        }
      }
    }

    stage('UAT Approval') {
      when { anyOf { branch 'staging'; expression { return env.BRANCH_NAME?.startsWith('release/') } } }
      steps {
        input message: 'QA & Product sign off for PRODUCTION?', ok: 'Approve'
      }
    }

    // ---------- PRODUCTION ----------
    stage('PROD: Deploy to All Nodes') {
      when { branch 'main' }
      steps {
        sshagent(['odoo-deploy-ssh']) {
          withCredentials([string(credentialsId: 'pg_password_prod', variable: 'PGPASSWORD'),
                          string(credentialsId: 'odoo_admin_prod', variable: 'ODOO_ADMIN_PASSWD')]) {
            script {
              def hosts = PROD_HOSTS.split()
              for (h in hosts) {
                sh """
                  cat > env/prod.env <<EOF
                  PGHOST=prod-db-cluster.checkmk.com
                  PGPORT=5432
                  PGUSER=odoo
                  PGPASSWORD=${PGPASSWORD}
                  PGDATABASE=odoo_prod
                  ODOO_ADMIN_PASSWD=${ODOO_ADMIN_PASSWD}
                  ODOO_WORKERS=8
                  EOF
                  IMAGE_TAG=${IMAGE_TAG} scripts/deploy.sh ${h} env/prod.env
                  rm -f env/prod.env
                """
                sh "scripts/smoke_test.sh ${h}"
              }
            }
          }
        }
      }
    }

    stage('Tag Release') {
      when { branch 'main' }
      steps {
        sh '''
          git config user.email "ci@checkmk.com"
          git config user.name "Jenkins CI"
          GIT_TAG="v1.0.0+${BUILD_VER}-${GIT_SHORT_SHA}"
          git tag -a "$GIT_TAG" -m "Release $GIT_TAG"
          git push origin "$GIT_TAG" || true
        '''
      }
    }
  }

  post {
    success { echo "Build ${env.BUILD_ID} OK" }
    failure { echo "Build ${env.BUILD_ID} FAILED" }
    always  { cleanWs() }
  }
}

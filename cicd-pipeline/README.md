# SQL Deployment CI/CD Pipeline

An end-to-end CI/CD pipeline for deploying SQL scripts to Microsoft SQL Server, orchestrated through **Jira** (ticketing & approvals) and **Jenkins** (automation & deployment).

![Pipeline Architecture](diagrams/pipeline_architecture.png)

---

## Features

- **Jira-driven workflow**: Request, review, approve, and track SQL deployments via Jira tickets
- **Automated Jenkins pipeline**: 7-stage pipeline with checkout, linting, dry run, backup, deploy, validate, and rollback
- **Multi-environment support**: Deploy to Dev, QA, Staging, or Production with environment-specific approval gates
- **Automatic rollback**: Failed deployments are automatically rolled back via script or backup restore
- **Full audit trail**: End-to-end traceability from Jira ticket → Git commit → Jenkins build → SQL Server logs
- **Notifications**: Slack, email, and Microsoft Teams alerts at every key stage
- **Security**: Credentials stored in Jenkins Credential Store / HashiCorp Vault — never in plain text

---

## Architecture

The pipeline consists of three main components:

| Component | Role | Key Responsibilities |
|-----------|------|---------------------|
| **Jira** | Ticketing & Approvals | Request creation, peer review, DBA approval, CAB approval (prod), status tracking |
| **Jenkins** | CI/CD Automation | Git checkout, SQL linting, dry run, backup, deployment, validation, rollback |
| **SQL Server** | Target Database | Receives deployments across Dev / QA / Staging / Production environments |

**Integration points:**
- Jira → Jenkins: Webhook trigger on ticket approval
- Jenkins → Jira: REST API for status updates and comments
- Jenkins → SQL Server: `sqlcmd` for script execution
- Jenkins → Vault: Credential retrieval for secure deployments

See [Architecture Diagrams](diagrams/architecture.md) for detailed Mermaid flow diagrams.

---

## Project Structure

```
cicd-pipeline/
├── README.md                              # This file
├── jenkins/
│   └── Jenkinsfile                        # Declarative pipeline (7 stages)
├── jira/
│   ├── workflow-config.json               # Jira workflow: statuses, transitions, validators
│   └── webhook-config.json                # Webhook setup: Jira → Jenkins trigger
├── scripts/
│   ├── backup.sh                          # Pre-deployment backup script
│   ├── deploy.sh                          # SQL execution script
│   ├── rollback.sh                        # Rollback script (SQL or backup restore)
│   ├── validate.sh                        # Post-deployment validation runner
│   └── validate.sql                       # SQL validation queries
├── sql/
│   ├── deploy/
│   │   ├── sample_create_table.sql        # Sample: Create Employees table
│   │   └── sample_stored_procedure.sql    # Sample: CRUD stored procedures
│   └── rollback/
│       └── rollback_create_table.sql      # Sample: Rollback for Employees table
├── diagrams/
│   ├── pipeline_architecture.png          # Visual architecture diagram
│   └── architecture.md                    # Mermaid diagrams (workflow, pipeline)
└── docs/
    ├── onboarding-guide.md                # Team onboarding documentation
    └── webhook-integration-guide.md       # Jira ↔ Jenkins integration setup
```

---

## Quick Start

### Prerequisites

- **Jenkins** (2.300+) with plugins: Pipeline, Generic Webhook Trigger, Credentials, HTTP Request
- **Jira** (Cloud or Server) with admin access to configure workflows and webhooks
- **SQL Server** (2016+) with `sqlcmd` installed on Jenkins agents
- **SQLFluff** (`pip install sqlfluff`) for static analysis
- **Git** repository access

### Step 1: Configure Jenkins

1. Install required plugins (see [Onboarding Guide](docs/onboarding-guide.md#for-jenkins-admins))
2. Add credentials:
   - `sql-server-creds` — SQL Server username/password
   - `jira-api-token` — Jira API token (Base64 of `email:token`)
   - `github-credentials` — Git repository access
3. Create a Pipeline job pointing to `cicd-pipeline/jenkins/Jenkinsfile`
4. Enable Generic Webhook Trigger with token `SQL_DEPLOY_TOKEN`

### Step 2: Configure Jira

1. Create issue type "SQL Deployment Request" with custom fields (see `jira/workflow-config.json`)
2. Import the workflow (statuses and transitions from `jira/workflow-config.json`)
3. Set up the webhook to Jenkins (see `jira/webhook-config.json`)
4. Configure automation rules for reminders and auto-close

### Step 3: Test the Pipeline

1. Create a test Jira ticket:
   - SQL Script: `cicd-pipeline/sql/deploy/sample_create_table.sql`
   - Target: `dev`
   - Branch: `main`
2. Walk through the approval workflow
3. Verify Jenkins triggers and deploys successfully

For detailed setup instructions, see the [Webhook Integration Guide](docs/webhook-integration-guide.md).

---

## Pipeline Stages

| Stage | What It Does | On Failure |
|-------|-------------|------------|
| **1. Checkout** | Pulls SQL script from Git | Build fails, Jira updated |
| **2. Static Analysis** | Runs SQLFluff lint | Build fails with lint errors |
| **3. Dry Run** | Parse-only validation against target DB | Build fails |
| **4. Backup** | Creates full database backup | Build fails |
| **5. Deploy** | Executes SQL script via `sqlcmd` | Triggers rollback |
| **6. Validate** | Runs sanity checks (DB online, no errors, disk space) | Triggers rollback |
| **7. Rollback** | Executes rollback script or restores from backup | Manual intervention |

---

## Jira Workflow

```
Open → In Review → DBA Approval → [CAB Approval] → Approved → Deploying → Deployed → Closed
                                                                    ↓
                                                                  Failed → Open (resubmit)
```

- **Non-Production** (Dev/QA/Staging): Skips CAB Approval
- **Production**: Requires CAB Approval before deployment
- **Auto-close**: Deployed tickets auto-close after 7 days if no issues

---

## Environment Configuration

Update the following in the Jenkinsfile `environment` block:

```groovy
SQL_SERVER_DEV     = 'dev-sql-server.internal,1433'
SQL_SERVER_QA      = 'qa-sql-server.internal,1433'
SQL_SERVER_STAGING = 'staging-sql-server.internal,1433'
SQL_SERVER_PROD    = 'prod-sql-server.internal,1433'
SQL_DATABASE       = 'YourDatabaseName'
JIRA_BASE_URL      = 'https://your-domain.atlassian.net'
SLACK_CHANNEL      = '#sql-deployments'
```

---

## Security

- All credentials stored in Jenkins Credential Store or HashiCorp Vault
- Webhook communication over HTTPS only
- IP whitelisting recommended between Jira and Jenkins
- Jira API tokens with minimal project-level permissions
- SQL Server accounts with deployment-only permissions
- Full audit logging across all systems

---

## Documentation

| Document | Description |
|----------|-------------|
| [Onboarding Guide](docs/onboarding-guide.md) | Getting started for developers, reviewers, DBAs, and admins |
| [Webhook Integration Guide](docs/webhook-integration-guide.md) | Detailed Jira ↔ Jenkins webhook setup |
| [Architecture Diagrams](diagrams/architecture.md) | Mermaid flow diagrams for the full pipeline |
| [Jira Workflow Config](jira/workflow-config.json) | Complete workflow definition with all statuses and transitions |
| [Webhook Config](jira/webhook-config.json) | Webhook payload and Jenkins job configuration |

---

## Contributing

1. Create a feature branch from `main`
2. Add your SQL scripts to `sql/deploy/` with a matching rollback in `sql/rollback/`
3. Test on Dev/QA before submitting for production deployment
4. Follow the [SQL script best practices](docs/onboarding-guide.md#best-practices-for-sql-scripts)

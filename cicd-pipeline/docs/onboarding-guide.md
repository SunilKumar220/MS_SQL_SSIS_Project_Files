# Onboarding Guide — SQL Deployment CI/CD Pipeline

Welcome! This guide helps you get started with the automated SQL deployment pipeline using Jira and Jenkins.

---

## Table of Contents

1. [Overview](#overview)
2. [For Developers / DBAs](#for-developers--dbas)
3. [For Reviewers](#for-reviewers)
4. [For DBA Leads](#for-dba-leads)
5. [For Jenkins Admins](#for-jenkins-admins)
6. [FAQ](#faq)

---

## Overview

This pipeline automates the deployment of SQL scripts to SQL Server through a structured approval process:

```
Developer → Peer Review → DBA Approval → [CAB Approval] → Jenkins Pipeline → SQL Server
```

**Key benefits:**
- No manual SQL execution on production servers
- Full audit trail from ticket to deployment
- Automated backup before every deployment
- Automatic rollback on failure
- Notifications at every stage

---

## For Developers / DBAs

### How to Submit a SQL Deployment Request

1. **Create a Jira ticket** (Issue Type: "SQL Deployment Request")

2. **Fill in the required fields:**

   | Field | Description | Example |
   |-------|-------------|---------|
   | Summary | Brief description of the change | "Add Employees table to Production" |
   | SQL Script Path | Path to the SQL file in the Git repo | `cicd-pipeline/sql/deploy/sample_create_table.sql` |
   | Target Environment | Where to deploy | `dev`, `qa`, `staging`, or `production` |
   | Git Branch | Branch containing the script | `feature/add-employees-table` |
   | Change Type | Type of SQL change | `DDL`, `DML`, `Stored Procedure`, etc. |
   | Rollback Script Path | (Recommended for prod) | `cicd-pipeline/sql/rollback/rollback_create_table.sql` |

3. **Attach or commit your SQL script** to the Git repository on the specified branch.

4. **Submit for review** — the ticket moves to "In Review" and a peer reviewer is assigned.

### Best Practices for SQL Scripts

- **Always include `IF EXISTS` / `IF NOT EXISTS` guards** — make scripts idempotent
- **Provide a rollback script** for production deployments
- **Test on Dev/QA first** before requesting production deployment
- **Include comments** with ticket ID, author, date, and description
- **Avoid breaking changes** — use additive changes where possible (add columns, don't rename/drop)

### What Happens After You Submit

```
You submit → Peer Review → DBA Approves → Jenkins runs automatically:
  1. Checks out your SQL from Git
  2. Runs static analysis (SQLFluff)
  3. Does a dry run (parse only)
  4. Takes a database backup
  5. Executes your SQL script
  6. Runs validation checks
  → Success: Ticket marked "Deployed"
  → Failure: Automatic rollback, ticket marked "Failed" and reassigned to you
```

---

## For Reviewers

### What to Check During Peer Review

- [ ] SQL syntax is correct
- [ ] No security issues (SQL injection risks, exposed credentials)
- [ ] Performance considerations (missing indexes, full table scans)
- [ ] Idempotency — script can be run multiple times safely
- [ ] Rollback script is provided (required for production)
- [ ] Script includes proper comments and documentation
- [ ] Change type matches the actual SQL content

### How to Approve/Reject

- **Approve**: Transition ticket to "DBA Approval"
- **Reject**: Transition back to "Open" with a comment explaining what needs to be fixed

---

## For DBA Leads

### Approval Responsibilities

- Verify the SQL change is appropriate for the target environment
- Check for potential impact on existing data and performance
- Ensure rollback strategy is adequate
- For production: Coordinate with CAB if required

### Approval Flow

- **Non-Production** (Dev/QA/Staging): DBA approval → Auto-triggers Jenkins pipeline
- **Production**: DBA approval → CAB approval → Auto-triggers Jenkins pipeline

---

## For Jenkins Admins

### Initial Setup Checklist

- [ ] Install required Jenkins plugins:
  - Generic Webhook Trigger Plugin
  - Pipeline Plugin
  - Credentials Plugin
  - HTTP Request Plugin
  - Slack Notification Plugin (optional)
  - Email Extension Plugin
- [ ] Configure credentials:
  - `sql-server-creds` — SQL Server login
  - `jira-api-token` — Jira API token
  - `github-credentials` — Git repository access
- [ ] Create the `sql-deployment-pipeline` job
- [ ] Configure webhook trigger with token `SQL_DEPLOY_TOKEN`
- [ ] Set up environment variables for SQL Server connection strings
- [ ] Install `sqlcmd` on Jenkins agents
- [ ] Install `sqlfluff` (pip install sqlfluff) on Jenkins agents
- [ ] Test the full pipeline with a Dev deployment

### Monitoring

- Check the Jenkins dashboard for build history
- Review build logs for any warnings
- Monitor backup disk space on SQL Server
- Check Slack/email notifications are being delivered

---

## FAQ

**Q: Can I deploy the same script to multiple environments?**
A: Create separate Jira tickets for each environment. This ensures proper approval for each deployment.

**Q: What if my deployment fails?**
A: The pipeline will automatically attempt to rollback. Your Jira ticket will be marked "Failed" and reassigned to you. Fix the issue and resubmit.

**Q: Do I need a rollback script for Dev/QA?**
A: Recommended but not required. For production, a rollback script is strongly recommended.

**Q: How long does a deployment take?**
A: Typically 2-5 minutes depending on script complexity. The backup stage may take longer for large databases.

**Q: Can I bypass the approval process for urgent fixes?**
A: No. All deployments must go through the approval workflow. For emergencies, escalate to the DBA team lead who can fast-track approvals.

**Q: Where are backups stored?**
A: Backups are stored on the SQL Server at `/var/opt/mssql/backups/`. Each backup is named with the database, ticket ID, and timestamp.

**Q: How do I check the status of my deployment?**
A: Check your Jira ticket — it will be updated automatically by Jenkins with the deployment status and build link.

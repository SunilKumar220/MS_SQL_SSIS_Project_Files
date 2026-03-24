# Webhook Integration Guide — Jira ↔ Jenkins

This guide walks you through setting up the bidirectional integration between Jira and Jenkins for the SQL Deployment CI/CD Pipeline.

---

## Overview

```
┌─────────────┐     Webhook (on Approved)     ┌─────────────────┐
│    JIRA      │ ──────────────────────────────►│     JENKINS      │
│              │                                │                  │
│              │◄────── REST API (status) ──────│                  │
└─────────────┘                                └─────────────────┘
```

| Direction | Mechanism | Purpose |
|-----------|-----------|---------|
| Jira → Jenkins | Webhook (HTTP POST) | Trigger pipeline when ticket is approved |
| Jenkins → Jira | REST API (HTTP POST/PUT) | Update ticket status, add comments |

---

## Part 1: Jira → Jenkins (Webhook Trigger)

### 1.1 Jenkins Prerequisites

1. **Install the Generic Webhook Trigger Plugin**
   - Go to **Jenkins > Manage Jenkins > Manage Plugins > Available**
   - Search for "Generic Webhook Trigger Plugin"
   - Install and restart Jenkins

2. **Create the Pipeline Job**
   - Go to **Jenkins > New Item > Pipeline**
   - Name: `sql-deployment-pipeline`

3. **Configure Build Trigger**
   - In the job configuration, under **Build Triggers**:
     - Check **Generic Webhook Trigger**
     - Set **Token**: `SQL_DEPLOY_TOKEN`
   
4. **Map Webhook Parameters**

   Add the following **Post content parameters** (JSONPath expressions):

   | Variable | Expression | Description |
   |----------|-----------|-------------|
   | `JIRA_TICKET_ID` | `$.jira_ticket_id` | Jira issue key |
   | `SQL_SCRIPT_PATH` | `$.sql_script_path` | Path to SQL script in repo |
   | `TARGET_ENV` | `$.target_env` | Target environment |
   | `GIT_BRANCH` | `$.git_branch` | Git branch name |
   | `ROLLBACK_SCRIPT_PATH` | `$.rollback_script_path` | Rollback script path |

5. **Set Pipeline Source**
   - Under **Pipeline**:
     - Definition: **Pipeline script from SCM**
     - SCM: **Git**
     - Repository URL: `https://github.com/SunilKumar220/MS_SQL_SSIS_Project_Files.git`
     - Script Path: `cicd-pipeline/jenkins/Jenkinsfile`

### 1.2 Jira Webhook Setup

1. **Navigate to Webhooks**
   - Go to **Jira Admin > System > WebHooks** (or `/plugins/servlet/webhooks`)

2. **Create New Webhook**
   - **Name**: `Jenkins SQL Deployment Trigger`
   - **URL**: `https://<your-jenkins-server>/generic-webhook-trigger/invoke?token=SQL_DEPLOY_TOKEN`
   - **Events**: Check `Issue > Updated`
   - **JQL Filter**: 
     ```
     project = SQLDEP AND status CHANGED TO "Approved"
     ```
   - **Exclude body**: Unchecked (we need the payload)

3. **Test the Webhook**
   - Create a test ticket and move it through the workflow to "Approved"
   - Check Jenkins for a triggered build
   - Verify parameters were correctly passed

### 1.3 Jira Cloud (Atlassian) Webhook Alternative

If using **Jira Cloud with Atlassian Automation**:

1. Go to **Project Settings > Automation > Create Rule**
2. **Trigger**: When status changes to "Approved"
3. **Action**: Send web request
   ```
   URL:    https://<jenkins-server>/generic-webhook-trigger/invoke?token=SQL_DEPLOY_TOKEN
   Method: POST
   Headers:
     Content-Type: application/json
   Body:
     {
       "jira_ticket_id": "{{issue.key}}",
       "sql_script_path": "{{issue.SQL_Script_Path}}",
       "target_env": "{{issue.Target_Environment}}",
       "git_branch": "{{issue.Git_Branch}}",
       "rollback_script_path": "{{issue.Rollback_Script_Path}}",
       "reporter": "{{issue.reporter.displayName}}",
       "summary": "{{issue.summary}}"
     }
   ```

---

## Part 2: Jenkins → Jira (Status Updates)

### 2.1 Jenkins Credentials Setup

1. **Create Jira API Token**
   - Go to https://id.atlassian.com/manage-profile/security/api-tokens
   - Click **Create API token**
   - Name: `Jenkins CI/CD Integration`
   - Copy the token

2. **Store in Jenkins Credentials**
   - Go to **Jenkins > Manage Jenkins > Manage Credentials**
   - Add new credential:
     - **Kind**: Username with password
     - **ID**: `jira-api-token`
     - **Username**: Your Jira email address
     - **Password**: The API token from step 1

3. **Store SQL Server Credentials**
   - Add another credential:
     - **Kind**: Username with password
     - **ID**: `sql-server-creds`
     - **Username**: SQL Server login
     - **Password**: SQL Server password

### 2.2 How Jenkins Updates Jira

The Jenkinsfile uses the Jira REST API v3 to:

1. **Transition tickets** between statuses:
   ```
   POST /rest/api/3/issue/{ticketId}/transitions
   Body: {"transition": {"id": "<transition_id>"}}
   ```

2. **Add comments** with build details:
   ```
   POST /rest/api/3/issue/{ticketId}/comment
   Body: {"body": {"type": "doc", "version": 1, "content": [...]}}
   ```

These calls are made in the Jenkinsfile's helper functions: `updateJiraStatus()` and `addJiraComment()`.

---

## Part 3: Security Best Practices

| Practice | How to Implement |
|----------|-----------------|
| HTTPS only | Use TLS for all webhook and API communication |
| Token-based auth | Use Jenkins webhook tokens and Jira API tokens (never plain passwords) |
| IP whitelisting | Restrict webhook endpoints to known Jira/Jenkins IPs |
| Minimal permissions | Jira API token should have only project-level access |
| Secret management | Store all credentials in Jenkins Credential Store or HashiCorp Vault |
| Audit logging | Enable Jenkins audit trail plugin; Jira tracks all transitions |
| Webhook validation | Validate incoming webhook payloads (check required fields) |

---

## Part 4: Troubleshooting

| Issue | Solution |
|-------|----------|
| Webhook not firing | Check JQL filter matches, verify webhook URL is reachable from Jira |
| Jenkins build not triggered | Verify token in URL matches Jenkins job token; check Generic Webhook Trigger logs |
| Parameters not mapped | Check JSONPath expressions; use the "Test" button in Generic Webhook Trigger |
| Jira status update fails | Verify API token credentials; check transition names match workflow |
| 403 Forbidden on Jira API | Ensure the API token user has permission on the project |
| Connection timeout | Check network/firewall rules between Jira and Jenkins servers |

---

## Part 5: Testing the Full Integration

1. **Create a test Jira ticket** with:
   - SQL Script Path: `cicd-pipeline/sql/deploy/sample_create_table.sql`
   - Target Environment: `dev`
   - Git Branch: `main`

2. **Walk through the workflow**:
   - Submit for Review → Approve Review → DBA Approve

3. **Verify Jenkins pipeline triggers** and check:
   - All parameters received correctly
   - Pipeline stages execute in order
   - Jira ticket updated with build URL and status

4. **Check notifications** (Slack/Email) are received at key stages.

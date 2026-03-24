# SQL Deployment CI/CD Pipeline — Architecture Diagrams

## End-to-End Pipeline Flow

```mermaid
flowchart TB
    subgraph JIRA["JIRA (Ticketing & Approvals)"]
        direction TB
        J1[Developer Raises Ticket<br/>SQL script + target env + rollback]
        J2[Peer Review<br/>Reviewer validates SQL script]
        J3[DBA / Lead Approval<br/>Tech lead approves deployment]
        J4[CAB Approval<br/>Production only — Change Advisory Board]
        J5[Ticket: Approved]
        J6[Ticket: Deploying]
        J7[Ticket: Deployed / Closed]
        J8[Ticket: Failed]

        J1 --> J2
        J2 -->|Approved| J3
        J2 -->|Rejected| J1
        J3 -->|Non-Prod| J5
        J3 -->|Prod| J4
        J3 -->|Rejected| J1
        J4 -->|Approved| J5
        J4 -->|Rejected| J1
    end

    subgraph JENKINS["JENKINS (CI/CD Pipeline)"]
        direction TB
        K1[Stage 1: Checkout<br/>Pull SQL from Git repo]
        K2[Stage 2: Static Analysis<br/>SQLFluff / tsqllint]
        K3[Stage 3: Dry Run<br/>Parse mode — preview changes]
        K4[Stage 4: Backup<br/>Snapshot DB before deploy]
        K5[Stage 5: Deploy<br/>Execute via sqlcmd / Flyway]
        K6[Stage 6: Validate<br/>Row counts, schema diff, smoke queries]
        K7[Stage 7: Rollback<br/>On failure only]

        K1 --> K2 --> K3 --> K4 --> K5 --> K6
        K5 -.->|On Failure| K7
        K6 -.->|Validation Failed| K7
    end

    subgraph INFRA["INFRASTRUCTURE"]
        direction TB
        I1[(Git Repository<br/>SQL scripts, Jenkinsfile)]
        I2[(SQL Server<br/>Dev / QA / Staging / Prod)]
        I3[Credentials Vault<br/>HashiCorp Vault / Jenkins]
        I4[Notifications<br/>Slack / Email / Teams]
        I5[Audit Trail<br/>Full traceability]
    end

    J5 -->|Webhook trigger| K1
    K1 --> I1
    K4 --> I2
    K5 --> I2
    K3 --> I3
    K6 -->|Success| J7
    K6 -->|Failure| J8
    K7 --> I2
    K6 --> I4
    K6 --> I5
    J6 -.-> JENKINS
```

## Jira Workflow State Machine

```mermaid
stateDiagram-v2
    [*] --> Open: Developer creates ticket

    Open --> InReview: Submit for Review
    InReview --> DBAApproval: Peer Approves
    InReview --> Open: Peer Rejects

    DBAApproval --> CABApproval: DBA Approves (Prod)
    DBAApproval --> Approved: DBA Approves (Non-Prod)
    DBAApproval --> Open: DBA Rejects

    CABApproval --> Approved: CAB Approves
    CABApproval --> Open: CAB Rejects

    Approved --> Deploying: Jenkins Webhook Trigger

    Deploying --> Deployed: Success
    Deploying --> Failed: Failure
    Deploying --> RolledBack: Rollback Executed

    Deployed --> Closed: Manual or Auto-Close (7 days)
    Failed --> Open: Developer Resubmits
    RolledBack --> Open: Developer Resubmits

    state InReview {
        [*] --> ReviewingScript
        ReviewingScript --> CheckingPerformance
        CheckingPerformance --> CheckingSecurity
        CheckingSecurity --> [*]
    }
```

## Jenkins Pipeline Stages Detail

```mermaid
flowchart LR
    subgraph Checkout
        A1[Pull SQL from Git]
        A2[Verify script exists]
        A3[Verify rollback script]
    end

    subgraph Analysis["Static Analysis"]
        B1[Run SQLFluff lint]
        B2[Check for errors]
        B3[Archive results]
    end

    subgraph DryRun["Dry Run"]
        C1[Parse-only mode]
        C2[Syntax validation]
    end

    subgraph Backup
        D1[Create DB snapshot]
        D2[Store backup ref]
    end

    subgraph Deploy
        E1[Execute SQL via sqlcmd]
        E2[Log output]
    end

    subgraph Validate
        F1[DB online check]
        F2[Transaction check]
        F3[Error log check]
        F4[Disk space check]
    end

    subgraph Rollback
        G1[Execute rollback script]
        G2[Or: restore from backup]
    end

    Checkout --> Analysis --> DryRun --> Backup --> Deploy --> Validate
    Deploy -.->|Failure| Rollback
    Validate -.->|Failed| Rollback
```

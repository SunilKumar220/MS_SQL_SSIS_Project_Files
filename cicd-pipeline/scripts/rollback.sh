#!/usr/bin/env bash
# ============================================================================
# rollback.sh — SQL Rollback Script
#
# Usage:
#   ./rollback.sh <SERVER> <DATABASE> <USERNAME> <PASSWORD> <ROLLBACK_SCRIPT> [BACKUP_FILE]
#
# Example (script-based rollback):
#   ./rollback.sh "dev-sql-server,1433" "MyDB" "sa" "P@ssw0rd" "sql/rollback/rollback_create_table.sql"
#
# Example (backup restore):
#   ./rollback.sh "dev-sql-server,1433" "MyDB" "sa" "P@ssw0rd" "" "MyDB_pre_SQLDEP-001_20260324.bak"
#
# Supports two rollback strategies:
#   1. Execute a rollback SQL script (preferred)
#   2. Restore from a pre-deployment backup
# ============================================================================

set -euo pipefail

# --- Arguments ---
SERVER="${1:?Usage: $0 <SERVER> <DATABASE> <USERNAME> <PASSWORD> <ROLLBACK_SCRIPT> [BACKUP_FILE]}"
DATABASE="${2:?Missing DATABASE}"
USERNAME="${3:?Missing USERNAME}"
PASSWORD="${4:?Missing PASSWORD}"
ROLLBACK_SCRIPT="${5:-}"
BACKUP_FILE="${6:-}"

echo "============================================"
echo " Rollback Execution"
echo "============================================"
echo " Server   : ${SERVER}"
echo " Database : ${DATABASE}"
echo " Timestamp: $(date -u +"%Y-%m-%d %H:%M:%S UTC")"
echo "============================================"

# --- Strategy 1: Rollback SQL Script ---
if [ -n "${ROLLBACK_SCRIPT}" ] && [ -f "${ROLLBACK_SCRIPT}" ]; then
    echo ""
    echo "Strategy: Execute rollback SQL script"
    echo "Script  : ${ROLLBACK_SCRIPT}"
    echo ""

    sqlcmd \
        -S "${SERVER}" \
        -d "${DATABASE}" \
        -U "${USERNAME}" \
        -P "${PASSWORD}" \
        -i "${ROLLBACK_SCRIPT}" \
        -b \
        -e

    ROLLBACK_EXIT_CODE=$?

    if [ ${ROLLBACK_EXIT_CODE} -eq 0 ]; then
        echo ""
        echo "Rollback script executed successfully."
        exit 0
    else
        echo ""
        echo "ERROR: Rollback script failed with exit code ${ROLLBACK_EXIT_CODE}"
        echo "Consider restoring from backup instead."
        exit 1
    fi

# --- Strategy 2: Restore from Backup ---
elif [ -n "${BACKUP_FILE}" ]; then
    BACKUP_DIR="/var/opt/mssql/backups"
    BACKUP_PATH="${BACKUP_DIR}/${BACKUP_FILE}"

    echo ""
    echo "Strategy: Restore from backup"
    echo "Backup  : ${BACKUP_FILE}"
    echo ""
    echo "WARNING: This will replace the entire database with the backup!"
    echo ""

    # Set database to single-user mode, restore, then back to multi-user
    sqlcmd \
        -S "${SERVER}" \
        -d "master" \
        -U "${USERNAME}" \
        -P "${PASSWORD}" \
        -Q "
            ALTER DATABASE [${DATABASE}] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;

            RESTORE DATABASE [${DATABASE}]
            FROM DISK = N'${BACKUP_PATH}'
            WITH REPLACE, RECOVERY,
                 STATS = 10;

            ALTER DATABASE [${DATABASE}] SET MULTI_USER;
        " \
        -b

    RESTORE_EXIT_CODE=$?

    if [ ${RESTORE_EXIT_CODE} -eq 0 ]; then
        echo ""
        echo "Database restored successfully from backup: ${BACKUP_FILE}"
        exit 0
    else
        echo ""
        echo "ERROR: Restore failed with exit code ${RESTORE_EXIT_CODE}"
        echo "Manual intervention required!"
        exit 1
    fi

else
    echo ""
    echo "ERROR: No rollback script or backup file provided."
    echo "Usage:"
    echo "  Script rollback:  $0 <SERVER> <DB> <USER> <PASS> <ROLLBACK_SCRIPT>"
    echo "  Backup restore:   $0 <SERVER> <DB> <USER> <PASS> '' <BACKUP_FILE>"
    exit 1
fi

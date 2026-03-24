#!/usr/bin/env bash
# ============================================================================
# backup.sh — Pre-Deployment Database Backup Script
#
# Usage:
#   ./backup.sh <SERVER> <DATABASE> <USERNAME> <PASSWORD> <TICKET_ID>
#
# Example:
#   ./backup.sh "dev-sql-server.internal,1433" "MyDB" "sa" "P@ssw0rd" "SQLDEP-001"
#
# This script creates a full database backup before deployment.
# The backup file is named: <DATABASE>_pre_<TICKET_ID>_<TIMESTAMP>.bak
# ============================================================================

set -euo pipefail

# --- Arguments ---
SERVER="${1:?Usage: $0 <SERVER> <DATABASE> <USERNAME> <PASSWORD> <TICKET_ID>}"
DATABASE="${2:?Missing DATABASE}"
USERNAME="${3:?Missing USERNAME}"
PASSWORD="${4:?Missing PASSWORD}"
TICKET_ID="${5:?Missing TICKET_ID}"

# --- Variables ---
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_DIR="/var/opt/mssql/backups"
BACKUP_FILE="${DATABASE}_pre_${TICKET_ID}_${TIMESTAMP}.bak"
BACKUP_PATH="${BACKUP_DIR}/${BACKUP_FILE}"

echo "============================================"
echo " Pre-Deployment Backup"
echo "============================================"
echo " Server   : ${SERVER}"
echo " Database : ${DATABASE}"
echo " Ticket   : ${TICKET_ID}"
echo " Backup   : ${BACKUP_FILE}"
echo " Timestamp: $(date -u +"%Y-%m-%d %H:%M:%S UTC")"
echo "============================================"

# --- Execute Backup ---
echo ""
echo "Starting backup..."

sqlcmd \
    -S "${SERVER}" \
    -d "master" \
    -U "${USERNAME}" \
    -P "${PASSWORD}" \
    -Q "
        BACKUP DATABASE [${DATABASE}]
        TO DISK = N'${BACKUP_PATH}'
        WITH FORMAT, INIT,
             NAME = N'Pre-deployment backup for ${TICKET_ID}',
             SKIP, NOREWIND, NOUNLOAD,
             STATS = 10;
    " \
    -b

BACKUP_EXIT_CODE=$?

if [ ${BACKUP_EXIT_CODE} -eq 0 ]; then
    echo ""
    echo "Backup completed successfully: ${BACKUP_FILE}"
    echo "BACKUP_FILE=${BACKUP_FILE}" > /tmp/backup_info.env
    exit 0
else
    echo ""
    echo "ERROR: Backup failed with exit code ${BACKUP_EXIT_CODE}"
    exit 1
fi

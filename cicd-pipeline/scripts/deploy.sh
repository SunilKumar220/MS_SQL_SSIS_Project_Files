#!/usr/bin/env bash
# ============================================================================
# deploy.sh — SQL Script Deployment Script
#
# Usage:
#   ./deploy.sh <SERVER> <DATABASE> <USERNAME> <PASSWORD> <SQL_SCRIPT>
#
# Example:
#   ./deploy.sh "dev-sql-server.internal,1433" "MyDB" "sa" "P@ssw0rd" "sql/deploy/sample_create_table.sql"
#
# Executes a SQL script against the target SQL Server instance.
# ============================================================================

set -euo pipefail

# --- Arguments ---
SERVER="${1:?Usage: $0 <SERVER> <DATABASE> <USERNAME> <PASSWORD> <SQL_SCRIPT>}"
DATABASE="${2:?Missing DATABASE}"
USERNAME="${3:?Missing USERNAME}"
PASSWORD="${4:?Missing PASSWORD}"
SQL_SCRIPT="${5:?Missing SQL_SCRIPT}"

# --- Validate ---
if [ ! -f "${SQL_SCRIPT}" ]; then
    echo "ERROR: SQL script not found: ${SQL_SCRIPT}"
    exit 1
fi

echo "============================================"
echo " SQL Deployment"
echo "============================================"
echo " Server   : ${SERVER}"
echo " Database : ${DATABASE}"
echo " Script   : ${SQL_SCRIPT}"
echo " Timestamp: $(date -u +"%Y-%m-%d %H:%M:%S UTC")"
echo "============================================"

# --- Deploy ---
echo ""
echo "Executing SQL script..."

OUTPUT_LOG="/tmp/deploy_output_$(date +%s).log"

sqlcmd \
    -S "${SERVER}" \
    -d "${DATABASE}" \
    -U "${USERNAME}" \
    -P "${PASSWORD}" \
    -i "${SQL_SCRIPT}" \
    -b \
    -e \
    -o "${OUTPUT_LOG}"

DEPLOY_EXIT_CODE=$?

echo ""
echo "--- Deployment Output ---"
cat "${OUTPUT_LOG}"
echo "--- End Output ---"

if [ ${DEPLOY_EXIT_CODE} -eq 0 ]; then
    echo ""
    echo "Deployment completed successfully."
    exit 0
else
    echo ""
    echo "ERROR: Deployment failed with exit code ${DEPLOY_EXIT_CODE}"
    exit 1
fi

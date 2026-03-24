#!/usr/bin/env bash
# ============================================================================
# validate.sh — Post-Deployment Validation Script
#
# Usage:
#   ./validate.sh <SERVER> <DATABASE> <USERNAME> <PASSWORD> [VALIDATION_SQL]
#
# Example:
#   ./validate.sh "dev-sql-server,1433" "MyDB" "sa" "P@ssw0rd"
#   ./validate.sh "dev-sql-server,1433" "MyDB" "sa" "P@ssw0rd" "scripts/validate.sql"
#
# Runs post-deployment validation queries. If no custom validation SQL is
# provided, it runs the default validation script.
# ============================================================================

set -euo pipefail

# --- Arguments ---
SERVER="${1:?Usage: $0 <SERVER> <DATABASE> <USERNAME> <PASSWORD> [VALIDATION_SQL]}"
DATABASE="${2:?Missing DATABASE}"
USERNAME="${3:?Missing USERNAME}"
PASSWORD="${4:?Missing PASSWORD}"
VALIDATION_SQL="${5:-cicd-pipeline/scripts/validate.sql}"

echo "============================================"
echo " Post-Deployment Validation"
echo "============================================"
echo " Server    : ${SERVER}"
echo " Database  : ${DATABASE}"
echo " Script    : ${VALIDATION_SQL}"
echo " Timestamp : $(date -u +"%Y-%m-%d %H:%M:%S UTC")"
echo "============================================"

# --- Validate ---
if [ ! -f "${VALIDATION_SQL}" ]; then
    echo "ERROR: Validation script not found: ${VALIDATION_SQL}"
    exit 1
fi

OUTPUT_LOG="/tmp/validation_output_$(date +%s).log"

echo ""
echo "Running validation queries..."

sqlcmd \
    -S "${SERVER}" \
    -d "${DATABASE}" \
    -U "${USERNAME}" \
    -P "${PASSWORD}" \
    -i "${VALIDATION_SQL}" \
    -b \
    -o "${OUTPUT_LOG}"

VALIDATE_EXIT_CODE=$?

echo ""
echo "--- Validation Output ---"
cat "${OUTPUT_LOG}"
echo "--- End Output ---"

# Check for VALIDATION_FAILED marker in output
if grep -q "VALIDATION_FAILED" "${OUTPUT_LOG}"; then
    echo ""
    echo "RESULT: Post-deployment validation FAILED"
    echo "Review the output above for details."
    exit 1
elif [ ${VALIDATE_EXIT_CODE} -ne 0 ]; then
    echo ""
    echo "RESULT: Validation script encountered an error (exit code: ${VALIDATE_EXIT_CODE})"
    exit 1
else
    echo ""
    echo "RESULT: All validation checks PASSED"
    exit 0
fi

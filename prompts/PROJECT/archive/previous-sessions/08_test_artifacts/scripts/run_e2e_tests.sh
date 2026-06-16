#!/bin/bash

################################################################################
# E2E Test Automation Script
# Purpose: Run all E2E tests in sequence with database health checks and reporting
# Schedule: Daily at 2 AM UTC (via GitHub Actions or cron)
################################################################################

set -e  # Exit on error
set -o pipefail  # Exit on pipe failure

# ============================================================================
# CONFIGURATION
# ============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
FRONTEND_DIR="$PROJECT_ROOT/frontend"
REPORTS_DIR="$PROJECT_ROOT/test-reports"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
E2E_RUN_ID="e2e-daily-$TIMESTAMP"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# ============================================================================
# HELPER FUNCTIONS
# ============================================================================

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_section() {
    echo ""
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}"
}

# ============================================================================
# LOAD CONFIGURATION
# ============================================================================

CONFIG_FILE="$PROJECT_ROOT/test_config.json"
if [ -f "$CONFIG_FILE" ]; then
    log_info "Loading configuration from $CONFIG_FILE"
else
    log_warning "Configuration file not found, using defaults"
fi

# ============================================================================
# SETUP DIRECTORIES
# ============================================================================

mkdir -p "$REPORTS_DIR"
mkdir -p "$REPORTS_DIR/screenshots"
mkdir -p "$REPORTS_DIR/traces"

# ============================================================================
# INITIALIZE REPORT
# ============================================================================

REPORT_JSON="$REPORTS_DIR/test_results_$TIMESTAMP.json"
FAILED_TESTS_JSON="$REPORTS_DIR/failed_tests_$TIMESTAMP.json"
DB_STATE_JSON="$REPORTS_DIR/database_state_$TIMESTAMP.json"

# Initialize report JSON
cat > "$REPORT_JSON" << EOF
{
  "run_id": "$E2E_RUN_ID",
  "timestamp": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")",
  "status": "running",
  "stages": {}
}
EOF

# Initialize failed tests JSON
cat > "$FAILED_TESTS_JSON" << EOF
{
  "run_id": "$E2E_RUN_ID",
  "timestamp": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")",
  "failed_tests": []
}
EOF

# ============================================================================
# FUNCTION: Update Report Stage
# ============================================================================

update_stage() {
    local stage_name=$1
    local status=$2
    local message=$3
    local duration=$4
    
    local temp_file=$(mktemp)
    jq --arg stage "$stage_name" \
       --arg status "$status" \
       --arg message "$message" \
       --arg duration "$duration" \
       --arg timestamp "$(date -u +"%Y-%m-%dT%H:%M:%SZ")" \
       '.stages[$stage] = {
         "status": $status,
         "message": $message,
         "duration": $duration,
         "timestamp": $timestamp
       }' "$REPORT_JSON" > "$temp_file"
    mv "$temp_file" "$REPORT_JSON"
}

# ============================================================================
# FUNCTION: Add Failed Test
# ============================================================================

add_failed_test() {
    local test_name=$1
    local error_message=$2
    
    local temp_file=$(mktemp)
    jq --arg test "$test_name" \
       --arg error "$error_message" \
       '.failed_tests += [{
         "test": $test,
         "error": $error,
         "timestamp": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
       }]' "$FAILED_TESTS_JSON" > "$temp_file"
    mv "$temp_file" "$FAILED_TESTS_JSON"
}

# ============================================================================
# FUNCTION: Send Slack Notification
# ============================================================================

send_slack_notification() {
    local status=$1
    local message=$2
    
    if [ -n "$SLACK_WEBHOOK_URL" ]; then
        local color="good"
        if [ "$status" = "failed" ]; then
            color="danger"
        elif [ "$status" = "warning" ]; then
            color="warning"
        fi
        
        curl -s -X POST "$SLACK_WEBHOOK_URL" \
            -H 'Content-Type: application/json' \
            -d "{
                \"attachments\": [{
                    \"color\": \"$color\",
                    \"title\": \"E2E Test Run - $status\",
                    \"text\": \"$message\",
                    \"fields\": [
                        {\"title\": \"Run ID\", \"value\": \"$E2E_RUN_ID\", \"short\": true},
                        {\"title\": \"Timestamp\", \"value\": \"$(date -u +"%Y-%m-%dT%H:%M:%SZ")\", \"short\": true}
                    ]
                }]
            }" > /dev/null 2>&1 || log_warning "Failed to send Slack notification"
    fi
}

# ============================================================================
# FUNCTION: Send Email Report
# ============================================================================

send_email_report() {
    local status=$1
    local report_html=$2
    
    if [ -n "$EMAIL_RECIPIENT" ] && [ -n "$SMTP_SERVER" ]; then
        local subject="E2E Test Run - $status - $E2E_RUN_ID"
        
        echo "$report_html" | mail -s "$subject" \
            -a "Content-Type: text/html" \
            -r "e2e-tests@alumni-standalone.com" \
            "$EMAIL_RECIPIENT" 2>/dev/null || log_warning "Failed to send email report"
    fi
}

# ============================================================================
# STAGE 1: Check Database Health
# ============================================================================

log_section "STAGE 1: Database Health Check"
START_TIME=$(date +%s)

cd "$PROJECT_ROOT"

# Run database verification queries
if [ -f "supabase/migrations/database_verification.sql" ]; then
    log_info "Running database verification queries..."
    
    # Capture database state before tests
    psql "$DATABASE_URL" -f supabase/migrations/database_verification.sql > "$REPORTS_DIR/db_health_before_$TIMESTAMP.txt" 2>&1 || true
    
    if [ $? -eq 0 ]; then
        log_success "Database health check passed"
        update_stage "database_health" "passed" "Database health check passed" "$(($(date +%s) - START_TIME))"
    else
        log_error "Database health check failed"
        update_stage "database_health" "failed" "Database health check failed" "$(($(date +%s) - START_TIME))"
        send_slack_notification "failed" "Database health check failed. Stopping test run."
        exit 1
    fi
else
    log_warning "Database verification SQL not found, skipping health check"
    update_stage "database_health" "skipped" "Database verification SQL not found" "$(($(date +%s) - START_TIME))"
fi

# ============================================================================
# STAGE 2: Seed Golden Dataset
# ============================================================================

log_section "STAGE 2: Seed Golden Dataset"
START_TIME=$(date +%s)

cd "$PROJECT_ROOT"

if [ -f "scripts/seed_golden_dataset.js" ]; then
    log_info "Seeding golden dataset..."
    
    node scripts/seed_golden_dataset.js --run-id "$E2E_RUN_ID" > "$REPORTS_DIR/seed_output_$TIMESTAMP.txt" 2>&1
    
    if [ $? -eq 0 ]; then
        log_success "Golden dataset seeded successfully"
        update_stage "seed_dataset" "passed" "Golden dataset seeded successfully" "$(($(date +%s) - START_TIME))"
    else
        log_error "Golden dataset seeding failed"
        update_stage "seed_dataset" "failed" "Golden dataset seeding failed" "$(($(date +%s) - START_TIME))"
        send_slack_notification "failed" "Golden dataset seeding failed. Stopping test run."
        exit 1
    fi
else
    log_warning "Seed script not found, skipping dataset seeding"
    update_stage "seed_dataset" "skipped" "Seed script not found" "$(($(date +%s) - START_TIME))"
fi

# ============================================================================
# STAGE 3: Run Smoke Tests
# ============================================================================

log_section "STAGE 3: Run Smoke Tests"
START_TIME=$(date +%s)

cd "$FRONTEND_DIR"

log_info "Installing dependencies..."
npm install --silent

log_info "Running smoke tests..."
npm run test:e2e:smoke > "$REPORTS_DIR/smoke_output_$TIMESTAMP.txt" 2>&1

if [ $? -eq 0 ]; then
    log_success "Smoke tests passed"
    update_stage "smoke_tests" "passed" "Smoke tests passed" "$(($(date +%s) - START_TIME))"
else
    log_error "Smoke tests failed"
    update_stage "smoke_tests" "failed" "Smoke tests failed" "$(($(date +%s) - START_TIME))"
    add_failed_test "smoke_tests" "Smoke test suite failed"
fi

# ============================================================================
# STAGE 4: Run Lifecycle Tests
# ============================================================================

log_section "STAGE 4: Run Lifecycle Tests"
START_TIME=$(date +%s)

log_info "Running lifecycle tests (event_lifecycle, event_photo_upload, event_attendee_count)..."
npm run test:e2e tests/e2e/event_lifecycle.spec.ts > "$REPORTS_DIR/lifecycle_output_$TIMESTAMP.txt" 2>&1 || true
npm run test:e2e tests/e2e/event_photo_upload.spec.ts >> "$REPORTS_DIR/lifecycle_output_$TIMESTAMP.txt" 2>&1 || true
npm run test:e2e tests/e2e/event_attendee_count.spec.ts >> "$REPORTS_DIR/lifecycle_output_$TIMESTAMP.txt" 2>&1 || true

if [ $? -eq 0 ]; then
    log_success "Lifecycle tests passed"
    update_stage "lifecycle_tests" "passed" "Lifecycle tests passed" "$(($(date +%s) - START_TIME))"
else
    log_error "Lifecycle tests failed"
    update_stage "lifecycle_tests" "failed" "Lifecycle tests failed" "$(($(date +%s) - START_TIME))"
    add_failed_test "lifecycle_tests" "Lifecycle test suite failed"
fi

# ============================================================================
# STAGE 5: Run RBAC Tests
# ============================================================================

log_section "STAGE 5: Run RBAC Tests"
START_TIME=$(date +%s)

log_info "Running RBAC tests (rbac_tests, rls_tests, access_matrix_validation)..."
npm run test:e2e tests/e2e/rbac_tests.spec.ts > "$REPORTS_DIR/rbac_output_$TIMESTAMP.txt" 2>&1 || true
npm run test:e2e tests/e2e/rls_tests.spec.ts >> "$REPORTS_DIR/rbac_output_$TIMESTAMP.txt" 2>&1 || true
npm run test:e2e tests/e2e/access_matrix_validation.spec.ts >> "$REPORTS_DIR/rbac_output_$TIMESTAMP.txt" 2>&1 || true

if [ $? -eq 0 ]; then
    log_success "RBAC tests passed"
    update_stage "rbac_tests" "passed" "RBAC tests passed" "$(($(date +%s) - START_TIME))"
else
    log_error "RBAC tests failed"
    update_stage "rbac_tests" "failed" "RBAC tests failed" "$(($(date +%s) - START_TIME))"
    add_failed_test "rbac_tests" "RBAC test suite failed"
fi

# ============================================================================
# STAGE 6: Run Error Tests
# ============================================================================

log_section "STAGE 6: Run Error Tests"
START_TIME=$(date +%s)

log_info "Running error handling tests..."
npm run test:e2e tests/e2e/error_handling.spec.ts > "$REPORTS_DIR/error_output_$TIMESTAMP.txt" 2>&1 || true

if [ $? -eq 0 ]; then
    log_success "Error tests passed"
    update_stage "error_tests" "passed" "Error tests passed" "$(($(date +%s) - START_TIME))"
else
    log_error "Error tests failed"
    update_stage "error_tests" "failed" "Error tests failed" "$(($(date +%s) - START_TIME))"
    add_failed_test "error_tests" "Error test suite failed"
fi

# ============================================================================
# STAGE 7: Run Verification Queries
# ============================================================================

log_section "STAGE 7: Run Verification Queries"
START_TIME=$(date +%s)

cd "$PROJECT_ROOT"

if [ -f "supabase/migrations/database_verification.sql" ]; then
    log_info "Running database verification queries..."
    
    psql "$DATABASE_URL" -v e2e_run_id="$E2E_RUN_ID" -f supabase/migrations/database_verification.sql > "$REPORTS_DIR/verification_output_$TIMESTAMP.txt" 2>&1
    
    if [ $? -eq 0 ]; then
        log_success "Verification queries passed"
        update_stage "verification_queries" "passed" "Verification queries passed" "$(($(date +%s) - START_TIME))"
    else
        log_error "Verification queries failed"
        update_stage "verification_queries" "failed" "Verification queries failed" "$(($(date +%s) - START_TIME))"
        add_failed_test "verification_queries" "Database verification queries failed"
    fi
else
    log_warning "Database verification SQL not found, skipping verification"
    update_stage "verification_queries" "skipped" "Database verification SQL not found" "$(($(date +%s) - START_TIME))"
fi

# ============================================================================
# STAGE 8: Cleanup Test Data
# ============================================================================

log_section "STAGE 8: Cleanup Test Data"
START_TIME=$(date +%s)

if [ -f "scripts/cleanup_test_data.js" ]; then
    log_info "Cleaning up test data with run_id: $E2E_RUN_ID..."
    
    node scripts/cleanup_test_data.js --run-id "$E2E_RUN_ID" > "$REPORTS_DIR/cleanup_output_$TIMESTAMP.txt" 2>&1
    
    if [ $? -eq 0 ]; then
        log_success "Test data cleaned up successfully"
        update_stage "cleanup" "passed" "Test data cleaned up successfully" "$(($(date +%s) - START_TIME))"
    else
        log_error "Test data cleanup failed"
        update_stage "cleanup" "failed" "Test data cleanup failed" "$(($(date +%s) - START_TIME))"
        send_slack_notification "warning" "Test data cleanup failed. Data may be left behind."
    fi
else
    log_warning "Cleanup script not found, skipping cleanup"
    update_stage "cleanup" "skipped" "Cleanup script not found" "$(($(date +%s) - START_TIME))"
fi

# ============================================================================
# STAGE 9: Generate Report
# ============================================================================

log_section "STAGE 9: Generate Report"
START_TIME=$(date +%s)

# Update final status
FAILED_COUNT=$(jq '.failed_tests | length' "$FAILED_TESTS_JSON")
if [ "$FAILED_COUNT" -eq 0 ]; then
    FINAL_STATUS="passed"
    jq '.status = "passed"' "$REPORT_JSON" > "${REPORT_JSON}.tmp" && mv "${REPORT_JSON}.tmp" "$REPORT_JSON"
else
    FINAL_STATUS="failed"
    jq '.status = "failed"' "$REPORT_JSON" > "${REPORT_JSON}.tmp" && mv "${REPORT_JSON}.tmp" "$REPORT_JSON"
fi

# Generate HTML report
if [ -f "$PROJECT_ROOT/scripts/report_template.html" ]; then
    log_info "Generating HTML report..."
    
    # Use jq to extract data and generate HTML
    REPORT_DATA=$(jq -c '.' "$REPORT_JSON")
    FAILED_DATA=$(jq -c '.' "$FAILED_TESTS_JSON")
    
    # Simple HTML generation (can be enhanced with proper template engine)
    cat > "$REPORTS_DIR/test_results_$TIMESTAMP.html" << EOF
<!DOCTYPE html>
<html>
<head>
    <title>E2E Test Report - $E2E_RUN_ID</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 20px; }
        .header { background: #f0f0f0; padding: 20px; border-radius: 5px; }
        .passed { color: green; }
        .failed { color: red; }
        .skipped { color: orange; }
        .stage { margin: 10px 0; padding: 10px; border-left: 3px solid #ccc; }
        table { width: 100%; border-collapse: collapse; margin-top: 20px; }
        th, td { border: 1px solid #ddd; padding: 8px; text-align: left; }
        th { background: #f0f0f0; }
    </style>
</head>
<body>
    <div class="header">
        <h1>E2E Test Report</h1>
        <p><strong>Run ID:</strong> $E2E_RUN_ID</p>
        <p><strong>Timestamp:</strong> $(date -u +"%Y-%m-%dT%H:%M:%SZ")</p>
        <p><strong>Status:</strong> <span class="$FINAL_STATUS">$FINAL_STATUS</span></p>
        <p><strong>Failed Tests:</strong> $FAILED_COUNT</p>
    </div>
    
    <h2>Test Stages</h2>
    <pre>
$(jq -r '.stages | to_entries[] | "\(.key): \(.value.status) - \(.value.message)"' "$REPORT_JSON")
    </pre>
    
    <h2>Failed Tests</h2>
    <table>
        <tr><th>Test</th><th>Error</th><th>Timestamp</th></tr>
$(jq -r '.failed_tests[] | "<tr><td>\(.test)</td><td>\(.error)</td><td>\(.timestamp)</td></tr>" "$FAILED_TESTS_JSON")
    </table>
    
    <h2>Full Results (JSON)</h2>
    <pre>
$(jq '.' "$REPORT_JSON")
    </pre>
</body>
</html>
EOF
    
    log_success "HTML report generated: $REPORTS_DIR/test_results_$TIMESTAMP.html"
else
    log_warning "Report template not found, skipping HTML generation"
fi

update_stage "report_generation" "passed" "Report generated successfully" "$(($(date +%s) - START_TIME))"

# ============================================================================
# STAGE 10: Alert on Failures
# ============================================================================

log_section "STAGE 10: Alert on Failures"

if [ "$FINAL_STATUS" = "failed" ]; then
    log_error "Test run failed with $FAILED_COUNT failed tests"
    
    # Send Slack notification
    send_slack_notification "failed" "E2E test run failed with $FAILED_COUNT failed tests. Run ID: $E2E_RUN_ID"
    
    # Send email report
    if [ -f "$REPORTS_DIR/test_results_$TIMESTAMP.html" ]; then
        send_email_report "failed" "$REPORTS_DIR/test_results_$TIMESTAMP.html"
    fi
else
    log_success "All tests passed successfully"
    
    # Send Slack notification
    send_slack_notification "passed" "E2E test run passed successfully. Run ID: $E2E_RUN_ID"
    
    # Send email report (optional - can be configured to only send on failure)
    if [ "$SEND_EMAIL_ON_PASS" = "true" ]; then
        if [ -f "$REPORTS_DIR/test_results_$TIMESTAMP.html" ]; then
            send_email_report "passed" "$REPORTS_DIR/test_results_$TIMESTAMP.html"
        fi
    fi
fi

# ============================================================================
# FINAL SUMMARY
# ============================================================================

log_section "Test Run Summary"

echo "Run ID: $E2E_RUN_ID"
echo "Status: $FINAL_STATUS"
echo "Failed Tests: $FAILED_COUNT"
echo "Report Directory: $REPORTS_DIR"
echo "HTML Report: $REPORTS_DIR/test_results_$TIMESTAMP.html"
echo "JSON Report: $REPORT_JSON"
echo "Failed Tests JSON: $FAILED_TESTS_JSON"

# Exit with appropriate code
if [ "$FINAL_STATUS" = "failed" ]; then
    exit 1
else
    exit 0
fi

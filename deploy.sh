#!/bin/bash

# =============================================================================
# Cademycode Data Pipeline Deployment Script
# =============================================================================
# 
# This script handles:
# - Running the Python data pipeline
# - Checking for updates using changelog version numbers
# - Moving updated files to production directory
# - Logging deployment activities
# - Error handling and rollback capabilities
#
# Author: Data Engineering Team
# Version: 1.0.0
# =============================================================================

set -e  # Exit on any error

# =============================================================================
# CONFIGURATION
# =============================================================================

# Directory paths
DEV_DIR="$(pwd)/dev"
PROD_DIR="$(pwd)/production"
BACKUP_DIR="$(pwd)/backup"
LOG_DIR="$(pwd)/logs"

# File names
PIPELINE_SCRIPT="data_pipeline.py"
CHANGELOG_FILE="changelog.txt"
DEPLOYMENT_LOG="deployment.log"
VERSION_FILE="current_version.txt"

# Data files to deploy
DATA_FILES=(
    "cademycode_analytics.db"
    "student_analytics.csv"
    "cademycode_updated.db"
)

# Configuration files to deploy
CONFIG_FILES=(
    "changelog.txt"
    "pipeline_errors.log"
)

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# =============================================================================
# UTILITY FUNCTIONS
# =============================================================================

log_message() {
    local level=$1
    local message=$2
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo -e "${timestamp} [${level}] ${message}" | tee -a "${LOG_DIR}/${DEPLOYMENT_LOG}"
}

log_info() {
    log_message "INFO" "$1"
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_warn() {
    log_message "WARN" "$1"
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    log_message "ERROR" "$1"
    echo -e "${RED}[ERROR]${NC} $1"
}

log_success() {
    log_message "SUCCESS" "$1"
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

# =============================================================================
# SETUP FUNCTIONS
# =============================================================================

setup_directories() {
    log_info "Setting up directory structure..."
    
    # Create directories if they don't exist
    mkdir -p "$PROD_DIR" "$BACKUP_DIR" "$LOG_DIR"
    
    # Create subdirectories in production
    mkdir -p "$PROD_DIR/data" "$PROD_DIR/logs" "$PROD_DIR/config"
    
    log_success "Directory structure created successfully"
}

check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check if development directory exists
    if [[ ! -d "$DEV_DIR" ]]; then
        log_error "Development directory not found: $DEV_DIR"
        exit 1
    fi
    
    # Check if pipeline script exists
    if [[ ! -f "$DEV_DIR/$PIPELINE_SCRIPT" ]]; then
        log_error "Pipeline script not found: $DEV_DIR/$PIPELINE_SCRIPT"
        exit 1
    fi
    
    # Check if Python is available
    if ! command -v python3 &> /dev/null && ! command -v python &> /dev/null; then
        log_error "Python is not installed or not in PATH"
        exit 1
    fi
    
    # Determine Python command
    if command -v python3 &> /dev/null; then
        PYTHON_CMD="python3"
    else
        PYTHON_CMD="python"
    fi
    
    log_success "All prerequisites satisfied"
}

# =============================================================================
# VERSION MANAGEMENT
# =============================================================================

get_current_production_version() {
    local version_file="$PROD_DIR/$VERSION_FILE"
    
    if [[ -f "$version_file" ]]; then
        cat "$version_file"
    else
        echo "0.0.0"
    fi
}

get_latest_dev_version() {
    local changelog="$DEV_DIR/$CHANGELOG_FILE"
    
    if [[ -f "$changelog" ]]; then
        # Extract the latest version from changelog
        grep "VERSION:" "$changelog" | tail -1 | awk '{print $2}'
    else
        echo "0.0.0"
    fi
}

update_production_version() {
    local new_version=$1
    echo "$new_version" > "$PROD_DIR/$VERSION_FILE"
    log_info "Updated production version to: $new_version"
}

compare_versions() {
    local version1=$1
    local version2=$2
    
    # Convert versions to comparable numbers (assuming semantic versioning)
    local v1=$(echo "$version1" | sed 's/\.//g')
    local v2=$(echo "$version2" | sed 's/\.//g')
    
    if [[ "$v1" -gt "$v2" ]]; then
        return 0  # version1 > version2
    else
        return 1  # version1 <= version2
    fi
}

# =============================================================================
# PIPELINE EXECUTION
# =============================================================================

run_pipeline() {
    log_info "Starting data pipeline execution..."
    
    cd "$DEV_DIR"
    
    # Run the pipeline
    if $PYTHON_CMD "$PIPELINE_SCRIPT"; then
        log_success "Pipeline executed successfully"
        return 0
    else
        log_error "Pipeline execution failed"
        return 1
    fi
}

validate_pipeline_output() {
    log_info "Validating pipeline output..."
    
    local all_files_present=true
    
    # Check if all expected data files exist
    for file in "${DATA_FILES[@]}"; do
        if [[ ! -f "$DEV_DIR/$file" ]]; then
            log_error "Expected output file missing: $file"
            all_files_present=false
        else
            local file_size=$(stat -f%z "$DEV_DIR/$file" 2>/dev/null || stat -c%s "$DEV_DIR/$file" 2>/dev/null || echo "0")
            if [[ "$file_size" -eq 0 ]]; then
                log_error "Output file is empty: $file"
                all_files_present=false
            else
                log_info "Validated: $file (${file_size} bytes)"
            fi
        fi
    done
    
    if $all_files_present; then
        log_success "All pipeline outputs validated successfully"
        return 0
    else
        log_error "Pipeline output validation failed"
        return 1
    fi
}

# =============================================================================
# BACKUP AND DEPLOYMENT
# =============================================================================

backup_production_files() {
    log_info "Creating backup of current production files..."
    
    local backup_timestamp=$(date '+%Y%m%d_%H%M%S')
    local backup_subdir="$BACKUP_DIR/backup_$backup_timestamp"
    
    mkdir -p "$backup_subdir"
    
    # Backup existing production files if they exist
    for file in "${DATA_FILES[@]}" "${CONFIG_FILES[@]}"; do
        if [[ -f "$PROD_DIR/data/$file" ]] || [[ -f "$PROD_DIR/logs/$file" ]] || [[ -f "$PROD_DIR/config/$file" ]]; then
            # Find the file in production structure
            if [[ -f "$PROD_DIR/data/$file" ]]; then
                cp "$PROD_DIR/data/$file" "$backup_subdir/"
            elif [[ -f "$PROD_DIR/logs/$file" ]]; then
                cp "$PROD_DIR/logs/$file" "$backup_subdir/"
            elif [[ -f "$PROD_DIR/config/$file" ]]; then
                cp "$PROD_DIR/config/$file" "$backup_subdir/"
            fi
            log_info "Backed up: $file"
        fi
    done
    
    # Backup version file
    if [[ -f "$PROD_DIR/$VERSION_FILE" ]]; then
        cp "$PROD_DIR/$VERSION_FILE" "$backup_subdir/"
    fi
    
    log_success "Backup created at: $backup_subdir"
    echo "$backup_subdir" > "$LOG_DIR/last_backup.txt"
}

deploy_files() {
    log_info "Deploying files to production..."
    
    # Deploy data files
    for file in "${DATA_FILES[@]}"; do
        if [[ -f "$DEV_DIR/$file" ]]; then
            cp "$DEV_DIR/$file" "$PROD_DIR/data/"
            log_info "Deployed data file: $file"
        fi
    done
    
    # Deploy configuration files
    for file in "${CONFIG_FILES[@]}"; do
        if [[ -f "$DEV_DIR/$file" ]]; then
            if [[ "$file" == *".log" ]]; then
                cp "$DEV_DIR/$file" "$PROD_DIR/logs/"
            else
                cp "$DEV_DIR/$file" "$PROD_DIR/config/"
            fi
            log_info "Deployed config file: $file"
        fi
    done
    
    log_success "File deployment completed"
}

verify_deployment() {
    log_info "Verifying deployment..."
    
    local verification_passed=true
    
    # Verify data files
    for file in "${DATA_FILES[@]}"; do
        local dev_file="$DEV_DIR/$file"
        local prod_file="$PROD_DIR/data/$file"
        
        if [[ -f "$dev_file" && -f "$prod_file" ]]; then
            # Compare file sizes
            local dev_size=$(stat -f%z "$dev_file" 2>/dev/null || stat -c%s "$dev_file" 2>/dev/null)
            local prod_size=$(stat -f%z "$prod_file" 2>/dev/null || stat -c%s "$prod_file" 2>/dev/null)
            
            if [[ "$dev_size" -eq "$prod_size" ]]; then
                log_info "Verified: $file ($prod_size bytes)"
            else
                log_error "Size mismatch for $file: dev=$dev_size, prod=$prod_size"
                verification_passed=false
            fi
        else
            log_error "File missing after deployment: $file"
            verification_passed=false
        fi
    done
    
    if $verification_passed; then
        log_success "Deployment verification passed"
        return 0
    else
        log_error "Deployment verification failed"
        return 1
    fi
}

# =============================================================================
# ROLLBACK FUNCTIONALITY
# =============================================================================

rollback_deployment() {
    log_warn "Initiating rollback procedure..."
    
    local last_backup_file="$LOG_DIR/last_backup.txt"
    
    if [[ -f "$last_backup_file" ]]; then
        local backup_dir=$(cat "$last_backup_file")
        
        if [[ -d "$backup_dir" ]]; then
            log_info "Restoring from backup: $backup_dir"
            
            # Restore files from backup
            for file in $(ls "$backup_dir"); do
                if [[ "$file" == "$VERSION_FILE" ]]; then
                    cp "$backup_dir/$file" "$PROD_DIR/"
                elif [[ "$file" == *".log" ]]; then
                    cp "$backup_dir/$file" "$PROD_DIR/logs/"
                elif [[ "$file" == *".txt" ]]; then
                    cp "$backup_dir/$file" "$PROD_DIR/config/"
                else
                    cp "$backup_dir/$file" "$PROD_DIR/data/"
                fi
            done
            
            log_success "Rollback completed successfully"
        else
            log_error "Backup directory not found: $backup_dir"
            return 1
        fi
    else
        log_error "No backup information found for rollback"
        return 1
    fi
}

# =============================================================================
# REPORTING
# =============================================================================

generate_deployment_report() {
    local status=$1
    local old_version=$2
    local new_version=$3
    
    log_info "Generating deployment report..."
    
    local report_file="$LOG_DIR/deployment_report_$(date '+%Y%m%d_%H%M%S').txt"
    
    cat > "$report_file" << EOF
=============================================================================
CADEMYCODE DATA PIPELINE DEPLOYMENT REPORT
=============================================================================
Deployment Date: $(date '+%Y-%m-%d %H:%M:%S')
Status: $status

VERSION INFORMATION:
- Previous Version: $old_version
- New Version: $new_version
- Version Change: $(if [[ "$old_version" != "$new_version" ]]; then echo "YES"; else echo "NO"; fi)

FILES DEPLOYED:
$(for file in "${DATA_FILES[@]}"; do
    if [[ -f "$PROD_DIR/data/$file" ]]; then
        echo "- $file ($(stat -f%z "$PROD_DIR/data/$file" 2>/dev/null || stat -c%s "$PROD_DIR/data/$file" 2>/dev/null) bytes)"
    fi
done)

CONFIGURATION FILES:
$(for file in "${CONFIG_FILES[@]}"; do
    if [[ -f "$PROD_DIR/config/$file" ]] || [[ -f "$PROD_DIR/logs/$file" ]]; then
        echo "- $file"
    fi
done)

DIRECTORY STRUCTURE:
Production: $PROD_DIR
Development: $DEV_DIR
Backups: $BACKUP_DIR
Logs: $LOG_DIR

PIPELINE EXECUTION LOG:
$(if [[ -f "$DEV_DIR/pipeline_errors.log" ]]; then tail -10 "$DEV_DIR/pipeline_errors.log"; else echo "No pipeline log available"; fi)

=============================================================================
EOF

    log_success "Deployment report generated: $report_file"
}

# =============================================================================
# MAIN EXECUTION
# =============================================================================

main() {
    echo "============================================================================="
    echo "CADEMYCODE DATA PIPELINE DEPLOYMENT"
    echo "============================================================================="
    echo "Started: $(date '+%Y-%m-%d %H:%M:%S')"
    echo "============================================================================="
    
    # Setup
    setup_directories
    check_prerequisites
    
    # Get version information
    local current_prod_version=$(get_current_production_version)
    log_info "Current production version: $current_prod_version"
    
    # Run the pipeline
    if ! run_pipeline; then
        log_error "Pipeline execution failed, aborting deployment"
        generate_deployment_report "FAILED - Pipeline Execution" "$current_prod_version" "N/A"
        exit 1
    fi
    
    # Validate pipeline output
    if ! validate_pipeline_output; then
        log_error "Pipeline output validation failed, aborting deployment"
        generate_deployment_report "FAILED - Output Validation" "$current_prod_version" "N/A"
        exit 1
    fi
    
    # Check for version updates
    local latest_dev_version=$(get_latest_dev_version)
    log_info "Latest development version: $latest_dev_version"
    
    if compare_versions "$latest_dev_version" "$current_prod_version"; then
        log_info "New version detected, proceeding with deployment..."
        
        # Create backup
        backup_production_files
        
        # Deploy files
        deploy_files
        
        # Verify deployment
        if verify_deployment; then
            # Update version
            update_production_version "$latest_dev_version"
            
            log_success "Deployment completed successfully!"
            generate_deployment_report "SUCCESS" "$current_prod_version" "$latest_dev_version"
            
            echo "============================================================================="
            echo "DEPLOYMENT SUMMARY:"
            echo "- Status: SUCCESS"
            echo "- Version: $current_prod_version → $latest_dev_version"
            echo "- Production Directory: $PROD_DIR"
            echo "- Backup Created: $(cat "$LOG_DIR/last_backup.txt" 2>/dev/null || echo "N/A")"
            echo "============================================================================="
            
        else
            log_error "Deployment verification failed, initiating rollback..."
            rollback_deployment
            generate_deployment_report "FAILED - Verification Failed (Rollback Completed)" "$current_prod_version" "$latest_dev_version"
            exit 1
        fi
        
    else
        log_info "No version update detected (prod: $current_prod_version, dev: $latest_dev_version)"
        log_info "Skipping deployment - system is up to date"
        generate_deployment_report "SKIPPED - No Update Required" "$current_prod_version" "$latest_dev_version"
        
        echo "============================================================================="
        echo "NO DEPLOYMENT NEEDED:"
        echo "- Current Version: $current_prod_version"
        echo "- Development Version: $latest_dev_version"
        echo "- Status: System is up to date"
        echo "============================================================================="
    fi
}

# =============================================================================
# SCRIPT ENTRY POINT
# =============================================================================

# Handle script arguments
case "${1:-}" in
    --force-deploy)
        log_info "Force deployment mode enabled"
        # Override version check by setting a very low production version
        echo "0.0.0" > "$PROD_DIR/$VERSION_FILE"
        ;;
    --rollback)
        log_info "Manual rollback requested"
        rollback_deployment
        exit $?
        ;;
    --help|-h)
        echo "Usage: $0 [OPTIONS]"
        echo ""
        echo "Options:"
        echo "  --force-deploy    Force deployment regardless of version"
        echo "  --rollback        Rollback to previous deployment"
        echo "  --help, -h        Show this help message"
        echo ""
        exit 0
        ;;
esac

# Run main function
main

log_info "Deployment script completed"
echo "Completed: $(date '+%Y-%m-%d %H:%M:%S')"

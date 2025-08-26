# Cademycode Data Pipeline Project

A comprehensive automated data processing pipeline that transforms student course data into analytics-ready datasets with built-in testing, validation, and production deployment capabilities.

## 📁 Project Structure

```
datapipelineproject/
├── dev/                          # Development workspace
│   ├── cademycode.db            # Source database (read-only)
│   ├── data_pipeline.py         # Main pipeline automation script
│   ├── test_pipeline.py         # Unit testing framework
│   ├── project.ipynb            # Original Jupyter notebook (reference)
│   ├── changelog.txt            # Automated version history and change log
│   ├── pipeline_errors.log      # Development error logging
│   ├── cademycode_updated.db    # Cleaned source data output
│   ├── cademycode_analytics.db  # Analytics database output
│   └── student_analytics.csv    # CSV export for analytics
│
├── production/                   # Production environment
│   ├── data/                    # Production data files
│   │   ├── cademycode_updated.db
│   │   ├── cademycode_analytics.db
│   │   └── student_analytics.csv
│   ├── config/                  # Production configuration
│   │   ├── changelog.txt
│   │   └── pipeline_errors.log
│   ├── logs/                    # Production logs
│   └── current_version.txt      # Production version tracking
│
├── backup/                      # Automated backup storage
│   └── backup_[timestamp]/      # Timestamped backup directories
│
├── logs/                        # Deployment and system logs
│   └── deployment_report_[timestamp].txt
│
├── deploy_production.bat        # Main deployment script (Windows)
├── deploy.sh                   # Deployment script (Unix/Linux)
└── README.md                   # This documentation file
```

## 🚀 How to Run the Update Process

### Windows Environment (Recommended)

1. **Navigate to project directory:**
   ```cmd
   cd d:\DataEngineer\datapipelineproject
   ```

2. **Run the deployment script:**
   ```cmd
   .\deploy_production.bat
   ```

### Unix/Linux Environment

1. **Make the script executable:**
   ```bash
   chmod +x deploy.sh
   ```

2. **Run the deployment:**
   ```bash
   ./deploy.sh
   ```

## 🔄 Update Process Workflow

The deployment script performs the following automated steps:

1. **Pre-deployment Checks**
   - Verifies all required files exist in the development directory
   - Creates production directory structure if needed
   - Checks current production version

2. **Data Pipeline Execution**
   - Runs the automated data processing pipeline
   - Extracts data from source database (cademycode.db)
   - Cleans and validates data integrity
   - Creates analytics datasets
   - Generates updated databases and CSV exports

3. **Validation & Testing**
   - **Schema Validation:** Ensures database structure integrity
   - **Data Integrity:** Validates foreign key relationships
   - **Join Compatibility:** Tests table relationships
   - **Data Quality:** Checks for missing values and data consistency

4. **Version Control Check**
   - Compares development version with production version
   - **Skips deployment** if versions are identical (no changes)
   - **Proceeds with deployment** if new version detected

5. **Backup & Deployment**
   - Creates timestamped backup of current production files
   - Deploys new files to production directories
   - Verifies successful deployment
   - Updates production version tracking

6. **Reporting**
   - Generates deployment report with detailed status
   - Updates production logs
   - Displays directory structure confirmation

## 📋 Version Control & Changelog System

### Automatic Changelog Generation

The system maintains an automated changelog (`changelog.txt`) that tracks:

- **Version Numbers:** Semantic versioning (e.g., 1.0.0, 1.1.0)
- **Timestamps:** Exact execution time
- **Processing Statistics:**
  - Number of students processed
  - New records added
  - Updated records
  - Missing data counts
  - Data quality scores

### Version Comparison Logic

The deployment script intelligently compares versions:

```
Current Production: 1.0.0
Development: 1.1.0
→ Deployment PROCEEDS

Current Production: 1.1.0  
Development: 1.1.0
→ Deployment SKIPPED (System up to date)
```

### Sample Changelog Entry

```
============================================================
VERSION: 1.1.0
TIMESTAMP: 2025-08-25 12:19:30
============================================================
CHANGES SUMMARY:
- Students processed: 5000
- New records: 0
- Updated records: 0
- Missing data count: 1198
- Data quality score: 97.6%
```

## 📝 Error Logging & Monitoring

### Development Logs
- **Location:** `dev/pipeline_errors.log`
- **Content:** Detailed execution logs, error messages, validation results
- **Purpose:** Development debugging and monitoring

### Production Logs
- **Location:** `production/logs/pipeline_errors.log`
- **Content:** Production execution history and error tracking
- **Purpose:** Production monitoring and troubleshooting

### Deployment Logs
- **Location:** `logs/deployment_report_[timestamp].txt`
- **Content:** 
  - Deployment status and results
  - File verification details
  - Version transition tracking
  - Backup location information

### Log Rotation
- Logs are automatically timestamped and preserved
- Backup directories maintain historical deployment states
- Production logs accumulate execution history

## 🔧 Key Features

### Automated Data Validation
- **4-Tier Testing Framework:**
  1. Database schema validation
  2. Data integrity checks
  3. Join compatibility testing
  4. Data quality assessment

### Smart Deployment
- Version-aware deployment (skips unnecessary updates)
- Automatic backup creation
- File integrity verification
- Rollback capability through backup system

### Production Safety
- Pre-deployment validation
- Non-destructive updates (with backup)
- Comprehensive error handling
- Detailed status reporting

## 📊 Output Files

### Analytics Database (`cademycode_analytics.db`)
- Student performance analytics
- Course completion statistics
- Job outcome correlations
- Derived analytical fields

### Updated Source Database (`cademycode_updated.db`)
- Cleaned source data
- Data quality improvements
- Standardized formats

### CSV Export (`student_analytics.csv`)
- Flat file for external analytics tools
- Complete student analytics dataset
- Ready for visualization platforms

## 🚨 Troubleshooting

### Common Issues

1. **"No deployment needed"** - System is up to date, no action required
2. **File permission errors** - Run command prompt as administrator
3. **Database locked** - Ensure no other processes are using the database files
4. **Missing dependencies** - Verify Python environment and pandas installation

### Error Recovery
- Check `pipeline_errors.log` for detailed error information
- Review deployment reports in `logs/` directory
- Use backup directories for rollback if needed
- Verify file paths and permissions

## 📅 Maintenance

### Regular Tasks
- Monitor `pipeline_errors.log` for recurring issues
- Archive old backup directories periodically
- Review changelog for processing trends
- Update version numbers when making code changes

### Version Updates
1. Update version in `data_pipeline.py` (line 42: `VERSION = 'x.x.x'`)
2. Run deployment script
3. System automatically handles version comparison and deployment

---

**Last Updated:** August 25, 2025  
**Current Version:** 1.1.0  
**Pipeline Status:** ✅ Production Ready

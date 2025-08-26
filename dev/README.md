# Cademycode Data Pipeline

An automated data processing pipeline that transforms raw student data into analytics-ready datasets with comprehensive testing, logging, and change tracking.

## Features

- ✅ **Automated Data Processing**: Extracts, cleans, and transforms student data
- 🧪 **Unit Testing**: Comprehensive validation tests for data quality and integrity
- 📝 **Change Tracking**: Detailed changelog with version control
- 🔍 **Error Logging**: Complete error tracking and debugging information
- 📊 **Analytics Ready**: Creates both SQLite database and CSV outputs
- 🛡️ **Data Validation**: Schema validation, referential integrity checks
- 📈 **Derived Metrics**: Automatically generates analytics fields

## Quick Start

### Prerequisites

- Python 3.7+
- pandas
- sqlite3 (included with Python)
- Source database: `cademycode.db`

### Installation

1. Ensure you have the source database `cademycode.db` in the project directory
2. Install required packages:
   ```bash
   pip install pandas
   ```

### Running the Pipeline

#### Method 1: Direct Execution
```bash
python data_pipeline.py
```

#### Method 2: Using Test Script
```bash
python test_pipeline.py
```

The test script provides additional validation and shows detailed output.

## Output Files

After successful execution, the following files will be generated:

### Data Files
- **`cademycode_analytics.db`** - SQLite database with analytics tables
- **`student_analytics.csv`** - Flat CSV file for immediate analysis
- **`cademycode_updated.db`** - Cleaned source data

### Monitoring Files
- **`changelog.txt`** - Version history and change summary
- **`pipeline_errors.log`** - Error logs and execution details

## Database Schema

### Analytics Database Tables

#### `student_analytics` (Main table - 5,000 rows, 23 columns)
- **Identity**: `uuid`, `name`, `dob`, `sex`, `contact_info`
- **Demographics**: `age`, `age_group`, `city`
- **Academic**: `num_course_taken`, `course_progress_level`, `current_career_path_id`, `career_path_name`
- **Performance**: `time_spent_hrs`, `hours_per_course`, `learning_efficiency`, `study_efficiency`
- **Career**: `job_id`, `job_category`, `career_job_alignment`
- **Financial**: `avg_salary`, `salary_tier`
- **Derived**: `expected_completion_hrs`, `hours_to_complete`

#### `job_categories` (Lookup table)
- `job_id`, `job_category`, `avg_salary`

#### `career_paths` (Lookup table)
- `career_path_id`, `career_path_name`, `hours_to_complete`

## Data Pipeline Process

### 1. Data Extraction
- Connects to source database (`cademycode.db`)
- Extracts three tables: students, courses, jobs
- Validates table existence and accessibility

### 2. Data Cleaning
- Converts data types (dates, numerics)
- Handles missing values and nulls
- Removes duplicate records
- Creates age calculations

### 3. Validation Testing
- **Schema Validation**: Verifies expected tables exist
- **Data Integrity**: Checks for duplicates and referential integrity
- **Join Compatibility**: Ensures tables can be merged without data loss
- **Data Quality**: Validates reasonable data ranges and required fields

### 4. Analytics Enhancement
- Creates demographic categories (age groups)
- Calculates learning metrics (efficiency, progress levels)
- Generates career alignment analysis
- Adds salary tier classifications

### 5. Data Integration
- Joins students with job information
- Merges career path details
- Creates comprehensive analytics dataset
- Maintains data lineage and relationships

### 6. Output Generation
- Saves cleaned data to SQLite databases
- Exports analytics CSV for external tools
- Updates changelog with version information
- Logs all operations and errors

## Validation Tests

The pipeline includes comprehensive unit tests:

### Schema Tests
- Verifies all expected tables exist
- Validates table structures
- Checks column presence and types

### Data Integrity Tests
- Detects duplicate students
- Validates foreign key relationships
- Ensures referential integrity

### Join Compatibility Tests
- Tests merge operations
- Prevents data loss during joins
- Validates result set sizes

### Data Quality Tests
- Checks for reasonable value ranges
- Validates required field completeness
- Tests data consistency rules

## Changelog Features

Each pipeline run generates a detailed changelog entry including:

- **Version Information**: Pipeline version and timestamp
- **Data Summary**: Record counts, new/updated records
- **Quality Metrics**: Data completeness scores
- **Validation Results**: All test outcomes
- **File Generation**: List of created files
- **Notes**: Execution details and observations

## Error Handling

Comprehensive error logging captures:

- Extraction failures
- Data cleaning errors
- Validation test failures
- Join operation issues
- File I/O problems
- General pipeline exceptions

## Analytics Fields Guide

### Demographic Fields
- `age_group`: Age categories (18-24, 25-34, 35-44, 45-54, 55-64, 65+)
- `city`: Extracted from contact information

### Learning Metrics
- `course_progress_level`: Beginner (1-4), Intermediate (5-9), Advanced (10+)
- `hours_per_course`: Average study time per course
- `learning_efficiency`: Courses completed per hour of study
- `study_efficiency`: Expected vs actual study time ratio

### Career Analytics
- `salary_tier`: Entry (<$70k), Mid ($70k-$100k), Senior ($100k-$130k), Executive (>$130k)
- `career_job_alignment`: Whether current job aligns with career path

## Maintenance

### Regular Updates
Run the pipeline regularly to:
- Process new student data
- Update analytics metrics
- Maintain data quality
- Track changes over time

### Monitoring
Check these files for pipeline health:
- `pipeline_errors.log` - Recent errors
- `changelog.txt` - Update history
- Output file sizes and timestamps

### Troubleshooting

**Common Issues:**

1. **Source database not found**
   - Ensure `cademycode.db` exists in current directory
   - Check file permissions

2. **Schema validation fails**
   - Verify source database structure
   - Check for missing tables

3. **Data integrity errors**
   - Review source data quality
   - Check for duplicate or invalid records

4. **Join failures**
   - Validate foreign key relationships
   - Check for data type mismatches

## Version History

- **v1.0.0** - Initial release with full pipeline functionality

## Support

For issues or questions:
1. Check `pipeline_errors.log` for detailed error information
2. Review the changelog for recent changes
3. Validate source data quality
4. Ensure all prerequisites are met

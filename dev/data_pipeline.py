#!/usr/bin/env python3
"""
Data Pipeline Script for Cademycode Analytics
=============================================

This script processes student data from SQLite database, performs data cleaning,
creates analytics-ready datasets, and includes automated testing and logging.

Features:
- Automated data extraction and cleaning
- Unit tests for data validation
- Changelog tracking for updates
- Error logging
- Schema validation
- Data quality checks

Author: Data Engineering Team
Version: 1.1.0
"""

import sqlite3
import pandas as pd
import json
import os
import logging
import unittest
import hashlib
from datetime import datetime
from typing import Dict, List, Tuple, Optional
import sys


class DatabaseConfig:
    """Configuration settings for the data pipeline."""
    # Get the directory where this script is located
    SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
    
    SOURCE_DB = os.path.join(SCRIPT_DIR, 'cademycode.db')
    CLEANED_DB = os.path.join(SCRIPT_DIR, 'cademycode_updated.db')
    ANALYTICS_DB = os.path.join(SCRIPT_DIR, 'cademycode_analytics.db')
    ANALYTICS_CSV = os.path.join(SCRIPT_DIR, 'student_analytics.csv')
    CHANGELOG_FILE = os.path.join(SCRIPT_DIR, 'changelog.txt')
    ERROR_LOG_FILE = os.path.join(SCRIPT_DIR, 'pipeline_errors.log')
    VERSION = '1.1.0'


class DataPipelineLogger:
    """Custom logging setup for the data pipeline."""
    
    @staticmethod
    def setup_logging():
        """Configure logging for both console and file output."""
        logging.basicConfig(
            level=logging.INFO,
            format='%(asctime)s - %(levelname)s - %(message)s',
            handlers=[
                logging.FileHandler(DatabaseConfig.ERROR_LOG_FILE),
                logging.StreamHandler(sys.stdout)
            ]
        )
        return logging.getLogger(__name__)


class DataValidator:
    """Unit tests and validation for the data pipeline."""
    
    def __init__(self, logger):
        self.logger = logger
        self.test_results = []
    
    def validate_database_schema(self, db_path: str, expected_tables: List[str]) -> bool:
        """Test that database has expected tables with correct schema."""
        try:
            con = sqlite3.connect(db_path)
            cursor = con.cursor()
            
            # Get all table names
            cursor.execute("SELECT name FROM sqlite_master WHERE type='table';")
            actual_tables = [row[0] for row in cursor.fetchall()]
            
            # Check if all expected tables exist
            missing_tables = set(expected_tables) - set(actual_tables)
            if missing_tables:
                self.logger.error(f"Missing tables: {missing_tables}")
                return False
            
            self.logger.info("PASS: Database schema validation passed")
            con.close()
            return True
            
        except Exception as e:
            self.logger.error(f"Schema validation failed: {e}")
            return False
    
    def validate_data_integrity(self, students_df: pd.DataFrame, 
                              jobs_df: pd.DataFrame, 
                              courses_df: pd.DataFrame) -> bool:
        """Test data integrity and referential constraints."""
        try:
            # Test 1: Check for duplicate students
            if students_df['uuid'].duplicated().any():
                self.logger.error("Duplicate students found")
                return False
            
            # Test 2: Check referential integrity for job_ids
            valid_job_ids = set(jobs_df['job_id'])
            student_job_ids = set(students_df['job_id'].dropna())
            invalid_job_refs = student_job_ids - valid_job_ids
            
            if invalid_job_refs:
                self.logger.error(f"Invalid job_id references: {invalid_job_refs}")
                return False
            
            # Test 3: Check referential integrity for career_path_ids
            valid_career_ids = set(courses_df['career_path_id'])
            student_career_ids = set(students_df['current_career_path_id'].dropna())
            invalid_career_refs = student_career_ids - valid_career_ids
            
            if invalid_career_refs:
                self.logger.error(f"Invalid career_path_id references: {invalid_career_refs}")
                return False
            
            self.logger.info("PASS: Data integrity validation passed")
            return True
            
        except Exception as e:
            self.logger.error(f"Data integrity validation failed: {e}")
            return False
    
    def validate_join_compatibility(self, students_df: pd.DataFrame,
                                  jobs_df: pd.DataFrame,
                                  courses_df: pd.DataFrame) -> bool:
        """Test that tables can be joined properly without data loss."""
        try:
            original_count = len(students_df)
            
            # Test join with jobs
            test_join = students_df.merge(jobs_df, left_on='job_id', right_on='job_id', how='left')
            if len(test_join) != original_count:
                self.logger.error("Job join creates duplicate rows")
                return False
            
            # Test join with courses  
            test_join2 = students_df.merge(courses_df, left_on='current_career_path_id', 
                                         right_on='career_path_id', how='left')
            if len(test_join2) != original_count:
                self.logger.error("Course join creates duplicate rows")
                return False
            
            self.logger.info("PASS: Join compatibility validation passed")
            return True
            
        except Exception as e:
            self.logger.error(f"Join compatibility validation failed: {e}")
            return False
    
    def validate_data_quality(self, df: pd.DataFrame) -> bool:
        """Test data quality metrics."""
        try:
            # Test for reasonable data ranges
            if 'age' in df.columns:
                if df['age'].min() < 10 or df['age'].max() > 120:
                    self.logger.error("Unreasonable age values found")
                    return False
            
            # Test for required fields completeness
            required_fields = ['uuid', 'name', 'dob']
            for field in required_fields:
                if field in df.columns and df[field].isna().any():
                    self.logger.error(f"Missing values in required field: {field}")
                    return False
            
            self.logger.info("PASS: Data quality validation passed")
            return True
            
        except Exception as e:
            self.logger.error(f"Data quality validation failed: {e}")
            return False


class ChangelogManager:
    """Manages changelog entries for database updates."""
    
    def __init__(self, logger):
        self.logger = logger
    
    def calculate_data_hash(self, df: pd.DataFrame) -> str:
        """Calculate hash of dataframe for change detection."""
        return hashlib.md5(str(df.values.tobytes()).encode()).hexdigest()
    
    def write_changelog_entry(self, version: str, changes: Dict) -> None:
        """Write a new entry to the changelog."""
        timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        
        changelog_entry = f"""
{'='*60}
VERSION: {version}
TIMESTAMP: {timestamp}
{'='*60}
CHANGES SUMMARY:
- Students processed: {changes.get('students_count', 'N/A')}
- New records: {changes.get('new_records', 0)}
- Updated records: {changes.get('updated_records', 0)}
- Missing data count: {changes.get('missing_data', 'N/A')}
- Data quality score: {changes.get('quality_score', 'N/A')}%
- Schema version: {changes.get('schema_version', 'N/A')}

VALIDATION RESULTS:
- Schema validation: {changes.get('schema_valid', 'PASSED')}
- Data integrity: {changes.get('integrity_valid', 'PASSED')}
- Join compatibility: {changes.get('join_valid', 'PASSED')}
- Data quality: {changes.get('quality_valid', 'PASSED')}

FILES GENERATED:
- Analytics database: {DatabaseConfig.ANALYTICS_DB}
- Analytics CSV: {DatabaseConfig.ANALYTICS_CSV}
- Cleaned database: {DatabaseConfig.CLEANED_DB}

NOTES: {changes.get('notes', 'Automated pipeline execution')}
{'='*60}

"""
        
        try:
            with open(DatabaseConfig.CHANGELOG_FILE, 'a', encoding='utf-8') as f:
                f.write(changelog_entry)
            self.logger.info(f"Changelog entry written for version {version}")
        except Exception as e:
            self.logger.error(f"Failed to write changelog: {e}")


class DataPipeline:
    """Main data pipeline class for processing student analytics data."""
    
    def __init__(self):
        self.logger = DataPipelineLogger.setup_logging()
        self.validator = DataValidator(self.logger)
        self.changelog = ChangelogManager(self.logger)
        self.version = DatabaseConfig.VERSION
        
    def extract_data(self) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
        """Extract data from source database."""
        self.logger.info("Starting data extraction...")
        
        try:
            con = sqlite3.connect(DatabaseConfig.SOURCE_DB)
            
            # Load raw tables
            students_df = pd.read_sql_query("SELECT * FROM cademycode_students", con)
            courses_df = pd.read_sql_query("SELECT * FROM cademycode_courses", con)
            student_jobs_df = pd.read_sql_query("SELECT * FROM cademycode_student_jobs", con)
            
            con.close()
            
            self.logger.info(f"Extracted {len(students_df)} students, {len(courses_df)} courses, {len(student_jobs_df)} jobs")
            return students_df, courses_df, student_jobs_df
            
        except Exception as e:
            self.logger.error(f"Data extraction failed: {e}")
            raise
    
    def clean_data(self, students_df: pd.DataFrame, courses_df: pd.DataFrame, 
                  student_jobs_df: pd.DataFrame) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
        """Clean and transform the extracted data."""
        self.logger.info("Starting data cleaning...")
        
        try:
            # Clean students data
            students_clean = students_df.copy()
            
            # Convert date column
            students_clean['dob'] = pd.to_datetime(students_clean['dob'])
            
            # Convert numeric columns
            numeric_columns = ['job_id', 'num_course_taken', 'current_career_path_id', 'time_spent_hrs']
            for col in numeric_columns:
                students_clean[col] = students_clean[col].replace('None', None)
                students_clean[col] = pd.to_numeric(students_clean[col], errors='coerce')
            
            # Calculate age
            current_year = datetime.now().year
            students_clean['age'] = current_year - students_clean['dob'].dt.year
            
            # Clean jobs data (remove duplicates)
            jobs_clean = student_jobs_df.drop_duplicates(subset=['job_id'], keep='first')
            
            # Courses data is already clean
            courses_clean = courses_df.copy()
            
            self.logger.info("Data cleaning completed successfully")
            return students_clean, courses_clean, jobs_clean
            
        except Exception as e:
            self.logger.error(f"Data cleaning failed: {e}")
            raise
    
    def create_derived_fields(self, students_df: pd.DataFrame) -> pd.DataFrame:
        """Create analytics-ready derived fields."""
        self.logger.info("Creating derived fields...")
        
        try:
            df = students_df.copy()
            
            # Age groups
            def categorize_age(age):
                if age < 25: return "18-24"
                elif age < 35: return "25-34"
                elif age < 45: return "35-44"
                elif age < 55: return "45-54"
                elif age < 65: return "55-64"
                else: return "65+"
            
            df['age_group'] = df['age'].apply(categorize_age)
            
            # Course progress levels
            def categorize_course_progress(num_courses):
                if pd.isna(num_courses) or num_courses == 0:
                    return "No courses"
                elif num_courses < 5:
                    return "Beginner (1-4)"
                elif num_courses < 10:
                    return "Intermediate (5-9)"
                else:
                    return "Advanced (10+)"
            
            df['course_progress_level'] = df['num_course_taken'].apply(categorize_course_progress)
            
            # Study metrics
            df['hours_per_course'] = df['time_spent_hrs'] / df['num_course_taken']
            df['hours_per_course'] = df['hours_per_course'].replace([float('inf'), -float('inf')], None)
            
            # Extract city from contact info
            def extract_city(contact_info):
                try:
                    contact_dict = json.loads(contact_info)
                    address = contact_dict.get('mailing_address', '')
                    parts = address.split(',')
                    if len(parts) >= 2:
                        return parts[-2].strip()
                    return 'Unknown'
                except:
                    return 'Unknown'
            
            df['city'] = df['contact_info'].apply(extract_city)
            
            self.logger.info("Derived fields created successfully")
            return df
            
        except Exception as e:
            self.logger.error(f"Derived field creation failed: {e}")
            raise
    
    def create_analytics_dataset(self, students_df: pd.DataFrame, 
                               courses_df: pd.DataFrame, 
                               jobs_df: pd.DataFrame) -> pd.DataFrame:
        """Join tables and create final analytics dataset."""
        self.logger.info("Creating analytics dataset...")
        
        try:
            # Add derived fields
            students_enhanced = self.create_derived_fields(students_df)
            
            # Perform joins
            analytics_df = students_enhanced.merge(
                jobs_df, left_on='job_id', right_on='job_id', how='left', suffixes=('', '_job')
            )
            
            analytics_df = analytics_df.merge(
                courses_df, left_on='current_career_path_id', right_on='career_path_id', 
                how='left', suffixes=('', '_course')
            )
            
            # Add additional analytics fields
            def categorize_salary(salary):
                if pd.isna(salary): return "Unknown"
                elif salary < 70000: return "Entry Level (<$70k)"
                elif salary < 100000: return "Mid Level ($70k-$100k)"
                elif salary < 130000: return "Senior Level ($100k-$130k)"
                else: return "Executive Level (>$130k)"
            
            analytics_df['salary_tier'] = analytics_df['avg_salary'].apply(categorize_salary)
            
            # Career-job alignment
            def check_career_alignment(job_category, career_path):
                if pd.isna(job_category) or pd.isna(career_path):
                    return "Unknown"
                
                alignments = {
                    'analytics': ['data scientist', 'data analyst', 'machine learning engineer'],
                    'engineer': ['data engineer', 'backend engineer', 'frontend engineer', 'software engineering'],
                    'software developer': ['software engineering', 'backend engineer', 'frontend engineer'],
                    'creative': ['ux/ui designer', 'iOS developer', 'android developer'],
                    'student': ['data scientist', 'data analyst', 'data engineer']
                }
                
                job_aligned_paths = alignments.get(job_category, [])
                return "Aligned" if career_path.lower() in job_aligned_paths else "Not Aligned"
            
            analytics_df['career_job_alignment'] = analytics_df.apply(
                lambda row: check_career_alignment(row['job_category'], row['career_path_name']), axis=1
            )
            
            # Learning efficiency metrics
            analytics_df['learning_efficiency'] = analytics_df['num_course_taken'] / analytics_df['time_spent_hrs']
            analytics_df['learning_efficiency'] = analytics_df['learning_efficiency'].replace([float('inf'), -float('inf')], None)
            
            analytics_df['expected_completion_hrs'] = analytics_df['num_course_taken'] * analytics_df['hours_to_complete']
            analytics_df['study_efficiency'] = analytics_df['expected_completion_hrs'] / analytics_df['time_spent_hrs']
            analytics_df['study_efficiency'] = analytics_df['study_efficiency'].replace([float('inf'), -float('inf')], None)
            
            # Clean up redundant columns
            columns_to_drop = ['career_path_id']
            analytics_df = analytics_df.drop(columns=columns_to_drop, errors='ignore')
            
            self.logger.info(f"Analytics dataset created with {len(analytics_df)} rows and {len(analytics_df.columns)} columns")
            return analytics_df
            
        except Exception as e:
            self.logger.error(f"Analytics dataset creation failed: {e}")
            raise
    
    def save_data(self, students_df: pd.DataFrame, courses_df: pd.DataFrame, 
                  jobs_df: pd.DataFrame, analytics_df: pd.DataFrame) -> None:
        """Save cleaned and analytics data to databases and CSV."""
        self.logger.info("Saving processed data...")
        
        try:
            # Save cleaned data
            con_cleaned = sqlite3.connect(DatabaseConfig.CLEANED_DB)
            students_df.to_sql('cademycode_students_cleaned', con_cleaned, if_exists='replace', index=False)
            courses_df.to_sql('cademycode_courses_cleaned', con_cleaned, if_exists='replace', index=False)
            jobs_df.to_sql('cademycode_student_jobs_cleaned', con_cleaned, if_exists='replace', index=False)
            con_cleaned.close()
            
            # Save analytics data
            con_analytics = sqlite3.connect(DatabaseConfig.ANALYTICS_DB)
            analytics_df.to_sql('student_analytics', con_analytics, if_exists='replace', index=False)
            jobs_df.to_sql('job_categories', con_analytics, if_exists='replace', index=False)
            courses_df.to_sql('career_paths', con_analytics, if_exists='replace', index=False)
            con_analytics.close()
            
            # Save CSV
            analytics_df.to_csv(DatabaseConfig.ANALYTICS_CSV, index=False)
            
            self.logger.info("All data saved successfully")
            
        except Exception as e:
            self.logger.error(f"Data saving failed: {e}")
            raise
    
    def run_pipeline(self) -> bool:
        """Execute the complete data pipeline."""
        self.logger.info(f"Starting data pipeline version {self.version}")
        
        try:
            # Extract data
            students_df, courses_df, jobs_df = self.extract_data()
            
            # Clean data
            students_clean, courses_clean, jobs_clean = self.clean_data(students_df, courses_df, jobs_df)
            
            # Run validation tests
            validation_results = {
                'schema_valid': self.validator.validate_database_schema(DatabaseConfig.SOURCE_DB, 
                    ['cademycode_students', 'cademycode_courses', 'cademycode_student_jobs']),
                'integrity_valid': self.validator.validate_data_integrity(students_clean, jobs_clean, courses_clean),
                'join_valid': self.validator.validate_join_compatibility(students_clean, jobs_clean, courses_clean),
                'quality_valid': self.validator.validate_data_quality(students_clean)
            }
            
            # Check if all validations passed
            if not all(validation_results.values()):
                self.logger.error("Pipeline validation failed")
                return False
            
            # Create analytics dataset
            analytics_df = self.create_analytics_dataset(students_clean, courses_clean, jobs_clean)
            
            # Save all data
            self.save_data(students_clean, courses_clean, jobs_clean, analytics_df)
            
            # Calculate changes for changelog
            changes = {
                'students_count': len(students_clean),
                'new_records': 0,  # Would need comparison with previous version
                'updated_records': 0,  # Would need comparison with previous version
                'missing_data': students_clean.isnull().sum().sum(),
                'quality_score': round((1 - students_clean.isnull().sum().sum() / (len(students_clean) * len(students_clean.columns))) * 100, 2),
                'schema_version': self.version,
                'notes': 'Automated pipeline execution completed successfully',
                **validation_results
            }
            
            # Write changelog
            self.changelog.write_changelog_entry(self.version, changes)
            
            self.logger.info("Data pipeline completed successfully")
            return True
            
        except Exception as e:
            self.logger.error(f"Pipeline execution failed: {e}")
            return False


def main():
    """Main function to run the data pipeline."""
    pipeline = DataPipeline()
    
    print("="*60)
    print("CADEMYCODE DATA PIPELINE")
    print("="*60)
    print(f"Version: {DatabaseConfig.VERSION}")
    print(f"Timestamp: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    print("="*60)
    
    success = pipeline.run_pipeline()
    
    if success:
        print("\nSUCCESS: PIPELINE COMPLETED SUCCESSFULLY")
        print(f"Analytics database: {DatabaseConfig.ANALYTICS_DB}")
        print(f"Analytics CSV: {DatabaseConfig.ANALYTICS_CSV}")
        print(f"Changelog: {DatabaseConfig.CHANGELOG_FILE}")
        print(f"Error log: {DatabaseConfig.ERROR_LOG_FILE}")
    else:
        print("\nERROR: PIPELINE FAILED")
        print(f"Check error log: {DatabaseConfig.ERROR_LOG_FILE}")
        sys.exit(1)


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""
Test script for the data pipeline
=================================

This script tests the data pipeline functionality and demonstrates
its features including unit tests, changelog, and error logging.
"""

import sys
import os
import subprocess
from datetime import datetime

def test_pipeline():
    """Test the data pipeline script."""
    print("="*60)
    print("TESTING DATA PIPELINE")
    print("="*60)
    print(f"Test started: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    print()
    
    # Check if source database exists
    if not os.path.exists('cademycode.db'):
        print("ERROR: Source database 'cademycode.db' not found!")
        print("Please ensure the source database is in the current directory.")
        return False
    
    print("OK: Source database found")
    
    # Run the pipeline
    print("\nRunning data pipeline...")
    try:
        result = subprocess.run([sys.executable, 'data_pipeline.py'], 
                              capture_output=True, text=True, timeout=300)
        
        if result.returncode == 0:
            print("SUCCESS: Pipeline executed successfully")
            print("\nPipeline output:")
            print("-" * 40)
            print(result.stdout)
            print("-" * 40)
        else:
            print("ERROR: Pipeline execution failed")
            print("Error output:")
            print(result.stderr)
            return False
            
    except subprocess.TimeoutExpired:
        print("ERROR: Pipeline execution timed out")
        return False
    except Exception as e:
        print(f"ERROR: Error running pipeline: {e}")
        return False
    
    # Check output files
    print("\nChecking output files...")
    
    expected_files = [
        'cademycode_updated.db',
        'cademycode_analytics.db', 
        'student_analytics.csv',
        'changelog.txt',
        'pipeline_errors.log'
    ]
    
    all_files_exist = True
    for file in expected_files:
        if os.path.exists(file):
            size = os.path.getsize(file)
            print(f"OK: {file} ({size:,} bytes)")
        else:
            print(f"ERROR: {file} - NOT FOUND")
            all_files_exist = False
    
    # Display changelog if it exists
    if os.path.exists('changelog.txt'):
        print("\nLatest changelog entry:")
        print("-" * 40)
        try:
            with open('changelog.txt', 'r') as f:
                content = f.read()
                # Show only the last entry (last 20 lines)
                lines = content.split('\n')
                recent_lines = lines[-20:] if len(lines) > 20 else lines
                print('\n'.join(recent_lines))
        except Exception as e:
            print(f"Error reading changelog: {e}")
        print("-" * 40)
    
    return all_files_exist

if __name__ == "__main__":
    success = test_pipeline()
    
    print(f"\n{'='*60}")
    if success:
        print("SUCCESS: ALL TESTS PASSED")
        print("The data pipeline is working correctly!")
    else:
        print("ERROR: TESTS FAILED")
        print("Please check the error messages above.")
    print("="*60)
    
    sys.exit(0 if success else 1)

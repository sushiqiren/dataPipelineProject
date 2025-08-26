import sqlite3
import os

# Check if database exists
db_path = 'cademycode.db'
if not os.path.exists(db_path):
    print(f"❌ Database file '{db_path}' not found!")
    exit(1)

print(f"✅ Database file '{db_path}' exists")

# Connect to database
try:
    conn = sqlite3.connect(db_path)
    cursor = conn.cursor()
    
    # Get all tables
    cursor.execute("SELECT name FROM sqlite_master WHERE type='table'")
    tables = cursor.fetchall()
    
    print(f"\n📋 Available tables ({len(tables)} found):")
    for table in tables:
        table_name = table[0]
        print(f"  - {table_name}")
        
        # Get column info for each table
        cursor.execute(f"PRAGMA table_info({table_name})")
        columns = cursor.fetchall()
        print(f"    Columns: {', '.join([col[1] for col in columns])}")
        
        # Get row count
        cursor.execute(f"SELECT COUNT(*) FROM {table_name}")
        count = cursor.fetchone()[0]
        print(f"    Rows: {count}")
        print()
    
    conn.close()
    
except Exception as e:
    print(f"❌ Error accessing database: {e}")

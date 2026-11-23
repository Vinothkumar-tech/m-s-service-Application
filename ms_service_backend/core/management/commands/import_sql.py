from pathlib import Path
# pyrefly: ignore [missing-import]
from django.core.management.base import BaseCommand
# pyrefly: ignore [missing-import]
from django.db import connection

class Command(BaseCommand):
    help = 'Executes ms_software_complete_schema.sql into the configured database'

    def handle(self, *args, **options):
        # Locate SQL file
        sql_path = Path(__file__).resolve().parent.parent.parent.parent.parent / 'ms_software_complete_schema.sql'
        if not sql_path.exists():
            sql_path = Path('D:/flutter/ms_software_complete_schema.sql')

        if not sql_path.exists():
            self.stderr.write(f"SQL file not found at {sql_path}")
            return

        self.stdout.write(f"Reading SQL file: {sql_path}")
        with open(sql_path, 'r', encoding='utf-8') as f:
            sql_content = f.read()

        # Split into statements
        # Remove CREATE DATABASE and USE statements if sqlite
        is_sqlite = 'sqlite' in connection.vendor.lower()
        
        statements = []
        current = []
        for line in sql_content.splitlines():
            stripped = line.strip()
            if not stripped or stripped.startswith('--'):
                continue
            if is_sqlite and any(stripped.upper().startswith(x) for x in ['CREATE DATABASE', 'USE ', 'SET FOREIGN_KEY_CHECKS', 'ENGINE=INNODB', 'GENERATED ALWAYS AS']):
                continue
            current.append(line)
            if stripped.endswith(';'):
                stmt = '\n'.join(current).rstrip(';')
                if stmt.strip():
                    statements.append(stmt)
                current = []

        self.stdout.write(f"Executing {len(statements)} SQL statements on {connection.vendor} database...")
        success = 0
        with connection.cursor() as cursor:
            for stmt in statements:
                try:
                    cursor.execute(stmt)
                    success += 1
                except Exception as e:
                    self.stdout.write(self.style.WARNING(f"Skipped/Notice: {e}"))

        self.stdout.write(self.style.SUCCESS(f"Successfully processed SQL schema statements ({success} executed)!"))

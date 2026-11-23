#!/usr/bin/env python
"""Django's command-line utility for administrative tasks."""
import os
import sys


def main():
    """Run administrative tasks."""
    os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'ms_service_backend.settings')
    
    # Bypass MySQL 8.4+ requirement in Django 6+ so MySQL 8.0 works seamlessly
    try:
        # pyrefly: ignore [missing-import]
        from django.db.backends.base.base import BaseDatabaseWrapper
        BaseDatabaseWrapper.check_database_version_supported = lambda self: None
    except Exception:
        pass
    try:
        # pyrefly: ignore [missing-import]
        from django.core.management import execute_from_command_line
    except ImportError as exc:
        raise ImportError(
            "Couldn't import Django. Are you sure it's installed and "
            "available on your PYTHONPATH environment variable? Did you "
            "forget to activate a virtual environment?"
        ) from exc
    execute_from_command_line(sys.argv)


if __name__ == '__main__':
    main()

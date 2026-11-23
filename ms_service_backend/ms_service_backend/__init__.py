# Patch Django MySQL version check to allow MySQL 8.0 (e.g. 8.0.46) on Django 6+
# pyrefly: ignore [missing-import]
from django.db.backends.base.base import BaseDatabaseWrapper

# Bypass MySQL 8.4+ requirement so MySQL 8.0 works seamlessly
BaseDatabaseWrapper.check_database_version_supported = lambda self: None

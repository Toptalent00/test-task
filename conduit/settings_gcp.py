import os
from .settings import *  # noqa


if "SECRET_KEY" in os.environ:
    SECRET_KEY = os.environ["SECRET_KEY"]

DEBUG = os.getenv("DEBUG", "false").lower() == "true"

ALLOWED_HOSTS = [
    host.strip()
    for host in os.getenv("ALLOWED_HOSTS", "*").split(",")
    if host.strip()
]
if not ALLOWED_HOSTS:
    ALLOWED_HOSTS = ["*"]

_db_name = os.getenv("DB_NAME")
_db_user = os.getenv("DB_USER")
_db_password = os.getenv("DB_PASSWORD")
_db_host = os.getenv("DB_HOST")
_db_port = os.getenv("DB_PORT", "5432")

if all([_db_name, _db_user, _db_password, _db_host]):
    DATABASES = {
        "default": {
            "ENGINE": "django.db.backends.postgresql_psycopg2",
            "NAME": _db_name,
            "USER": _db_user,
            "PASSWORD": _db_password,
            "HOST": _db_host,
            "PORT": _db_port,
            "CONN_MAX_AGE": int(os.getenv("DB_CONN_MAX_AGE", "60")),
        }
    }

SECURE_PROXY_SSL_HEADER = ("HTTP_X_FORWARDED_PROTO", "https")
USE_X_FORWARDED_HOST = True

_BASE_DIR = globals().get("BASE_DIR", os.path.dirname(os.path.dirname(__file__)))
STATIC_ROOT = os.path.join(str(_BASE_DIR), "staticfiles")
STATICFILES_STORAGE = "whitenoise.storage.CompressedManifestStaticFilesStorage"

INSTALLED_APPS = list(globals().get("INSTALLED_APPS", []))
if "whitenoise.runserver_nostatic" not in INSTALLED_APPS:
    INSTALLED_APPS.insert(0, "whitenoise.runserver_nostatic")

_middleware_attr = "MIDDLEWARE" if "MIDDLEWARE" in globals() else "MIDDLEWARE_CLASSES"
_middleware = list(globals().get(_middleware_attr, []))
_whitenoise = "whitenoise.middleware.WhiteNoiseMiddleware"
_security = "django.middleware.security.SecurityMiddleware"
if _whitenoise not in _middleware:
    if _security in _middleware:
        _middleware.insert(_middleware.index(_security) + 1, _whitenoise)
    else:
        _middleware.insert(0, _whitenoise)
globals()[_middleware_attr] = _middleware

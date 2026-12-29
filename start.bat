
@echo off
title ALENA Warehouse - Startup
setlocal

REM ==========================================
REM 1. PROJECT PATHS
REM ==========================================

set "PROJECT_ROOT=%~dp0"
set "BACKEND_DIR=%~dp0BACKEND"
set "VENV_DIR=%~dp0venv"
set "PYTHON_EXE=%~dp0venv\Scripts\python.exe"

cd /d "%PROJECT_ROOT%"

echo.
echo ==========================================
echo       ALENA WAREHOUSE MANAGEMENT
echo ==========================================
echo.

REM ==========================================
REM 2. CHECK PROJECT FILES
REM ==========================================

echo Checking project structure...

if not exist "%BACKEND_DIR%\manage.py" (
    echo ERROR: manage.py was not found.
    echo Check the BACKEND folder.
    pause
    exit /b 1
)

if not exist "%BACKEND_DIR%\requirements.txt" (
    echo ERROR: requirements.txt was not found.
    pause
    exit /b 1
)

if not exist "%BACKEND_DIR%\static\" (
    echo ERROR: Source static directory was not found.
    pause
    exit /b 1
)

echo Project structure OK.
echo.


REM ==========================================
REM 3. CREATE VIRTUAL ENVIRONMENT IF NEEDED
REM ==========================================

echo Checking virtual environment...

if not exist "%PYTHON_EXE%" (

    echo Virtual environment not found.
    echo Creating virtual environment...

    where python >nul 2>&1

    if errorlevel 1 (
        echo ERROR: Python is not installed or not in PATH.
        pause
        exit /b 1
    )

    python -m venv "%VENV_DIR%"

    if errorlevel 1 (
        echo ERROR: Could not create virtual environment.
        pause
        exit /b 1
    )
)

if not exist "%PYTHON_EXE%" (
    echo ERROR: Virtual environment creation failed.
    pause
    exit /b 1
)

echo Virtual environment is ready.
echo.


REM ==========================================
REM 4. INSTALL REQUIREMENTS
REM ==========================================

echo Checking and installing required packages...

"%PYTHON_EXE%" -m pip install -r "%BACKEND_DIR%\requirements.txt"

if errorlevel 1 (
    echo ERROR: Package installation failed.
    pause
    exit /b 1
)

echo Requirements OK.
echo.


REM ==========================================
REM 5. DJANGO SYSTEM CHECK
REM ==========================================

cd /d "%BACKEND_DIR%"

echo Checking Django configuration...

"%PYTHON_EXE%" manage.py check

if errorlevel 1 (
    echo ERROR: Django configuration check failed.
    pause
    exit /b 1
)

echo Django configuration OK.
echo.


REM ==========================================
REM 6. DATABASE MIGRATIONS
REM ==========================================

echo Checking and applying database migrations...

"%PYTHON_EXE%" manage.py migrate --noinput

if errorlevel 1 (
    echo ERROR: Database migration failed.
    pause
    exit /b 1
)

echo Database is ready.
echo.


REM ==========================================
REM 7. STATIC FILES
REM ==========================================

echo Checking static directories...

REM Check source static directory
if not exist "%BACKEND_DIR%\static\" (
    echo ERROR: Source static directory does not exist.
    pause
    exit /b 1
)

REM Create staticfiles only if missing
if not exist "%BACKEND_DIR%\staticfiles\" (

    echo Creating staticfiles directory...

    mkdir "%BACKEND_DIR%\staticfiles"

    if errorlevel 1 (
        echo ERROR: Could not create staticfiles directory.
        pause
        exit /b 1
    )

) else (

    echo Staticfiles directory already exists.

)

REM Collect static files
echo.
echo Collecting static files...

"%PYTHON_EXE%" manage.py collectstatic --noinput

if errorlevel 1 (
    echo ERROR: Collectstatic failed.
    pause
    exit /b 1
)

echo Static files are ready.
echo.


REM ==========================================
REM 8. MEDIA DIRECTORY
REM ==========================================

echo Checking media directory...

if not exist "%BACKEND_DIR%\media\" (

    echo Creating media directory...

    mkdir "%BACKEND_DIR%\media"

    if errorlevel 1 (
        echo ERROR: Could not create media directory.
        pause
        exit /b 1
    )

) else (

    echo Media directory already exists.

)

echo Media directory is ready.
echo.


REM ==========================================
REM 9. CREATE ADMIN IF NOT EXISTS
REM ==========================================

REM IMPORTANT:
REM Change these credentials before deployment.

set "DJANGO_SUPERUSER_USERNAME=ahmadi"
set "DJANGO_SUPERUSER_EMAIL=ahmadi@gmail.com"
set "DJANGO_SUPERUSER_PASSWORD=ahmadi"

"%PYTHON_EXE%" manage.py shell -c "import os; from django.contrib.auth import get_user_model; from django.core.management import call_command; U=get_user_model(); field=U.USERNAME_FIELD; username=os.environ.get('DJANGO_SUPERUSER_'+field.upper(), os.environ.get('DJANGO_SUPERUSER_USERNAME')); user=U.objects.filter(**{field:username}).first(); print('Administrator already exists. Skipping.' if user and user.is_superuser else 'ERROR: Username exists but is not a superuser.' if user else 'Creating administrator...'); call_command('createsuperuser', interactive=False) if not user else None;"

if errorlevel 1 (
    echo ERROR: Could not create administrator.
    pause
    exit /b 1
)

set "DJANGO_SUPERUSER_USERNAME="
set "DJANGO_SUPERUSER_EMAIL="
set "DJANGO_SUPERUSER_PASSWORD="


REM ==========================================
REM 10. CHECK SERVER PORT
REM ==========================================

echo Checking server port...

powershell -NoProfile -Command "$c=New-Object System.Net.Sockets.TcpClient; try{$c.Connect('127.0.0.1',8000); exit 0}catch{exit 1}finally{$c.Dispose()}"

if not errorlevel 1 (
    echo ERROR: Port 8000 is already in use.
    echo Close the existing server before starting again.
    pause
    exit /b 1
)

echo Port 8000 is available.
echo.


REM ==========================================
REM 11. START DJANGO SERVER
REM ==========================================

echo Starting Django server...

start "ALENA Warehouse - Django Server" "%PYTHON_EXE%" manage.py runserver 127.0.0.1:8000

REM Wait until Django server responds
echo Waiting for Django server...

REM WAIT FOR DJANGO SERVER

powershell -NoProfile -Command "$ok=$false; for($i=0;$i -lt 30;$i++){ $c=New-Object System.Net.Sockets.TcpClient; try{$c.Connect('127.0.0.1',8000); $ok=$true; break}catch{Start-Sleep -Seconds 1}finally{$c.Dispose()} }; if(-not $ok){exit 1}"

if errorlevel 1 (
    echo ERROR: Django server did not start within 30 seconds.
    echo Please check the Django Server window.
    pause
    exit /b 1
)

REM ==========================================
REM 12. OPEN APPLICATION IN BROWSER
REM ==========================================

echo.
echo Django server is running successfully.
echo Opening warehouse application...

start "" "http://127.0.0.1:8000/"

echo.
echo ==========================================
echo       APPLICATION STARTED SUCCESSFULLY
echo ==========================================
echo.
echo Warehouse application is ready.
echo.
echo To stop the application:
echo Close the Django Server window
echo or press CTRL+C in that window.
echo.

timeout /t 5 >nul
exit /b 0

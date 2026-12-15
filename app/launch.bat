@echo off
chcp 65001 >nul
cd /d "%~dp0"
python -m pip install -r requirements.txt
if errorlevel 1 (
  echo.
  echo Dependency installation failed. Review the message above.
  pause
  exit /b 1
)
echo.
echo Starting D.A. HEMA LinkedIn BI Portal...
python -m streamlit run app.py
if errorlevel 1 pause

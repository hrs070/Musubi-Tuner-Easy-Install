@echo off
setlocal enabledelayedexpansion
Title Musubi-Easy-Install-V2

:: Set colors
set green=[92m
set yellow=[93m
set red=[91m
set reset=[0m

:: 1. Setup Folders
set "ROOT_DIR=%~dp0"
set "PYTHON_DIR=%ROOT_DIR%python_embeded"
set "MUSUBI_DIR=%ROOT_DIR%musubi-tuner"

:: 2. Download Python (Skip if exists)
if not exist "%PYTHON_DIR%\python.exe" (
    echo %yellow%[*] Downloading Python 3.10.11...%reset%
    powershell -Command "Invoke-WebRequest 'https://www.python.org/ftp/python/3.10.11/python-3.10.11-embed-amd64.zip' -OutFile 'py.zip'"
    powershell -Command "Expand-Archive -Path 'py.zip' -DestinationPath '%PYTHON_DIR%' -Force"
    del py.zip
)

:: 3. Configure the .pth (Strict local pathing)
echo %yellow%[*] Configuring Portable Pathing...%reset%
(
echo .
echo python310.zip
echo Lib/site-packages
echo ../musubi-tuner/src
echo import site
) > "%PYTHON_DIR%\python310._pth"

:: 4. Bootstrap Pip and UV
if not exist "%PYTHON_DIR%\Scripts\uv.exe" (
    echo %yellow%[*] Installing UV Engine...%reset%
    powershell -Command "Invoke-WebRequest 'https://bootstrap.pypa.io/get-pip.py' -OutFile '%PYTHON_DIR%\get-pip.py'"
    "%PYTHON_DIR%\python.exe" "%PYTHON_DIR%\get-pip.py" --no-warn-script-location
    "%PYTHON_DIR%\python.exe" -m pip install uv
)

:: 5. Clone Musubi
if not exist "%MUSUBI_DIR%" (
    echo %yellow%[*] Cloning Musubi Tuner...%reset%
    git clone https://github.com/kohya-ss/musubi-tuner.git "%MUSUBI_DIR%"
)

:: 6. Install AI Requirements
echo %green%[*] Installing Torch and GUI Stack...%reset%
:: Use double quotes around the .[extras] to prevent batch crashes
set "UV_CMD=%PYTHON_DIR%\python.exe -m uv pip install --no-cache --link-mode=copy"

%UV_CMD% torch==2.5.1 torchvision torchaudio --index-url https://download.pytorch.org/whl/cu124
%UV_CMD% triton-windows sageattention toml gradio

echo %green%[*] Installing Musubi GUI and Core...%reset%
cd /d "%MUSUBI_DIR%"
:: Double quotes here are the "Final Boss" fix for the brackets
"..\%PYTHON_DIR%\python.exe" -m uv pip install --no-cache --link-mode=copy -e ".[gui,cu128]"
"..\%PYTHON_DIR%\python.exe" -m uv pip install --no-cache --link-mode=copy -r requirements.txt

:: 7. Create Launcher
echo %yellow%[*] Creating Run_Musubi.bat...%reset%
(
echo @echo off
echo set "PYTHONPATH=%%~dp0musubi-tuner\src;%%PYTHONPATH%%"
echo cd /d "%%~dp0musubi-tuner"
echo ..\python_embeded\python.exe src\musubi_tuner\gui\gui.py
echo pause
) > "%ROOT_DIR%Run_Musubi.bat"

echo %green%::::::::::::::: INSTALLATION SUCCESSFUL :::::::::::::::%reset%
pause
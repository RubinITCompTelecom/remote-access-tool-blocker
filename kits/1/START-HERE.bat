@echo off
rem PROGRAM 1 - block the remote-access scam PROGRAMS on this PC (Windows App Control).
rem No antivirus needed. Opens the window (Run-BlockProgramsGui.bat), which asks for
rem administrator rights once. Console fallback: Run-RmmAppControl.bat.
rem The path is captured before use so a folder such as "kit (1)" still works.
set "RAT_SELF=%~dp0Run-BlockProgramsGui.bat"
if not exist "%RAT_SELF%" (
    echo Run-BlockProgramsGui.bat is missing next to this file.
    pause
    exit /b 1
)
call "%RAT_SELF%" %*

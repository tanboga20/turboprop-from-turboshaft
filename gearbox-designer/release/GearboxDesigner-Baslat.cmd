@echo off
rem Starts GearboxDesigner.exe with the folder of the MATLAB Runtime R2023b put on the PATH of
rem the program alone. For a computer whose PATH does not hold it: the installer cannot add
rem it to a PATH that is long already. The Runtime is taken from the registry, else from the
rem usual folders of the Runtime and of MATLAB R2023b.
setlocal
set "RT="
for /f "tokens=2,*" %%a in ('reg query "HKLM\SOFTWARE\MathWorks\MATLAB Runtime\23.2" /v MATLABROOT 2^>nul') do set "RT=%%b"
if defined RT if not exist "%RT%\runtime\win64\mclmcrrt23_2.dll" set "RT="
if not defined RT if exist "%ProgramFiles%\MATLAB\MATLAB Runtime\R2023b\runtime\win64\mclmcrrt23_2.dll" set "RT=%ProgramFiles%\MATLAB\MATLAB Runtime\R2023b"
if not defined RT if exist "%ProgramFiles%\MATLAB\R2023b\runtime\win64\mclmcrrt23_2.dll" set "RT=%ProgramFiles%\MATLAB\R2023b"
if not defined RT goto missing
set "PATH=%RT%\runtime\win64;%PATH%"
if not "%~1"=="" goto wait
start "" "%~dp0GearboxDesigner.exe"
exit /b 0
:wait
"%~dp0GearboxDesigner.exe" %*
exit /b %ERRORLEVEL%
:missing
echo MATLAB Runtime R2023b bulunamadi. / The MATLAB Runtime R2023b was not found.
echo https://www.mathworks.com/products/compiler/matlab-runtime.html
pause
exit /b 1

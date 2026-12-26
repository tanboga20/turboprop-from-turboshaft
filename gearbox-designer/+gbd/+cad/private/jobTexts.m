function [batch, howTo] = jobTexts(J)
%JOBTEXTS run_all.bat and NASIL_CALISTIRILIR.txt of a CATIA job, from its lists J.scripts and
%   J.exports (gbd.cad.writeJob).

batch = batchText(J);
howTo = howToText(J);
end

function txt = batchText(J)
% run_all.bat, ASCII. It finds the folder Aktarım by its first letters and takes the short
% name of the temporary folder, so that it holds no letter outside ASCII and CATIA gets none.
% robocopy /XC /XN /XO copies only files that are not there yet; its codes from 8 on are
% errors.
folders = 'Betikler CAD GeriOkuma';
back = {};
if any(strcmp({J.scripts.kind}, 'drawing'))
    folders = [folders ' Resimler'];
    back = {'robocopy "%STAGE%\Resimler" "%~dp0Resimler" /E /XC /XN /XO /XD tmp >nul'
        'if errorlevel 8 goto nocopy'};
end
run = strcat('call :run "', [{J.scripts.file}, {J.exports.file}], '" || goto stopped');
txt = strjoin([{'@echo off'
    'setlocal'
    ['rem ' J.name ': builds parts and assembly in a running CATIA V5. CATIA is not started.']
    ['set "JOB=' J.name '"']
    'for %%I in ("%TEMP%") do set "STAGE=%%~sI\GearboxDesigner\cad\%JOB%"'
    'set "HOST=%SystemRoot%\SysWOW64\cscript.exe"'
    ['for %%F in (' folders ') do (']
    '  robocopy "%~dp0%%F" "%STAGE%\%%F" /E /XC /XN /XO >nul'
    '  if errorlevel 8 goto nocopy'
    ')'
    'if not exist "%STAGE%\Aktarim" mkdir "%STAGE%\Aktarim"'}; run(:); {'echo All scripts have run.'
    'goto back'
    ':stopped'
    'echo CATIA V5 is not open or does not answer. Open it and start run_all.bat again.'
    ':back'
    'robocopy "%STAGE%\CAD" "%~dp0CAD" /E /XC /XN /XO /XD tmp >nul'
    'if errorlevel 8 goto nocopy'}; back(:); {'robocopy "%STAGE%\GeriOkuma" "%~dp0GeriOkuma" /E /XF *.step *.alerts >nul'
    'if errorlevel 8 goto nocopy'
    'for /d %%D in ("%~dp0Aktar*") do robocopy "%STAGE%\Aktarim" "%%D" /E /XC /XN /XO >nul'
    'echo Results: "%~dp0CAD"'
    'pause'
    'exit /b 0'
    ':nocopy'
    'echo Files could not be copied between "%~dp0" and "%STAGE%".'
    'pause'
    'exit /b 1'
    ':run'
    'echo %~1'
    'if not exist "%STAGE%\Betikler\%~1" ('
    '  echo This script is missing. A virus scanner may have removed it.'
    '  echo Look at the protection history of Windows Security. The other scripts go on.'
    '  exit /b 0'
    ')'
    '"%HOST%" //nologo "%STAGE%\Betikler\%~1"'
    'if %ERRORLEVEL%==2 exit /b 2'
    'exit /b 0'
    ''}], sprintf('\r\n'));
end

function txt = howToText(J)
% NASIL_CALISTIRILIR.txt in both languages, with a byte order mark for the Windows editor.
order = strjoin(strcat({'   '}, [{J.scripts.file}, {J.exports.file}]), newline);
part = cell(1, 2);
lang = {'tr', 'en'};
script = {'<betik>', '<script>'};
for k = 1:2
    say = @(key, varargin) sprintf(gbd.ui.str(['cadjob_howto_' key], lang{k}), varargin{:});
    part{k} = strjoin({say('title', J.name), '', say('open'), say('run'), say('hand'), ...
        sprintf('   C:\\Windows\\SysWOW64\\cscript.exe //nologo %s.wsf', script{k}), say('order'), order, ...
        say('back'), say('app')}, newline);
    if any(strcmp({J.scripts.kind}, 'drawing'))
        part{k} = [part{k} newline newline say('drawings')];
    end
    if any(strcmp({J.scripts.partId}, 'assembly_motion'))
        s = J.scripts(strcmp({J.scripts.partId}, 'assembly_motion'));
        part{k} = [part{k} newline newline sprintf(gbd.ui.str('cadassembly_motion_howto', lang{k}), ...
            extractAfter(s.result, 'CAD\'), gbd.ui.fmt(gbd.cad.rule('motion_turn_s'), lang{k}))];
    end
end
txt = [char(65279) strrep(strjoin(part, sprintf('\n\n%s\n\n', repmat('-', 1, 60))), newline, sprintf('\r\n')) ...
    sprintf('\r\n')];
end

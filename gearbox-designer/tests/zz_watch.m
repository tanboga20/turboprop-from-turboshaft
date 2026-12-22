function zz_watch()
M = zz_mark(); if isempty(M) || isempty(M.what), return, end
s = toc(M.t); persistent told last
if isempty(last) || ~isequal(last, M.what) || s < 30, told = 0; last = M.what; end
if s > 30 && told == 0
    told = 1; zz_log('  slow (%.0f s) in %s: %s', s, M.what, stack()); zz_log('  %s', zz_state()); zz_cpu();
end
if s > M.limit
    zz_log('@@ HANG %.0f s in %s: %s', s, M.what, stack()); zz_mark('ending', 1e4);
    system(sprintf('start "" /b powershell -NoProfile -Command "Start-Sleep 60; taskkill /F /T /PID %d" >nul 2>&1', feature('getpid')));   % zz_js draws, which may wait too
    zz_log('  %s', zz_state()); zz_log('  %s', zz_procs()); zz_log('  js: %s', zz_js()); pause(1);
    system(sprintf('taskkill /F /T /PID %d', feature('getpid')));
end
end
function t = stack()
s = dbstack; s = s(3:end); s = s(1:min(end, 7)); t = strjoin(compose('%s:%d', string({s.name})', [s.line]'), ' < ');
end

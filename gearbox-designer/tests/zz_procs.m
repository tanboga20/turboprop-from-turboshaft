function t = zz_procs()
% memory of the browser processes and of this MATLAB, free memory of the machine
[~, o] = system('powershell -NoProfile -Command "(Get-Process MATLABWindow -EA 0 | Sort-Object WorkingSet64 -Descending | ForEach-Object { [int]($_.WorkingSet64/1MB) }) -join '' ''; [int]((Get-Process MATLAB -EA 0 | Measure-Object WorkingSet64 -Maximum).Maximum/1MB); [int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory/1KB)"');
o = strsplit(strtrim(o), newline); t = sprintf('browser MB [%s] MATLAB %s free %s', strtrim(o{1}), strtrim(o{min(end, 2)}), strtrim(o{end}));
end

function mb = freeMemory()
%FREEMEMORY The memory of the computer that no program uses now.
%   mb = gbd.calc.shared.freeMemory() in MB, NaN where MATLAB does not know it (it does on Windows only).

try
    [~, s] = memory;
    mb = s.PhysicalMemory.Available / 2^20;
catch
    mb = NaN;
end
end

function zt(files, names)
r = runtests(strcat('tests/', files, '.m'), 'ProcedureName', names);
for q = r
    fprintf('@@ %s %d %.0f s\n', q.Name, q.Passed, q.Duration);
    if ~q.Passed
        try
            s = q.Details.DiagnosticRecord(1).Report; fprintf('@@   %s\n', strrep(s(1:min(end, 1100)), newline, ' | '));
        catch
        end
    end
end
end

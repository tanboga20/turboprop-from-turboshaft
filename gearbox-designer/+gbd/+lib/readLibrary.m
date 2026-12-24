function T = readLibrary(file, numericVars)
%READLIBRARY Read a library CSV independent of the Windows locale.
%   ';' delimiter, '.' decimal separator, UTF-8, text as string, empty cell = NaN.
%   numericVars may be empty: every column is text (the dictionary data/strings.csv).
%   A table read is kept for the MATLAB session, up to KEPT of them, and given again while
%   the file has the same size and time of last change (the pages of the app ask for the
%   libraries at every input); a changed file is read again. A file of the folder data/ of the app
%   is looked at once a second at most, as a calculation asks for it thousands of times.

KEPT = 100;
FRESH = 1;                             % [s] a file of the app's own data is not looked at again within this time
persistent tables looked own
if isempty(tables)
    [tables, looked] = deal(containers.Map(), containers.Map());
    own = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data');
end
name = strjoin([{char(file)}, reshape(cellstr(numericVars), 1, [])], '|');
if isKey(looked, name)
    last = looked(name);
    if toc(last.at) < FRESH
        T = last.T;
        return
    end
end
f = java.io.File(char(file));
key = strjoin([{char(file), sprintf('%d %d', f.lastModified(), f.length())}, ...
    reshape(cellstr(numericVars), 1, [])], '|');
if f.isAbsolute() && isKey(tables, key)
    T = tables(key);
    if startsWith(name, own)
        looked(name) = struct('T', T, 'at', tic);
    end
    return
end
opts = delimitedTextImportOptions('Delimiter', ';', 'Encoding', 'UTF-8', ...
    'VariableNamesLine', 1, 'DataLines', 2, 'ExtraColumnsRule', 'error');
hdr = readlines(file, 'Encoding', 'UTF-8');
names = strsplit(strtrim(hdr(1)), ';');
opts.VariableNames = names;
isNum = ismember(names, numericVars);
opts.VariableTypes = repmat({'string'}, 1, numel(names));
opts.VariableTypes(isNum) = {'double'};
if any(isNum)
    opts = setvaropts(opts, names(isNum), 'DecimalSeparator', '.', 'ThousandsSeparator', '');
end
opts = setvaropts(opts, names(~isNum), 'WhitespaceRule', 'preserve', 'EmptyFieldRule', 'auto');
T = readtable(file, opts);
if f.isAbsolute()                      % a relative name depends on the current folder
    if tables.Count >= KEPT
        remove(tables, keys(tables));
    end
    tables(key) = T;
end
end

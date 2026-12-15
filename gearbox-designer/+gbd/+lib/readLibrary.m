function T = readLibrary(file, numericVars)
%READLIBRARY Read a library CSV independent of the Windows locale.
%   ';' delimiter, '.' decimal separator, UTF-8, text as string, empty cell = NaN.
%   numericVars may be empty: every column is text (the dictionary data/strings.csv).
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
end

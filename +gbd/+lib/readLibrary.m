function T = readLibrary(file, numericVars)
%READLIBRARY Read a library CSV independent of the Windows locale.
%   ';' delimiter, '.' decimal separator, UTF-8, text as string, empty cell = NaN.
opts = delimitedTextImportOptions('Delimiter', ';', 'Encoding', 'UTF-8', ...
    'VariableNamesLine', 1, 'DataLines', 2, 'ExtraColumnsRule', 'error');
hdr = readlines(file, 'Encoding', 'UTF-8');
names = strsplit(strtrim(hdr(1)), ';');
opts.VariableNames = names;
isNum = ismember(names, numericVars);
opts.VariableTypes = repmat({'string'}, 1, numel(names));
opts.VariableTypes(isNum) = {'double'};
opts = setvaropts(opts, names(isNum), 'DecimalSeparator', '.', 'ThousandsSeparator', '');
opts = setvaropts(opts, names(~isNum), 'WhitespaceRule', 'preserve', 'EmptyFieldRule', 'auto');
T = readtable(file, opts);
end

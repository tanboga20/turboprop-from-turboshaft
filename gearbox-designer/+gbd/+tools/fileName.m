function name = fileName(title, lang)
%FILENAME A title as the name of a file, without an extension.
%   name = gbd.tools.fileName(title, lang) leaves out the characters a Windows file name
%   cannot hold (< > : " / \ | ? * and control characters), keeps one space between words
%   and no dot or space at its end; it is the word export_default_name of the dictionary
%   when nothing is left or a device name of Windows (CON, PRN, AUX, NUL, COM1-9, LPT1-9) is.

name = char(title);
name(name < 32) = [];
name = regexprep(name, '[<>:"/\\|?*]', '');
name = regexprep(strtrim(regexprep(name, '\s+', ' ')), '[\s.]+$', '');
if isempty(name) || ~isempty(regexpi(name, '^(con|prn|aux|nul|com\d|lpt\d)$', 'once'))
    name = gbd.ui.str('export_default_name', lang);
end
end

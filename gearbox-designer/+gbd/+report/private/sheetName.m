function name = sheetName(title, taken)
%SHEETNAME A title as the name of a sheet that is not taken yet.
%   name = sheetName(title, taken): the title without the characters a sheet name cannot
%   hold ([ ] : * ? / \), at most 31 characters, no apostrophe or space at either end;
%   History, which Excel keeps for itself, and a name in taken (Excel compares them
%   without case) are numbered ' (2)', ' (3)', ... within the 31 characters.

base = regexprep(char(title), '[\[\]:*?/\\]', '');
base = regexprep(base(1:min(end, 31)), '^[\s'']+|[\s'']+$', '');
if isempty(base)
    base = 'Data';
end
name = base;
n = 1;
while any(strcmpi(name, [taken, {'History'}]))
    n = n + 1;
    tag = sprintf(' (%d)', n);
    name = [strtrim(base(1:min(end, 31 - numel(tag)))) tag];
end
end

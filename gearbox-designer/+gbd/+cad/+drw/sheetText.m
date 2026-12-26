function s = sheetText(s)
%SHEETTEXT A text as it goes to CATIA and is compared with what comes back: without tabs and
%   line ends, which separate the fields and rows of the files between them, with single
%   spaces, and none at its ends.

s = strtrim(regexprep(char(s), '\s+', ' '));
end

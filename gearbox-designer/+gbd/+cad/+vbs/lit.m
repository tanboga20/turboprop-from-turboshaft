function s = lit(text)
%LIT A text as a VBScript string expression of ASCII characters.
%   s = gbd.cad.vbs.lit(text): the ASCII parts in quotes with every " doubled, each other
%   character, and each control character, as ChrW(n), joined by &:
%     Dişli  gives  "Di" & ChrW(351) & "li"
%   The scripts are ASCII files, as the script host reads them in the code page of Windows.

text = char(text);
part = {};
from = 1;
for k = 1:numel(text)
    if text(k) < ' ' || text(k) > '~'
        part = [part, quoted(text(from:k - 1)), {sprintf('ChrW(%d)', text(k))}]; %#ok<AGROW>
        from = k + 1;
    end
end
part = [part, quoted(text(from:end))];
if isempty(part)
    part = {'""'};
end
s = strjoin(part, ' & ');
end

function c = quoted(text)
% The text in quotes as one cell, no cell for an empty text.
c = {};
if ~isempty(text)
    c = {['"' strrep(text, '"', '""') '"']};
end
end

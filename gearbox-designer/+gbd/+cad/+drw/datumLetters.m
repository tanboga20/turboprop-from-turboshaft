function letters = datumLetters(n)
%DATUMLETTERS The first n datum letters of a drawing.
%   letters = gbd.cad.drw.datumLetters(n) is the 1 x n cellstr 'A', 'B', ..., without I, O
%   and Q, which read as 1 and 0 (the letters gbd.calc.gdt.frame takes).
%   Error gbd:drw:datums for more than the 23 letters there are.

letters = num2cell(setdiff('A':'Z', 'IOQ'));
if n > numel(letters)
    error('gbd:drw:datums', 'There are %d datum letters, not %d.', numel(letters), n);
end
letters = letters(1:n);
end

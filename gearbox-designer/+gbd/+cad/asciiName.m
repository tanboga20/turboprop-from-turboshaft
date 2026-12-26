function s = asciiName(text)
%ASCIINAME A text as a file name of ASCII characters.
%   s = gbd.cad.asciiName(text) writes the Turkish letters without their marks (ç c, ğ g,
%   ı i, İ I, ö o, ş s, ü u, the capitals alike) and '_' for every other character that is
%   not a letter A-Z or a-z, a digit, '.', '_' or '-'. The file names and paths CATIA
%   works with pass through it.

s = char(text);
from = 'çğıöşüÇĞİÖŞÜ';
to = 'cgiosuCGIOSU';
[found, k] = ismember(s, from);
s(found) = to(k(found));
s = regexprep(s, '[^A-Za-z0-9._-]', '_');
end

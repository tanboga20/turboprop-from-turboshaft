function k = searchKey(s)
%SEARCHKEY A text as the tool search compares it: lower case, the i of Turkish folded.
%   k = gbd.tools.searchKey(s) is s (char or string) in lower case with the dotted
%   capital İ, the dotless ı and the capital I all written i, and the combining dot above
%   (U+0307, which some lower-case conversions leave after an i) dropped, so that "İZ",
%   "iz" and "IZ" give one key. Every other character, the spaces included, stays.

k = char(s);
k = strrep(k, char(775), '');       % the combining dot above
k = strrep(k, char(304), 'i');      % İ
k = strrep(k, char(305), 'i');      % ı
k = strrep(k, 'I', 'i');
k = lower(k);
end

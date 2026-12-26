function verifySays(tc, text, facts, what)
%VERIFYSAYS A text says its facts, whatever its wording is.
%   verifySays(tc, text, facts)
%   verifySays(tc, text, facts, what)   what names the text in a failure
%
%   text is a char, or the cell {tr, en} of the same text in both languages: the facts
%   are then looked up in each, the numbers in the format of its language, and neither
%   may be empty. facts is a cell, each fact one of
%     char        a symbol, a unit, a document, an input's label: it stands in the text.
%                 The case of letters does not count, a symbol counts in its source form
%                 (S_H, S_{H,min}) and as the page shows it (SH, SH,min), a number or a
%                 unit only as a whole ('1,2' is not found in '11,25', 'N' not in 'MN')
%     number      the text gives this number: a number of it, read in its language, is
%                 the fact rounded to the digits shown (1.5439 is given by 1,54 and by
%                 1,5439, not by 1,6)
%                 A word of tests/fixtures/same_words.csv or a term of data/terms.csv is
%                 found by any word that names the same thing, new or old, so that
%                 'çember' is said by 'halka' too and 'none' by 'no' or 'without'
%     cellstr     one of these stands in the text
%     struct      with the fields tr and en, each one of the above: the fact of a language
%   A fact is something the reader needs: what is concerned, how large it is, its limit,
%   its source, what to change and in which direction. A whole sentence is no fact.
%   missingFacts looks the facts up.
%
%   Shared helper of the tests (not a test itself).

if nargin < 4
    what = '';
end
if ~iscell(text)
    tc.verifyNotEmpty(strtrim(char(text)), strtrim(['no text: ' what]));
end
missing = missingFacts(text, facts);
tc.verifyEmpty(missing, strtrim([what ' ' strjoin(missing, newline)]));
end

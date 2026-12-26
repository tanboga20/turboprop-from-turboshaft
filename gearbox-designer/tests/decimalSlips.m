function bad = decimalSlips(html, lang)
%DECIMALSLIPS The numbers of a page that are not written as its language writes them.
%   bad = decimalSlips(html, lang) takes the text a reader sees on an HTML page (no style, no
%   picture, no attribute) and returns, each with the words round it, every number in the way of
%   the other language: a decimal point or a comma between thousands on a Turkish page ('tr'), a
%   decimal comma or a point between thousands on an English one ('en'). {} when there is none.
%   No number: a subscript (L_10,100 is L10 at 100 % torque) and an entry of a list. Left out by
%   what stands before it: the number of a paragraph, a table, a document, a material or a version
%   ('CS 23.562', 'madde 5.4', '1.6587'), which every language writes with its points. A number that
%   both ways allow, 1.250 and 1,250, cannot be told apart here: the test compares the two pages.
%
%   Shared helper of the tests (not a test itself).

[decimal, group] = deal(',', '\.');
if strcmp(lang, 'en')
    [decimal, group] = deal('\.', ',');
end
text = regexprep(html, '<(style|script)[^>]*>.*?</\1>', ' ');
text = regexprep(text, '<sub>.*?</sub>', '');
text = regexprep(text, '<[^>]*>', ' ');
text = regexprep(strrep(text, '&nbsp;', ' '), '\s+', ' ');
[from, to] = regexp(text, '(?<![\w.,/:\-])\d+([.,]\d+)+(?![\w/])');
own = ['^(\d+(' decimal '\d+)?|[1-9]\d{0,2}(' group '\d{3})+(' decimal '\d+)?|\d+(\.\d{1,2}){2,})$'];   % the last: a chapter, 15.3.5
NAMES = ['((CS|FAR|CFR|AMC|AC|Part|Bölüm|bölüm|madde|clause|Clause|Section|section|sec\.|Tablo|Table|tablo|table|' ...
    'Şekil|Figure|figure|Eq\.|eq\.|denklem|Denklem|Formula|formula|Annex|Ek|§|v|sürüm|version|Rev\.|No\.|W\.-Nr\.|' ...
    'patent|Patent|patenti|US|doi|ISO [\d\-:]+,?|DIN [\d\-:]+,?|AGMA [\w\-]+,?)\s?|\d+\.\d+(\.\d+)*(–|, | ve | and ))$'];
bad = {};
for k = 1:numel(from)
    number = text(from(k):to(k));
    before = text(max(1, from(k) - 24):from(k) - 1);
    if isempty(regexp(number, own, 'once')) && isempty(regexp(before, NAMES, 'once'))
        bad{end + 1} = [before number text(to(k) + 1:min(end, to(k) + 12))]; %#ok<AGROW>
    end
end
end

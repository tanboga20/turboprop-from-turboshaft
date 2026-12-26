function s = section(page, lang, tool)
%SECTION The glossary at the end of a report: the words its pages use, explained.
%   s = gbd.terms.section(page, lang) finds the words of the glossary (gbd.terms.find) in page,
%   the HTML of a report in lang, and gives a section of its own (id glossary) with the
%   explanation of each, by name; '' when it uses none. The pages it stands in take the style
%   sheet gbd.terms.html('css') too.
%   s = gbd.terms.section(page, lang, tool) reads a word of two meanings as the page of tool
%   does. The report on paper has no word to click, so its glossary holds the words of this
%   report only, not the whole one.

if nargin < 3
    tool = '';
end
k = gbd.terms.find(regexprep(page, '"data:[^"]*"', '""'), lang, tool);
s = '';
if isempty(k)
    return
end
order = gbd.terms.search('', lang);
k = order(ismember(order, k));
s = sprintf('<section class="card terms" id="glossary">\n<h2>%s</h2>\n<p class="muted">%s</p>\n%s\n</section>\n', ...
    gbd.ui.esc(gbd.ui.str('terms_section', lang)), gbd.ui.esc(gbd.ui.str('terms_section_note', lang)), ...
    gbd.terms.html(k, lang));
end

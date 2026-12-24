function html = guideHtml(g, T)
%GUIDEHTML The guide of a trace entry as HTML: its six parts under their headings.
%   html = guideHtml(g, T): g is the guide of the entry in the language of the texts T
%   (gbd.trace.guide; texts), '' when it is empty. Each part with an item stands under
%   its heading (html_guide_purpose ... html_guide_assumptions of the dictionary): the
%   purpose as paragraphs, the other parts as lists. The first line of an item is prose,
%   each further line a relation on a line of its own (class rel), every line typeset by
%   gbd.ui.typesetHtml. Used by gbd.report.entryHtml.

parts = {'purpose', 'method', 'design', 'meaning', 'next', 'assumptions'};
if all(cellfun(@(p) isempty(g.(p)), parts))
    html = '';
    return
end
out = {sprintf('<div class="guide">\n')};
for p = parts
    items = g.(p{1});
    if isempty(items)
        continue
    end
    out{end + 1} = sprintf('<h4>%s</h4>\n', esc(T.(['html_guide_' p{1}]))); %#ok<AGROW>
    texts = cellfun(@itemHtml, items, 'UniformOutput', false);
    if strcmp(p{1}, 'purpose')
        out{end + 1} = sprintf('<p>%s</p>\n', texts{:}); %#ok<AGROW>
    else
        out{end + 1} = sprintf('<ul>\n%s</ul>\n', sprintf('<li>%s</li>\n', texts{:})); %#ok<AGROW>
    end
end
out{end + 1} = sprintf('</div>\n');
html = [out{:}];
end

function s = itemHtml(item)
% One item: its first line as prose, each further line a relation.
lines = strsplit(item, newline);
s = gbd.ui.prose(lines{1}, 'html');
for k = 2:numel(lines)
    s = [s '<span class="rel">' gbd.ui.prose(lines{k}, 'html') '</span>']; %#ok<AGROW>
end
end

function g = guide(purpose, method, design, meaning, next, assumptions)
%GUIDE The guide of a calculation trace entry in one language: six parts.
%   g = gbd.trace.guide(purpose, method, design, meaning, next, assumptions)
%   g = gbd.trace.guide()   the empty guide of an entry that has none
%
%   The guide reads a step to a colleague, in this order:
%     purpose      what the step finds and why the design needs it
%     method       the relations used, each after a sentence that says what it computes
%                  and defines its symbols, with the standard or source and its place
%     design       the main relations with this design's numbers substituted, step by
%                  step from the entry's own rows (gbd.trace.guideCalc)
%     meaning      each check against its limit with its margin, the check that governs
%                  and what moves it (gbd.trace.guideChecks)
%     next         which outputs feed which later step, named by its title and id; the
%                  last step of a run says that it is the last
%     assumptions  the fixed assumptions of the step, in plain words
%   Each argument is a text or a cell of texts, the items of the part; g has the six
%   fields, each a 1xn cell row of char. An item is plain text in its language, its
%   numbers in the format of the language (gbd.ui.fmt). Trace symbols are written as the
%   tables write them, the subscript after the first underscore (F_t1, σ_H,sp, K_Hβ,lim),
%   a power as ^(…) or a superscript character (d_o⁴). The first line of an item is
%   prose; every further line (after a newline) is a relation, set on a line of its own
%   (gbd.ui.typesetHtml, gbd.report.entryHtml). A guide text holds no id with an
%   underscore that is not such a symbol: no parameter id, file or field name.
%   An entry carries its guide in Turkish and English (guide_tr, guide_en of
%   gbd.trace.entry); gbd.trace.Recorder gives an entry without them the empty guide.

parts = {'purpose', 'method', 'design', 'meaning', 'next', 'assumptions'};
if nargin == 0
    g = cell2struct(repmat({cell(1, 0)}, numel(parts), 1), parts, 1);
    return
end
narginchk(6, 6);
values = {purpose, method, design, meaning, next, assumptions};
for k = 1:numel(values)
    v = values{k};
    if ischar(v) || isstring(v)
        v = {char(v)};
    end
    if ~iscell(v) || ~all(cellfun(@(x) ischar(x) && (isrow(x) || isempty(x)), v))
        error('gbd:trace:guide', 'The part %s of a guide must be a text or a cell of texts.', parts{k});
    end
    values{k} = reshape(v(~cellfun(@isempty, v)), 1, []);
end
g = cell2struct(reshape(values, [], 1), parts, 1);
end

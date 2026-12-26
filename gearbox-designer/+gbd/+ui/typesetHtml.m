function html = typesetHtml(text)
%TYPESETHTML A line of the calculation trace guide as HTML, its symbols typeset.
%   html = gbd.ui.typesetHtml(text)
%
%   text is one line of an item of a trace guide (gbd.trace.guide): prose or a relation
%   in trace symbols. Every symbol with an underscore (gbd.trace.symbolPattern: F_t1,
%   σ_H,sp, n_sets,N=3) or with the tag of a stage (N,2) is written by
%   gbd.ui.symbolHtml, its subscript or tag set lower (F<sub>t1</sub>, N<sub>2</sub>);
%   a power written ^(…) or ^x is set as a superscript, its content
%   typeset in turn ((C/P_100)^(10/3), K_Hβ^(N_F), 10^−6 with its sign); a caret with no
%   power after it, or with an unclosed parenthesis, stays as written; superscript
%   characters (d_o⁴, 10⁶) stay as they are. Every other character is escaped
%   (gbd.ui.esc), so the HTML shows no underscore of a symbol. gbd.report.entryHtml
%   writes the guide of an entry with it.

text = char(text);
k = find(text == '^', 1);
if isempty(k)
    html = symbols(text);
    return
end
before = symbols(text(1:k - 1));
rest = text(k + 1:end);
if ~isempty(rest) && rest(1) == '('
    depth = 0;
    stop = 0;
    for j = 1:numel(rest)
        depth = depth + (rest(j) == '(') - (rest(j) == ')');
        if depth == 0
            stop = j;
            break
        end
    end
    if stop == 0                                   % no closing parenthesis: as written
        html = [before gbd.ui.esc('^') gbd.ui.typesetHtml(rest)];
        return
    end
    power = rest(2:stop - 1);
    rest = rest(stop + 1:end);
else
    power = regexp(rest, '^[−-]?[^\s·/+\-−=(),;:]*', 'match', 'once');
    if isempty(regexprep(power, '^[−-]', ''))     % no power after the caret: as written
        html = [before gbd.ui.esc('^') gbd.ui.typesetHtml(rest)];
        return
    end
    rest = rest(numel(power) + 1:end);
end
html = [before '<sup>' gbd.ui.typesetHtml(power) '</sup>' gbd.ui.typesetHtml(rest)];
end

function html = symbols(text)
% The symbols with an underscore or a stage tag typeset, the rest escaped.
[tok, at, to] = regexp(text, gbd.trace.symbolPattern(), 'match', 'start', 'end');
html = '';
from = 1;
for i = 1:numel(tok)
    if ~contains(tok{i}, {'_', ','})
        continue
    end
    html = [html gbd.ui.esc(text(from:at(i) - 1)) gbd.ui.symbolHtml(tok{i})]; %#ok<AGROW>
    from = to(i) + 1;
end
html = [html gbd.ui.esc(text(from:end))];
end

function s = prose(text, mode)
%PROSE A text with symbols in it as a reader sees it: in HTML or as plain text.
%   s = gbd.ui.prose(text, 'html')    the text escaped (gbd.ui.esc), every symbol in it
%                                     typeset: a trace symbol with its subscript or the
%                                     tag of a stage and a power (gbd.ui.typesetHtml:
%                                     z_s, S_H,min, N,2, d_o^4) and a TeX symbol with a
%                                     braced subscript (C_{0,req}, M_{alt}: gbd.ui.sym);
%                                     every file citation (gbd.ui.citationPattern) in
%                                     code font, <code>rgb_layout.m:48</code>
%   s = gbd.ui.prose(text, 'plain')   every such symbol in the plain form of ISO 6336
%                                     (gbd.ui.sym: zs, SH,min, C0,req), the file
%                                     citations and the rest as written
%
%   text is a text of the app in either language whose symbols are in their source form
%   (a message of a run, a reason, a note, a summary, a warning). The sources keep that
%   form; every place that shows such a text converts it with prose, in the form of its
%   medium, so no reader sees an underscore of a symbol. A symbol of a trace guide alone
%   is typeset by gbd.ui.typesetHtml, a symbol alone by gbd.ui.sym.
%   Error gbd:ui:sym for a mode other than 'html' or 'plain'.

if ~any(strcmp(mode, {'html', 'plain'}))
    error('gbd:ui:sym', 'The mode of a text must be ''html'' or ''plain''.');
end
text = char(text);
html = strcmp(mode, 'html');
[cites, at, to] = regexp(text, gbd.ui.citationPattern(), 'match', 'start', 'end');
parts = cell(1, 2 * numel(cites) + 1);
from = 1;
for k = 1:numel(cites)
    parts{2 * k - 1} = symbols(text(from:at(k) - 1), html);
    if html
        parts{2 * k} = ['<code>' gbd.ui.esc(cites{k}) '</code>'];
    else
        parts{2 * k} = cites{k};
    end
    from = to(k) + 1;
end
parts{end} = symbols(text(from:end), html);
s = [parts{:}];
end

function s = symbols(text, html)
% A part of the text without citations: its TeX symbols with braces by gbd.ui.sym, the
% rest typeset (HTML) or its trace symbols in plain form.
[tex, at, to] = regexp(text, '(?<![\w\\])\\?[A-Za-zα-ωΑ-Ω]{1,3}_\{[^{}]*\}', 'match', 'start', 'end');
parts = cell(1, 2 * numel(tex) + 1);
from = 1;
for k = 1:numel(tex)
    parts{2 * k - 1} = rest(text(from:at(k) - 1), html);
    parts{2 * k} = gbd.ui.sym(tex{k}, ternary(html, 'html', 'plain'));
    from = to(k) + 1;
end
parts{end} = rest(text(from:end), html);
s = [parts{:}];
end

function s = rest(text, html)
% The text between TeX symbols. A word with an underscore that is no trace symbol of one
% or two letters (axis_ok,M0, n_hunt_1, offset_min; a parameter id, its own symbol) and
% the subscript of a group, ')_j', go through gbd.ui.sym; the rest is typeset (HTML) or
% has each trace symbol with an underscore in its plain form.
L = 'A-Za-zα-ωΑ-Ω';
word = ['(?<![' L '0-9_])[' L '][' L '0-9]*(_[' L '0-9]+(,[' L '0-9]+)*)+(?![' L '0-9_])|(?<=\))_[' L '0-9]+'];
[tok, at, to] = regexp(text, word, 'match', 'start', 'end');
symbol = ['^' gbd.trace.symbolPattern() '$'];
parts = {};
from = 1;
for k = 1:numel(tok)
    if isempty(regexp(tok{k}, symbol, 'once')) || tok{k}(1) == '_'
        parts{end + 1} = [line(text(from:at(k) - 1), html) wordOf(tok{k}, html)]; %#ok<AGROW>
        from = to(k) + 1;
    end
end
parts{end + 1} = line(text(from:end), html);
s = [parts{:}];
end

function s = wordOf(tok, html)
% A word with an underscore by gbd.ui.sym; the subscript of a group alone ('_j') as a
% subscript.
if tok(1) ~= '_'
    s = gbd.ui.sym(tok, ternary(html, 'html', 'plain'));
elseif html
    s = ['<sub>' gbd.ui.esc(tok(2:end)) '</sub>'];
else
    s = tok(2:end);
end
end

function s = line(text, html)
% A part with trace symbols only: typeset (HTML) or each trace symbol with an
% underscore in its plain form.
if html
    s = gbd.ui.typesetHtml(text);
    return
end
[tok, at, to] = regexp(text, gbd.trace.symbolPattern(), 'match', 'start', 'end');
parts = {};
from = 1;
for k = 1:numel(tok)
    if ~contains(tok{k}, '_')
        continue
    end
    parts{end + 1} = [text(from:at(k) - 1) gbd.ui.sym(tok{k}, 'plain')]; %#ok<AGROW>
    from = to(k) + 1;
end
parts{end + 1} = text(from:end);
s = [parts{:}];
end

function v = ternary(c, a, b)
if c
    v = a;
else
    v = b;
end
end

function [html, lines] = conflictHtml(reg, C, lang, P)
%CONFLICTHTML The conflicts of a parameter registry as a list a reader can act on.
%   [html, lines] = gbd.ui.conflictHtml(reg, C, lang) writes the conflicts C (some or
%   all of reg.conflicts() of the gbd.params.Registry reg) in lang ('tr' or 'en') as
%   HTML, one block (div class "w") per conflict:
%     - its input named by gbd.ui.symbolHtml (label and typeset symbol), its value and
%       why it conflicts (the reasons of Registry.explain), each parameter id in them
%       written as its typeset symbol, or its label when it has none, and the value
%       of a choice after "id = " as the name of that choice: a link to that input;
%     - a list of the inputs that can resolve it alone within their own ranges (the
%       fixes of Registry.explain, in their order: the input itself first), each a link
%       with its value and what to do: decrease it to at most a bound, increase it to
%       at least one (rounded inward, so a value entered as shown resolves it), choose
%       one of the choices named, or enter one of the whole numbers named (a value
%       that must be whole: ui_fix_whole); for a row of numbers that must be whole, each
%       element that is not whole with the whole numbers to replace it with
%       (ui_fix_whole_row, its parts ui_fix_replace: "replace 3.5 with 3 or 4; replace
%       4.5 with 4 or 5"); joined with "ya da" / "or". A line says so when no input can
%       alone.
%   A link is <a href="#" data-id="<id>">; the page of the app sends that id to MATLAB
%   when it is clicked. lines holds the text of each line of the list without its markup
%   (the app sizes the list from it). '' and {} without conflicts.
%   [html, lines] = gbd.ui.conflictHtml(reg, C, lang, P) takes the explanations P of C
%   (reg.explain of each, in the order of C) instead of computing them.
%   Texts from data/strings.csv (ui_conflict_lead, ui_fix_*), numbers in the format of
%   lang (gbd.ui.fmt). Error gbd:ui:lang when lang is not 'tr' or 'en'.

lang = checkLang(lang);
T = gbd.ui.str(lang);
defs = gbd.params.definitions();
html = '';
lines = {};
for m = 1:numel(C)
    if nargin > 3
        p = P(m);
    else
        p = reg.explain(C(m).id);
    end
    if isempty(p)
        continue
    end
    d = defs(strcmp({defs.id}, p.id));
    lead = sprintf(gbd.ui.esc(T.ui_conflict_lead), gbd.ui.symbolHtml(p.id, lang), ...
        gbd.ui.esc(valueText(reg, d, lang)), readable(p.(['why_' lang]), lang, defs));
    items = cell(1, numel(p.fixes));
    for j = 1:numel(p.fixes)
        f = p.fixes(j);
        e = defs(strcmp({defs.id}, f.id));
        name = link(f.id, gbd.ui.symbolHtml(f.id, lang), T);
        value = gbd.ui.esc(valueText(reg, e, lang));
        switch f.direction
            case 'choose'
                names = cellfun(@(c) choiceName(f.id, c, lang), f.choices, 'UniformOutput', false);
                items{j} = sprintf(gbd.ui.esc(T.ui_fix_choose), name, value, gbd.ui.esc(strjoin(names, ', ')));
            case 'whole'                        % the whole numbers next to each value
                numbers = @(n) orList(arrayfun(@(m) gbd.ui.fmt(m, lang), n, 'UniformOutput', false), ...
                    T.ui_fix_or);
                if isscalar(reg.value(f.id))
                    items{j} = sprintf(gbd.ui.esc(T.ui_fix_whole), name, value, ...
                        gbd.ui.esc(numbers(f.choices.numbers)));
                else                            % a row: which element to replace, with what
                    parts = arrayfun(@(c) sprintf(T.ui_fix_replace, gbd.ui.fmt(c.value, lang), ...
                        numbers(c.numbers)), f.choices, 'UniformOutput', false);
                    items{j} = sprintf(gbd.ui.esc(T.ui_fix_whole_row), name, value, ...
                        gbd.ui.esc(strjoin(parts, '; ')));
                end
            otherwise                           % 'down' or 'up', the bound rounded inward
                bound = [gbd.ui.fmt(f.bound, lang, 'Round', f.direction) unitText(e.unit)];
                items{j} = sprintf(gbd.ui.esc(T.(['ui_fix_' f.direction])), name, value, gbd.ui.esc(bound));
        end
        if j > 1
            items{j} = [gbd.ui.esc(T.ui_fix_or) ' ' items{j}];
        end
    end
    if isempty(items)
        items = {gbd.ui.esc(T.ui_fix_none)};
    end
    html = [html sprintf('<div class="w">%s<ul>%s</ul></div>\n', link(p.id, lead, T), ...
        sprintf('<li>%s</li>', items{:}))]; %#ok<AGROW>
    lines = [lines, {plain(lead)}, cellfun(@plain, items, 'UniformOutput', false)]; %#ok<AGROW>
end
end

function s = link(id, inner, T)
% A link to input id around the HTML inner.
s = sprintf('<a href="#" data-id="%s" title="%s">%s</a>', id, gbd.ui.esc(T.ui_tip_goto), inner);
end

function s = valueText(reg, d, lang)
% The value of input d with its unit, a choice by its name; '—' when it is not given.
v = reg.value(d.id);
if strcmp(d.type, 'choice')
    s = choiceName(d.id, v, lang);
elseif isempty(v) || all(isnan(v))
    s = '—';
else
    s = [gbd.ui.fmt(v, lang) unitText(d.unit)];
end
end

function s = choiceName(id, c, lang)
% The name of choice c of input id in lang, as the drop-down of the app names it: an
% architecture code with its short name (gbd.arch.genericName), a library engine by its
% name, the others by their dictionary row choice_<id>_<c>.
T = gbd.ui.str(lang);
if strcmp(id, 'architecture') && ~strcmp(c, 'auto')
    s = gbd.arch.genericName(c, lang);
elseif isfield(T, ['choice_' id '_' c])
    s = T.(['choice_' id '_' c]);
else
    E = gbd.lib.engines();
    k = find(E.id == c, 1);
    s = c;
    if strcmp(id, 'engine_id') && ~isempty(k)
        s = char(E.(['name_' lang])(k));
    end
end
end

function html = readable(text, lang, defs)
% A reason of the registry for a reader, escaped: each parameter id as its typeset
% symbol (its label when it has none) and the value after "id = " of a choice as its
% name; another name with an underscore as a trace symbol (M_tip).
[starts, ends] = regexp(text, '[A-Za-z][A-Za-z0-9]*(_[A-Za-z0-9]+)+', 'start', 'end');
parts = {};
pos = 1;
for m = 1:numel(starts)
    if starts(m) < pos                      % part of a choice value already written
        continue
    end
    parts{end + 1} = gbd.ui.esc(text(pos:starts(m) - 1)); %#ok<AGROW>
    name = text(starts(m):ends(m));
    pos = ends(m) + 1;
    k = find(strcmp({defs.id}, name), 1);
    if isempty(k)
        parts{end + 1} = gbd.ui.symbolHtml(name); %#ok<AGROW>
        continue
    end
    d = defs(k);
    s = gbd.ui.symbolHtml(name);
    if isempty(s)
        s = gbd.ui.esc(d.(['label_' lang]));
    end
    parts{end + 1} = s; %#ok<AGROW>
    if strcmp(d.type, 'choice')
        t = regexp(text(pos:end), '^ = (\w+)', 'tokens', 'once');
        if ~isempty(t) && any(strcmp(t{1}, d.choices))
            parts{end + 1} = [' = ' gbd.ui.esc(choiceName(name, t{1}, lang))]; %#ok<AGROW>
            pos = pos + 3 + numel(t{1});
        end
    end
end
parts{end + 1} = gbd.ui.esc(text(pos:end));
html = [parts{:}];
end

function s = orList(c, word)
% 'a', 'a ya da b', 'a, b ya da c' (word 'ya da'; 'or' in English)
if numel(c) < 2
    s = strjoin(c, '');
else
    s = [strjoin(c(1:end - 1), ', ') ' ' word ' ' c{end}];
end
end

function s = plain(html)
% The text of an HTML part without its markup, a character reference as one character.
s = regexprep(regexprep(html, '<[^>]*>', ''), '&[#a-z0-9]+;', '-');
end

function u = unitText(unit)
% ' rpm' after a number; nothing for a pure number ('–') or a choice ('').
if isempty(unit) || strcmp(unit, '–')
    u = '';
else
    u = [' ' unit];
end
end

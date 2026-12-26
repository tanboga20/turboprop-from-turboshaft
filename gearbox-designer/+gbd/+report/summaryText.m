function [txt, rows] = summaryText(res, lang, numbers)
%SUMMARYTEXT Short text summary of a gbd.run result.
%   txt = gbd.report.summaryText(res, lang)            lang is 'tr' or 'en'
%   txt = gbd.report.summaryText(res, lang, numbers)   numbers 'lang' (default) or 'point'
%   [txt, rows] = gbd.report.summaryText(...)
%
%   For a successful run, of whichever architecture it shows (res.arch), the lines of
%   its selected design, in this order: the architecture (the name its description
%   gives and the word of its label, gbd.arch.labelWord), the tooth counts and the
%   modules (its description: the describe of the catalog entry of res.arch in
%   res.catalog, gbd.arch.byCode), for a set without hunting teeth where hunting is only
%   stated (a description with the field hunt, gbd.arch.m0.describe) the line of
%   hunting teeth (the greatest common divisor of the tooth counts and the nearest
%   hunting ratios with the propeller speed each gives), for a selected set whose
%   planetary meshes do not hunt (a description with the field hunt_planet,
%   gbd.arch.m1.describe) the line of the hunting teeth of the planet meshes (the
%   greatest common divisor of z_s and z_p, which is that of z_p and z_r), the axis offset when the
%   architecture has one (not NaN), the mass of the drawn parts and the estimate of the search
%   (gbd.report.shownMass), the lowest
%   gear safety factors S_H and S_F of the design when its trace holds a stage entry
%   (the smallest values of the '>=' checks of the entries stage1 and stage2 whose
%   quantity starts with S_H or S_F, at the rated torque, not the static ones, named
%   ',st' at their end) and the safety of a shaft nearest to its limit when its trace
%   holds the entry layout.shafts (of its checks n_f, n_y and n_u of each shaft against
%   n_f,min and 1, the one with the smallest value/limit: the shaft in words, the
%   safety with three decimals, so that a value just above its limit does not read as
%   the limit, and its limit). Then a heading and, for each group of the
%   result (R.groups, such as the planet counts), the mass of its selected design
%   (R.best_N; that of a design settled later as the search had it, R.found), or why it has none
%   (gbd.report.emptyGroupText: no tooth set, no valid design or none within the limits of the
%   selection). An automatic run adds a heading
%   and a line for each architecture it screened or searched, in catalog order: its rank
%   and mass, or its state and the reason it was screened out or failed
%   (gbd.report.candidateText, which the other views share). When res.ok is
%   false the text is the message of the run in that language, as the run wrote it.
%   Every number carries its unit; masses and the offset have two decimals. The texts of
%   the lines come from the dictionary data/strings (sum_*, arch_label_*,
%   arch_status_*).
%   Numbers are written in the format of lang (gbd.ui.fmt: 78,71 kg in Turkish, 78.71 kg
%   in English), as the interface shows them; with numbers 'point' they have a decimal
%   point and no digit grouping in both languages, as in the HTML report and the MATLAB
%   script (the tooth counts and modules of the description in lang 'en', which holds
%   symbols and numbers only).
%   rows holds the lines as an n x 2 cell of {name, value}: a line of txt is
%   'name: value', or 'name:' when the value is '' (a heading; the lines of the selected
%   design come before the first heading). rows is empty (0 x 2) when res.ok is false.
%   Errors: gbd:report:lang, gbd:report:numbers (numbers not 'lang' or 'point').

T = texts(lang);                             % gbd:report:lang unless 'tr' or 'en'
if nargin < 3
    numbers = 'lang';
end
if ~((ischar(numbers) && isrow(numbers)) || (isstring(numbers) && isscalar(numbers))) ...
        || ~any(strcmp(numbers, {'lang', 'point'}))
    error('gbd:report:numbers', 'numbers must be ''lang'' or ''point''.');
end
lang = char(lang);
rows = cell(0, 2);
if ~res.ok
    if strcmp(lang, 'tr')
        txt = res.message;
    else
        txt = res.message_en;
    end
    return
end
if strcmp(numbers, 'point')
    num = @(x, d) finite(x, lang, @() sprintf('%.*f', d, x));
    short = @(x) finite(x, lang, @() sprintf('%g', x));
    symbols = 'en';                          % the decimal point of the description
else
    num = @(x, d) finite(x, lang, @() gbd.ui.fmt(x, lang, 'Decimals', d));
    short = @(x) finite(x, lang, @() gbd.ui.fmt(x, lang));
    symbols = lang;
end

R = res.R;
a = gbd.arch.byCode(res.catalog, res.arch);
d = a.describe(R.best, lang);
s = a.describe(R.best, symbols);
rows = {
    T.sum_architecture,  [d.name ' · ' gbd.arch.labelWord(res.arch, lang)]
    T.sum_teeth,         s.teeth
    T.sum_modules,       s.modules};
if isfield(d, 'hunt') && ~d.hunt.hunts               % a set without hunting teeth (M0)
    rows(end + 1, :) = {T.sum_hunt, huntText(d.hunt, T, short)};
end
if isfield(d, 'hunt_planet') && ~d.hunt_planet.hunts   % planetary meshes without hunting teeth (M1)
    rows(end + 1, :) = {T.sum_hunt_planet, sprintf(T.sum_hunt_planet_none, sprintf('%d', d.hunt_planet.divisor))};
end
if ~isnan(d.offset)
    rows(end + 1, :) = {T.sum_offset, sprintf('%s mm', num(d.offset, 2))};
end
rows = [rows; gbd.report.shownMass(res, lang, numbers).rows];
[SH, SF] = lowestSafety(res.trace);
if ~isempty(SH) && ~isempty(SF)
    rows(end + 1, :) = {T.sum_safety, sprintf(T.sum_safety_value, num(SH, 2), num(SF, 2))};
end
[SH, SF] = fullTorqueSafety(res.trace);
if ~isempty(SH) && ~isempty(SF)              % the design is rated over a mission
    rows(end + 1, :) = {T.sum_safety_full, sprintf(T.sum_safety_full_value, num(SH, 2), num(SF, 2))};
end
sh = lowestShaft(res.trace);
if ~isempty(sh)
    shaft = sh.shaft;                        % a shaft without a dictionary row by its code
    if isfield(T, ['sum_shaft_' shaft])
        shaft = T.(['sum_shaft_' shaft]);
    end
    rows(end + 1, :) = {T.sum_shaft_safety, sprintf(T.sum_shaft_value, shaft, sh.name, num(sh.value, 3), ...
        short(sh.limit))};
end
per_group = R.best_N;
if isfield(R, 'found')                       % one mass is not put beside others of another kind
    per_group(cellfun(@(L) isequaln(L, R.best), per_group)) = {R.found};
    rows(end + 1, :) = {T.sum_per_group_found, ''};
else
    rows(end + 1, :) = {T.sum_per_group, ''};
end
for j = 1:numel(R.groups)
    L = per_group{j};
    if isempty(L)
        value = gbd.report.emptyGroupText(R, j, lang);
    else
        value = sprintf('%s kg', num(gbd.arch.massOf(L), 2));
    end
    rows(end + 1, :) = {['  ' R.groups(j).label], value}; %#ok<AGROW>
end
if strcmp(res.mode, 'auto')
    rows(end + 1, :) = {T.sum_architectures, ''};
    for c = reshape(res.candidates(~strcmp({res.candidates.status}, 'not_requested')), 1, [])
        rows(end + 1, :) = {['  ' c.code], gbd.report.candidateText(c, lang, numbers)}; %#ok<AGROW>
    end
end
lines = strcat(rows(:, 1), {': '}, rows(:, 2));
heading = cellfun(@isempty, rows(:, 2));
lines(heading) = strcat(rows(heading, 1), ':');
txt = strjoin(lines, newline);
end

function s = huntText(h, T, short)
% The line of a set without hunting teeth: the greatest common divisor of its tooth
% counts and the nearest hunting ratios with the propeller speed each gives, those of
% the side that has one when the search ranges hold none on the other.
s = sprintf(T.sum_hunt_none, sprintf('%d', h.divisor));
k = find(~isnan(h.near));
part = arrayfun(@(j) sprintf(T.sum_hunt_ratio, short(h.near(j)), short(h.speed(j))), k, 'UniformOutput', false);
if numel(part) == 2
    s = [s ' · ' sprintf(T.sum_hunt_near2, part{:})];
elseif isscalar(part)
    s = [s ' · ' sprintf(T.sum_hunt_near1, part{1})];
end
end

function [SH, SF] = lowestSafety(E)
% The lowest S_H and S_F of the stage entries stage1 and stage2 of the trace E, from
% their '>=' checks at the rated torque (the static ones end in ',st'); [] when the
% trace holds no stage entry.
c = struct('quantity', {}, 'value', {}, 'op', {}, 'limit', {}, 'pass', {});
for e = reshape(E(ismember({E.id}, {'stage1', 'stage2'})), 1, [])
    c = [c; e.checks(:)]; %#ok<AGROW>
end
q = {c.quantity};
rated = strcmp({c.op}, '>=') & ~endsWith(q, ',st');
SH = min([c(rated & startsWith(q, 'S_H')).value]);
SF = min([c(rated & startsWith(q, 'S_F')).value]);
end

function [SH, SF] = fullTorqueSafety(E)
% The lowest S_H and S_F the gears of the trace E would have with the design torque for the
% whole life, from the rows S_H,..,full and S_F,..,full of the stages; [] without a mission,
% whose verdict already rests on them.
[SH, SF] = deal([]);
for e = reshape(E(ismember({E.id}, {'stage1', 'stage2'})), 1, [])
    name = e.outputs.name;
    full = endsWith(name, ',full');
    SH = min([SH, e.outputs.value{full & startsWith(name, 'S_H')}]);
    SF = min([SF, e.outputs.value{full & startsWith(name, 'S_F')}]);
end
end

function s = lowestShaft(E)
% The safety of a shaft of the entry layout.shafts of the trace E nearest to its limit:
% of its '>=' checks n_f,<x>, n_y,<x> and n_u,<x> (x the code of the shaft), the one with
% the smallest value/limit, as a struct with name ('n_u'), shaft ('prop'), value and
% limit; [] when the trace holds no such entry.
s = [];
e = E(strcmp({E.id}, 'layout.shafts'));
if isempty(e)
    return
end
c = e(1).checks;
tok = regexp({c.quantity}, '^(n_[fyu]),(\w+)$', 'tokens', 'once');
use = find(~cellfun(@isempty, tok) & strcmp({c.op}, '>=') & isfinite([c.limit]));   % evaluated ones
if isempty(use)
    return
end
[~, k] = min([c(use).value] ./ [c(use).limit]);
k = use(k);
s = struct('name', tok{k}{1}, 'shaft', tok{k}{2}, 'value', c(k).value, 'limit', c(k).limit);
end

function s = finite(x, lang, f)
% A number as f writes it; an infinite one as ∞ with its reason in lang
% (gbd.ui.valueText), never Inf.
if isnumeric(x) && any(isinf(x(:)))
    s = gbd.ui.valueText(double(x), lang);
else
    s = f();
end
end

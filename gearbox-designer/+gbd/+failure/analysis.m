function F = analysis(res, A)
%ANALYSIS How the parts of a design fail, what follows and what the app has calculated against it.
%   F = gbd.failure.analysis(res, A)
%
%   res   a gbd.run result with a design, or the struct of gbd.failure.layout
%   A     the full check of that design (gbd.audit.run), [] where none has run yet
%
%   Nothing is calculated here. The failures come from the tables of gbd.failure.data, and what
%   prevents them is what the full check found for this design. F has the fields
%     layout   gbd.failure.layout
%     tier     'fast' or 'final', the kind of check A is, '' without one
%     modes    a 1xM struct array, the failures the arrangement can have: id, part (its id),
%              part_tr/en, name_tr/en, how_tr/en, then_tr/en, notice_tr/en, prevent_tr/en,
%              also_tr/en, source_tr/en, source_url and
%                usual, worst   the usual and the worst effect: id, name_tr/en, what_tr/en, level,
%                               level_tr/en, rank
%                alone          true where this failure alone can lead to its worst effect
%                critical       true where it can alone lead to a hazardous effect
%                checks         a 1xC struct array: id, name_tr/en, state (that of gbd.audit.row, or
%                               'waiting' without a check), cause, value, limit, unit, sense,
%                               much_tr/en, part_tr/en, reason_tr/en, tool. Conditions that apply to
%                               no part of the design are left out
%     single   a 1xP struct array, a row per part: part, name_tr/en, critical and the four effects
%              'stops', 'overspeed', 'release' and 'debris' (gbd.failure.questions). Each is
%              'alone' (one failure is enough), 'second' (another failure must come with it) or ''
%     effects, levels, critical, cases, rates   the tables of gbd.failure.data as struct arrays;
%              only the cases of a failure the arrangement can have
%     tree     the chain of causes of a loss of power (gbd.failure.tree)
%   Texts are char.

L = res;
if ~isfield(res, 'planets')
    L = gbd.failure.layout(res);
end
if nargin < 2
    A = [];
end
effects = structs('effects');
levels = structs('levels');
parts = structs('parts');
parts = parts(cellfun(@(f) fitsTo(f, L), {parts.fits}));
modes = structs('modes');
modes = modes(cellfun(@(f) fitsTo(f, L), {modes.fits}));

[names, rows] = conditions(A);
all = struct([]);
for m = modes
    p = parts(strcmp({parts.id}, m.part));
    f = rmfield(m, {'fits', 'checks', 'usual', 'worst', 'read_date'});
    [f.part_tr, f.part_en] = deal(p.name_tr, p.name_en);
    f.usual = effectOf(m.usual, effects, levels);
    f.worst = effectOf(m.worst, effects, levels);
    f.alone = isempty(m.also_tr);
    f.critical = f.alone && strcmp(f.worst.level, 'hazardous');
    f.checks = checksOf(m.checks, names, rows);
    all = [all, f]; %#ok<AGROW>
end

cases = structs('cases');
known = cellfun(@(c) any(ismember(strsplit(c, ','), {all.id})), {cases.modes});
tier = '';
if ~isempty(A)
    tier = char(A.tier);
end
F = struct('layout', L, 'tier', tier, 'modes', all, 'single', singleOf(parts, all), 'effects', effects, ...
    'levels', levels, 'critical', structs('critical'), 'cases', cases(known), 'rates', structs('removal_rates'), ...
    'tree', gbd.failure.tree(L, A));
end

function s = structs(name)
% The rows of a table as a 1xN struct array with char texts.
T = gbd.failure.data(name);
s = table2struct(convertvars(T, @isstring, 'cellstr')).';
end

function tf = fitsTo(fits, L)
switch fits
    case 'planetary'
        tf = ~isempty(L.planets);
    case 'roller'
        tf = any(~L.plain);
    case 'plain'
        tf = any(L.plain);
    otherwise
        tf = true;
end
end

function e = effectOf(id, effects, levels)
e = effects(strcmp({effects.id}, id));
v = levels(strcmp({levels.id}, e.level));
e = struct('id', id, 'name_tr', e.name_tr, 'name_en', e.name_en, 'what_tr', e.what_tr, 'what_en', e.what_en, ...
    'level', e.level, 'level_tr', v.name_tr, 'level_en', v.name_en, 'rank', e.rank);
end

function [names, rows] = conditions(A)
% The conditions of the full check and, by the same index, the rows of the check A.
k = gbd.audit.criteria();
names = {k.id};
rows = cell(1, numel(k));
for i = 1:numel(k)
    r = gbd.audit.row(k(i));
    r.state = 'waiting';
    if strcmp(k(i).tier, 'none')
        [r.state, r.cause, r.reason_tr, r.reason_en] = deal('not_evaluated', 'none', k(i).why_tr, k(i).why_en);
    end
    rows{i} = r;
end
if ~isempty(A)
    for r = A.rows
        rows{strcmp(names, r.id)} = r;
    end
end
end

function c = checksOf(ids, names, rows)
keep = {'id', 'name_tr', 'name_en', 'state', 'cause', 'value', 'limit', 'unit', 'sense', 'much_tr', 'much_en', ...
    'part_tr', 'part_en', 'reason_tr', 'reason_en', 'tool'};
c = reshape(cell2struct(cell(numel(keep), 0), keep, 1), 1, 0);
for id = strsplit(ids, ',')
    r = rows(strcmp(names, id{1}));
    if isempty(r) || strcmp(r{1}.cause, 'part')
        continue
    end
    c(end + 1) = cell2struct(cellfun(@(k) r{1}.(k), keep, 'UniformOutput', false), keep, 2); %#ok<AGROW>
end
end

function s = singleOf(parts, modes)
% What one failure of each part can do.
q = gbd.failure.questions();
s = struct([]);
for p = parts
    own = modes(strcmp({modes.part}, p.id));
    r = struct('part', p.id, 'name_tr', p.name_tr, 'name_en', p.name_en, 'critical', any([own.critical]));
    for k = q
        hit = arrayfun(@(m) any(strcmp(m.worst.id, k.effects)), own);
        r.(k.id) = '';
        if any(hit & [own.alone])
            r.(k.id) = 'alone';
        elseif any(hit)
            r.(k.id) = 'second';
        end
    end
    s = [s, r]; %#ok<AGROW>
end
end

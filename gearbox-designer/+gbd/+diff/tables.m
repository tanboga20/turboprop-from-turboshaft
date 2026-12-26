function T = tables(X)
%TABLES Two results side by side, as the tables the page and the report show.
%   T = gbd.diff.tables(X) for a comparison X (gbd.diff.explain) is a 1xN struct array, one
%   table each, with the fields
%     id          'inputs', 'shares', 'loads', 'design', 'masses', 'checks', 'candidates'; one
%                 that would be empty is left out
%     title_tr, title_en, note_tr, note_en   its heading and what a reader has to know of it
%     W           its columns, as gbd.report.doc.table takes them: id, label_tr, label_en, type
%     data        its cells: numbers as {tr, en} texts, so that both languages have them in
%                 their form, and two numbers beside each other never read alike when they are
%                 not
%     bar         1xR, the length of the bar of each row as a share of the longest, with the
%                 sign of the number it shows ([] without bars)
%   The numbers are rounded for reading; gbd.diff.datasets has them whole.

T = reshape(struct('id', {}, 'title_tr', {}, 'title_en', {}, 'note_tr', {}, 'note_en', {}, 'W', {}, 'data', {}, ...
    'bar', {}), 1, 0);
D = X.D;
own = D.inputs(strcmp({D.inputs.kind}, 'input'));
T = [T, inputsTable(own), originsTable(D.origins), sharesTable(X.S), loadsTable(D)];
if all(D.ok)
    T = [T, designTable(D), massTable(D), checksTable(D)];
end
T = [T, candidatesTable(D)];
end

function t = make(id, columns, data, bar)
% The table id with its columns {id, type; ...} and its texts of the dictionary.
t = reshape(struct('id', {}, 'title_tr', {}, 'title_en', {}, 'note_tr', {}, 'note_en', {}, 'W', {}, 'data', {}, ...
    'bar', {}), 1, 0);
if isempty(data)
    return
end
W = struct('id', columns(:, 1)', 'label_tr', '', 'label_en', '', 'type', columns(:, 2)');
for j = 1:numel(W)
    [W(j).label_tr, W(j).label_en] = both(say(['col_' W(j).id]));
end
switch id                                   % long names, and numbers that must not wrap
    case 'inputs'
        [W.width] = deal(38, 24, 24, 14);
    case 'checks'
        [W.width] = deal(55, 19, 13, 13);
end
[title, note] = deal(say(['table_' id]), say(['note_' id]));
t(1) = struct('id', id, 'title_tr', title{1}, 'title_en', title{2}, 'note_tr', note{1}, 'note_en', note{2}, 'W', W, ...
    'data', {data}, 'bar', bar);
end

function [tr, en] = both(t)
[tr, en] = t{:};
end

% ---------------------------------------------------------------- the inputs and their shares

function t = inputsTable(own)
data = cell(numel(own), 4);
for k = 1:numel(own)
    x = own(k);
    change = {'', ''};
    if isfinite(x.change)
        change = signedPercent(x.change);
    end
    data(k, :) = {labelOf(x), given(x, x.a), given(x, x.b), change};
end
t = make('inputs', {'input', 'text'; 'old', 'number'; 'new', 'number'; 'change', 'number'}, data, []);
if ~isempty(own) && ~any(cellfun(@isBlank, [{own.a}, {own.b}]))
    [t.note_tr, t.note_en] = deal('');      % it explains the word for a blank input
end
end

function t = originsTable(O)
% Where a value of the engine came from before and where it comes from now.
data = cell(numel(O), 3);
for k = 1:numel(O)
    x = O(k);
    data(k, :) = {{gbd.ui.upperFirst(x.name_tr, 'tr'), gbd.ui.upperFirst(x.name_en, 'en')}, ...
        {gbd.lib.originName(x.origin_a, 'tr'), gbd.lib.originName(x.origin_a, 'en')}, ...
        {gbd.lib.originName(x.origin_b, 'tr'), gbd.lib.originName(x.origin_b, 'en')}};
end
t = make('origins', {'input', 'text'; 'old', 'text'; 'new', 'text'}, data, []);
end

function t = given(x, v)
if isBlank(v) || isnumeric(v) && all(isnan(v))
    t = say('blank');
else
    t = valueWords(x, v);
end
end

function t = sharesTable(S)
% What each input does alone, once it is known for one at least; then what they do together.
t = make('shares', {}, {}, []);
if ~isstruct(S) || ~S.ok || isempty(S.rows)
    return
end
known = ismember({S.rows.status}, {'ok', 'none'});
if ~any(known) || S.runs == 0 && ~S.complete
    return
end
n = numel(S.rows);
[data, value] = deal(cell(n, 3), nan(1, n));
for k = 1:n
    r = S.rows(k);
    label = {r.label_tr, r.label_en};
    if isscalar(r.ids)
        label = labelOf(struct('id', r.ids{1}, 'label_tr', r.label_tr, 'label_en', r.label_en));
    end
    why = {'', ''};
    if ~isscalar(r.ids)
        why = say('share_members', members(r.ids));
    end
    if ~known(k)
        data(k, :) = {label, {'—', '—'}, joined(why, say(['share_' r.status]))};
        continue
    end
    value(k) = r.mass;
    if strcmp(r.status, 'none')
        why = joined(why, say('share_none'));
    end
    data(k, :) = {label, {}, why};
end
% the largest shares first, the unknown ones last
[~, order] = sortrows([isnan(value(:)), -abs(value(:))]);
[data, value] = deal(data(order, :), value(order));
if S.complete && n > 1
    data(end + 1, :) = {say('share_together'), {}, say('share_together_why')};
    data(end + 1, :) = {say('share_total'), {}, {'', ''}};
    value = [value, S.together.mass, S.total.mass];
end
for k = find(~isnan(value))                 % the same decimals in every row: they add up
    data{k, 2} = withUnit(massChange(value(k), 2 + (max(abs(value)) < 1)));
end
t = make('shares', {'input', 'text'; 'share', 'number'; 'remark', 'text'}, data, barLengths(value));
if S.held
    [t.note_tr, t.note_en] = both(say('note_shares_held'));
end
if n == 1                                   % nothing to add up
    [t.note_tr, t.note_en] = deal('');
    if abs(S.total.mass) >= 5e-4
        [t.note_tr, t.note_en] = both(say('note_shares_one'));
    end
end
end

function t = members(ids)
% The inputs of a group by their labels; the name of the engine among them says nothing.
ids = ids(~strcmp(ids, 'engine_id'));
defs = gbd.params.definitions();
t = cell(1, numel(ids));
for k = 1:numel(ids)
    t{k} = lowerLabel(defs(strcmp({defs.id}, ids{k})));
end
t = {strjoin(cellfun(@(x) x{1}, t, 'UniformOutput', false), ', '), ...
    strjoin(cellfun(@(x) x{2}, t, 'UniformOutput', false), ', ')};
end

function t = joined(a, b)
t = strtrim({[a{1} ' ' b{1}], [a{2} ' ' b{2}]});
end

function b = barLengths(v)
b = v / max([abs(v), realmin]);
b(isnan(b)) = 0;
end

function t = massChange(x, decimals)
% A change of the mass with its sign and so many decimals; 0 for one they do not show.
t = {'0', '0'};
if abs(x) >= 0.5 * 10 ^ -decimals
    s = signed(x);
    t = cellfun(@(q, lang) [q(1), gbd.ui.fmt(abs(x), lang, 'Decimals', decimals)], s, {'tr', 'en'}, 'UniformOutput', false);
end
end

function t = withUnit(t)
t = strcat(t, {' kg'});
end

% ---------------------------------------------------------------- the loads

function t = loadsTable(D)
% What the inputs ask of the gearbox: torque, speeds, ratio, overload.
P = {D.a.params, D.b.params};
data = cell(0, 4);
rows = {'T_design_Nm', @(p) p.T_design_Nm, ' N·m'; 'n_out_rpm', @(p) p.n_out_rpm, ' rpm'; ...
    'n_prop_rpm', @(p) p.n_prop_rpm, ' rpm'; 'ratio', @(p) p.n_out_rpm / p.n_prop_rpm, ''; ...
    'T_prop', @(p) p.T_design_Nm * p.n_out_rpm / p.n_prop_rpm, ' N·m'; 'K_use', @(p) p.K_use, ''};
for r = rows'
    v = nan(1, 2);
    for j = 1:2
        try
            v(j) = r{2}(P{j});
        catch                               % a value that is not given
        end
    end
    if any(~isfinite(v))
        continue
    end
    [x, y] = apart(v(1), v(2), 4);
    data(end + 1, :) = {say(['load_' r{1}]), strcat(x, r(3)), strcat(y, r(3)), changeOf(v)}; %#ok<AGROW>
end
t = make('loads', {'quantity', 'text'; 'old', 'number'; 'new', 'number'; 'change', 'number'}, data, []);
end

function t = changeOf(v)
t = say('same');
if ~near(v(1), v(2)) && v(1) ~= 0
    t = signedPercent((v(2) - v(1)) / v(1));
end
end

% ---------------------------------------------------------------- the design, its masses and its checks

function t = designTable(D)
% Every choice of the design, those of one part together.
data = cell(0, 5);
arch = {archName(D.arch{1}), archName(D.arch{2})};
data(end + 1, :) = {partName('gearbox', 1), say('size_arrangement'), arch{1}, arch{2}, changed(strcmp(D.arch{:}))};
stages = max(numel(D.a.design.stages), numel(D.b.design.stages));
for x = [D.design(cellfun(@(p) strcmp(p, 'gearbox') || startsWith(p, 'stage'), {D.design.part})), shaftRows(D)]
    if any(strcmp(x.field, {'kind', 'd_pin'})) || strcmp(x.field, 'beta') && x.same || blank(x.a) && blank(x.b)
        continue                            % told by the arrangement or the bearing, or by nothing
    end
    [u, v] = deal(sizeText(x.field, x.a), sizeText(x.field, x.b));
    if isnumeric(x.a) && isnumeric(x.b) && isscalar(x.a) && isscalar(x.b) && ~blank(x.a) && ~blank(x.b)
        [p, q] = apart(x.a, x.b, 3 + strcmp(x.field, 'ratio'));     % its tolerance is 0.5 %
        unit = {''};
        if any(strcmp(x.field, {'m', 'b', 'd_o', 'd_i', 'offset'}))
            unit = {' mm'};
        end
        [u, v] = deal(strcat(p, unit), strcat(q, unit));
    end
    data(end + 1, :) = {partName(x.part, stages), say(['size_' x.field]), u, v, changed(x.same)}; %#ok<AGROW>
end
t = make('design', {'part', 'group'; 'size', 'text'; 'old', 'number'; 'new', 'number'; 'changed', 'text'}, data, []);
end

function R = shaftRows(D)
% The diameters of the shafts by what each does ('in', 'mid', 'prop'): two arrangements have
% their input shaft under other keys.
R = D.design([]);
[A, B] = deal(D.a.design.shafts, D.b.design.shafts);
for tag = intersect({'in', 'mid', 'prop'}, [{A.tag}, {B.tag}], 'stable')
    [a, b] = deal(A(strcmp({A.tag}, tag{1})), B(strcmp({B.tag}, tag{1})));
    for f = {'d_o', 'd_i'}
        [u, v] = deal([]);
        if ~isempty(a), u = a(1).(f{1}); end
        if ~isempty(b), v = b(1).(f{1}); end
        R(end + 1) = struct('part', ['shaft_' tag{1}], 'field', f{1}, 'a', u, 'b', v, ...
            'same', isequal(size(u), size(v)) && near(u, v)); %#ok<AGROW>
    end
end
end

function t = changed(same)
t = say('changed');
if same
    t = say('same');
end
end

function tf = blank(v)
tf = isempty(v) || isnumeric(v) && all(isnan(v)) || ischar(v) && isempty(v);
end

function t = sizeText(field, v)
% A size as a reader writes it: tooth counts with strokes, a bearing by its word.
t = {'—', '—'};
if blank(v)
    return
end
if strcmp(field, 'z')
    s = strjoin(arrayfun(@(x) sprintf('%d', x), v, 'UniformOutput', false), '/');
    t = {s, s};
elseif ischar(v)
    t = say(['size_' v]);
else
    t = num(v);
    if any(strcmp(field, {'m', 'b', 'd_o', 'd_i', 'offset'}))
        t = strcat(t, {' mm'});
    end
end
end

function t = partName(key, stages)
% A part of the gearbox: itself, a stage, a shaft.
if strcmp(key, 'gearbox')
    t = say('part_gearbox');
elseif startsWith(key, 'stage')
    t = say('part_stage');
    if stages > 1
        t = {gbd.arch.entries.stageName(key(end), 'tr'), gbd.arch.entries.stageName(key(end), 'en')};
    end
else
    t = say(['part_' key]);
end
t = {gbd.ui.upperFirst(t{1}, 'tr'), gbd.ui.upperFirst(t{2}, 'en')};
end

function t = massTable(D)
M = D.masses(1:end - 1);
[~, order] = sort(abs([M.delta]), 'descend');
M = [M(order), D.masses(end), D.box];               % the accessory gearbox below the total
data = cell(numel(M), 4);
for k = 1:numel(M)
    m = M(k);
    if any(strcmp(m.name, {'box', 'estimate', 'both', 'total'}))
        label = say(['mass_' m.name]);
    else
        label = gbd.calc.shared.say(['diffwords_mass_part_' m.name]);
        label = {gbd.ui.upperFirst(label{1}, 'tr'), gbd.ui.upperFirst(label{2}, 'en')};
    end
    text = @(x) {gbd.ui.fmt(x, 'tr', 'Decimals', 2), gbd.ui.fmt(x, 'en', 'Decimals', 2)};
    delta = strcat({signOf(m.delta)}, text(abs(m.delta)));
    if abs(m.delta) < 5e-3
        delta = {'0', '0'};
    end
    [a, b] = deal(text(m.a), text(m.b));
    if k > numel(D.masses)                  % a result without an accessory gearbox
        if isnan(m.a), a = say('not_calculated'); end
        if isnan(m.b), b = say('not_calculated'); end
        if isnan(m.delta), delta = {'–', '–'}; end
    end
    data(k, :) = {label, a, b, delta};
end
t = make('masses', {'part', 'text'; 'old_kg', 'number'; 'new_kg', 'number'; 'delta_kg', 'number'}, data, barLengths([M.delta]));
end

function t = checksTable(D)
% The checks about the gearbox nearest to their limits in the new result.
CLOSEST = 10;
C = D.checks(strcmp({D.checks.about}, 'design') & isfinite([D.checks.margin_b]));
[~, order] = sort([C.margin_b]);
C = C(order(1:min(CLOSEST, end)));
data = cell(numel(C), 4);
na = numel(D.a.design.stages);
nb = numel(D.b.design.stages);
for k = 1:numel(C)
    c = C(k);
    side = @(x) struct('step', c.step, 'name', c.name, 'value', c.(['value_' x]), 'op', c.op, 'limit', ...
        c.(['limit_' x]), 'unit', c.unit);
    [a, b] = deal(side('a'), side('b'));
    name = checkName(b, max(na, nb));
    limit = limitText(b);
    old = {'—', '—'};
    if isfinite(c.value_a)
        old = valueOf(a);
        if ~near(c.limit_a, c.limit_b)
            limit = say('limit_was', limitText(a), limitText(b));
        end
    end
    data(k, :) = {{gbd.ui.upperFirst(name{1}, 'tr'), gbd.ui.upperFirst(name{2}, 'en')}, limit, old, valueOf(b)};
end
t = make('checks', {'check', 'text'; 'limit', 'number'; 'old', 'number'; 'new', 'number'}, data, []);
end

function t = limitText(c)
% A limit with its side: 'en az 1,2', 'at least 1.2'.
key = 'at_most';
if any(strcmp(c.op, {'>=', '>'}))
    key = 'at_least';
end
t = say(key, limitOf(c));
end

% ---------------------------------------------------------------- the arrangements

function t = candidatesTable(D)
% The arrangements of both results: the mass of each, or why it has none. Left out where
% both calculations were asked for one arrangement alone, and it is the same.
C = D.candidates;
data = cell(0, 4);
asked = @(s) ~any(strcmp(s, {'', 'not_requested'}));
if isempty(C) || nnz(arrayfun(@(c) asked(c.status_a) || asked(c.status_b), C)) < 2
    t = make('candidates', {}, {}, []);
    return
end
for c = C
    why = cellfun(@(lang) reasons(D, c.code, lang), {'tr', 'en'}, 'UniformOutput', false);
    data(end + 1, :) = {archName(c.code), state(c.status_a, c.mass_a, c.rank_a, D.ok(1)), ...
        state(c.status_b, c.mass_b, c.rank_b, D.ok(2)), why}; %#ok<AGROW>
end
t = make('candidates', {'arrangement', 'text'; 'old', 'number'; 'new', 'number'; 'why', 'note'}, data, []);
end

function s = reasons(D, code, lang)
% Why an arrangement has no design in the old and in the new calculation; '' without a reason.
% Where a whole calculation found none, its message already tells why.
r = {'', ''};
G = {D.a, D.b};
for j = 1:2
    x = G{j}.candidates(strcmp({G{j}.candidates.code}, code));
    if ~isempty(x) && (strcmp(x.status, 'screened') || strcmp(x.status, 'failed') && G{j}.ok)
        text = strjoin(strtrim(splitlines(string(gbd.arch.reasonText(x, lang)))), ' ');
        r{j} = regexprep(gbd.ui.prose(char(text), 'plain'), '\.$', '');
    end
end
t = @(key, text) sprintf(gbd.ui.str(['diff_cand_reason' key], lang), text);
if isempty([r{:}])
    s = '';
elseif isempty(r{2}) || strcmp(r{1}, r{2})
    s = t('', r{1});
elseif isempty(r{1})
    s = t('', r{2});
else
    s = [t('_old', r{1}) ' ' t('_new', r{2})];
end
end

function t = state(status, m, rank, ok)
if strcmp(status, 'ranked')
    t = strcat(mass(m), {' kg'});
    if ok && isequal(rank, 1)
        t = say('cand_chosen', t);
    end
elseif isempty(status)
    t = say('cand_not_run');
else
    t = say(['cand_' status]);
end
end

% ---------------------------------------------------------------- the words

function t = say(key, varargin)
t = gbd.calc.shared.say(['diff_' key], varargin{:});
end

function t = archName(code)
t = {gbd.arch.genericName(code, 'tr'), gbd.arch.genericName(code, 'en')};
if strcmp(t{1}, '—')
    t = {code, code};
end
end

function s = signOf(x)
s = '+';
if x < 0
    s = '−';
end
end

function t = signedPercent(x)
t = strcat({signOf(x)}, percent(x));
end

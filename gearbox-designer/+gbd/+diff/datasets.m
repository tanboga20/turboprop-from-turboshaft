function d = datasets(X, names)
%DATASETS The numbers of a comparison as data sets, whole and with their units.
%   d = gbd.diff.datasets(X)
%   d = gbd.diff.datasets(X, names)
%   for a comparison X (gbd.diff.explain); names {a, b}, each a {tr, en}, says which
%   calculation is which, as gbd.diff.document takes it. In this order, a set that would be
%   empty left out (gbd.report.dataset):
%     runs     the two calculations: name, arrangement, mass, efficiency, whether a design was
%              found
%     inputs   every changed input with both values
%     shares   what each input does alone to the mass and the efficiency, where it is known
%     causes   the sentences of the chain in their order, each with its question
%     design   the choices of the design in both
%     masses   the parts of the mass, and the accessory gearbox where one was calculated
%     origins  the engine values that come from another source, with both origins
%     checks   every check of both with its value, limit and margin
%     arrangements   the state and the mass of each arrangement in both
%     steps    every result of the calculation steps of both, side by side
%   gbd.report.writeData writes them to Excel and CSV. A value that is a word or a row of
%   numbers stands in the text columns; one that a calculation does not have is empty.

if nargin < 2
    names = {say('old_run'), say('new_run')};
end
D = X.D;
d = runsSet(D, names);
own = D.inputs(strcmp({D.inputs.kind}, 'input'));
if ~isempty(own)
    [a, ta] = split({own.a}, @(k) valueWords(own(k), own(k).a));
    [b, tb] = split({own.b}, @(k) valueWords(own(k), own(k).b));
    label = arrayfun(@labelOf, own, 'UniformOutput', false).';
    T = table(label, a, b, {own.unit}.', [own.change].' * 100, ta, tb);
    d(end + 1) = make('inputs', T, {'input', 'old', 'new', 'unit', 'change', 'old_word', 'new_word'}, ...
        {'', '', '', '', '%', '', ''}, 'input');
end
if ~isempty(D.origins)
    words = @(name) arrayfun(@(o) {gbd.lib.originName(o.(name), 'tr'), gbd.lib.originName(o.(name), 'en')}, ...
        D.origins, 'UniformOutput', false).';
    T = table(arrayfun(@(o) {o.name_tr, o.name_en}, D.origins, 'UniformOutput', false).', words('origin_a'), ...
        words('origin_b'));
    d(end + 1) = make('origins', T, {'input', 'old_origin', 'new_origin'}, {'', '', ''}, 'input');
end
S = X.S;
if isstruct(S) && S.ok && ~isempty(S.rows) && any(ismember({S.rows.status}, {'ok', 'none'}))
    state = cellfun(@(s) say(['data_share_' s]), {S.rows.status}, 'UniformOutput', false).';
    label = cellfun(@(tr, en) {tr, en}, {S.rows.label_tr}, {S.rows.label_en}, 'UniformOutput', false).';
    [m, e] = deal([S.rows.mass].', [S.rows.eta].' * 100);
    if S.complete && numel(S.rows) > 1
        label = [label; {say('share_together')}; {say('share_total')}];
        state = [state; {say('data_share_ok')}; {say('data_share_ok')}];
        m = [m; S.together.mass; S.total.mass];
        e = [e; 100 * S.together.eta; 100 * S.total.eta];
    end
    d(end + 1) = make('shares', table(label, m, e, state), {'input', 'share', 'share_eta', 'state'}, {'', 'kg', '%', ''});
end
if ~isempty(X.T.steps)
    [title, text] = deal(cell(0, 1));
    for s = X.T.steps
        for k = 1:numel(s.text_tr)
            title{end + 1, 1} = {s.title_tr, s.title_en}; %#ok<AGROW>
            text{end + 1, 1} = {s.text_tr{k}, s.text_en{k}}; %#ok<AGROW>
        end
    end
    d(end + 1) = make('causes', table((1:numel(title)).', title, text), {'order', 'question', 'answer'}, {'', '', ''});
end
if all(D.ok)
    d = [d, designSet(X), massSet(D)];
end
if ~isempty(D.checks)
    d(end + 1) = checksSet(D);
end
if ~isempty(D.candidates)
    C = D.candidates;
    name = cellfun(@(c) {gbd.arch.genericName(c, 'tr'), gbd.arch.genericName(c, 'en')}, {C.code}, 'UniformOutput', false).';
    word = @(s) cellfun(@stateWords, s, 'UniformOutput', false).';
    T = table(name, word({C.status_a}), [C.mass_a].', word({C.status_b}), [C.mass_b].');
    d(end + 1) = make('arrangements', T, {'arrangement', 'old_state', 'old_mass', 'new_state', 'new_mass'}, ...
        {'', '', 'kg', '', 'kg'});
end
if ~isempty(D.rows)
    d(end + 1) = stepsSet(D);
end
end

function d = make(id, T, columns, units, origin)
if nargin < 5
    origin = 'computed';
end
d = gbd.report.dataset(['compare_' id], say(['data_' id]), say(['data_note_' id]), T, 'Labels', ...
    cellfun(@(c) say(['data_col_' c]), columns, 'UniformOutput', false), 'Units', units, 'Origin', origin);
end

function d = runsSet(D, names)
arch = cell(2, 1);
found = cell(2, 1);
for k = 1:2
    arch{k} = {'—', '—'};
    if ~isempty(D.arch{k})
        arch{k} = {gbd.arch.genericName(D.arch{k}, 'tr'), gbd.arch.genericName(D.arch{k}, 'en')};
    end
    words = {'no', 'yes'};
    found{k} = say(['data_' words{1 + D.ok(k)}]);
end
total = D.masses(end);
T = table({say('old_run'); say('new_run')}, reshape(names, 2, 1), found, arch, [total.a; total.b], ...
    100 * [D.eta.a; D.eta.b]);
d = make('runs', T, {'run', 'name', 'found', 'arrangement', 'mass', 'eta'}, {'', '', '', '', 'kg', '%'});
end

function [x, t] = split(values, words)
% The single numbers of a list as a column, NaN for another value, whose words stand in t.
n = numel(values);
[x, t] = deal(nan(n, 1), repmat({{'', ''}}, n, 1));
for k = 1:n
    v = values{k};
    if isnumeric(v) && isscalar(v)
        x(k) = v;
    elseif ~isempty(v)
        t{k} = words(k);
    end
end
end

function d = designSet(X)
t = gbd.diff.tables(X);
t = t(strcmp({t.id}, 'design'));
C = t.data;
d = make('design', table(C(:, 1), C(:, 2), C(:, 3), C(:, 4), C(:, 5)), {'part', 'size', 'old', 'new', 'state'}, ...
    {'', '', '', '', ''});
end

function d = massSet(D)
M = [D.masses, D.box];
label = cell(numel(M), 1);
for k = 1:numel(M)
    if any(strcmp(M(k).name, {'box', 'estimate', 'both', 'total'}))
        label{k} = say(['mass_' M(k).name]);
    else
        label{k} = capital(gbd.calc.shared.say(['diffwords_mass_part_' M(k).name]));
    end
end
d = make('masses', table(label, [M.a].', [M.b].', [M.delta].'), {'part', 'old', 'new', 'delta'}, {'', 'kg', 'kg', 'kg'});
end

function d = checksSet(D)
C = D.checks(~startsWith({D.checks.name}, 'pass,'));     % the screening is the set arrangements
n = max(numel(D.a.design.stages), numel(D.b.design.stages));
name = arrayfun(@(c) capital(checkName(c, n)), C, 'UniformOutput', false).';
step = cellfun(@(id) stepName(D, id), {C.step}, 'UniformOutput', false).';
symbol = cellfun(@(s) gbd.ui.sym(s, 'plain'), {C.name}, 'UniformOutput', false).';
T = table(step, name, symbol, {C.unit}.', {C.op}.', [C.value_a].', [C.limit_a].', [C.margin_a].', [C.value_b].', ...
    [C.limit_b].', [C.margin_b].');
d = make('checks', T, {'step', 'check', 'symbol', 'unit', 'op', 'old', 'old_limit', 'old_margin', 'new', 'new_limit', ...
    'new_margin'}, repmat({''}, 1, 11));
end

function d = stepsSet(D)
R = D.rows;
n = max(numel(D.a.design.stages), numel(D.b.design.stages));
name = cell(numel(R), 1);
for k = 1:numel(R)
    [tr, en] = gbd.diff.quantity(R(k).name, R(k).step, n);
    name{k} = {tr, en};
end
step = cellfun(@(id) stepName(D, id), {R.step}, 'UniformOutput', false).';
symbol = cellfun(@(s) gbd.ui.sym(s, 'plain'), {R.name}, 'UniformOutput', false).';
[a, ta] = split({R.a}, @(k) wordsOf(R(k).a));
[b, tb] = split({R.b}, @(k) wordsOf(R(k).b));
d = make('steps', table(step, symbol, name, {R.unit}.', a, b, 100 * [R.change].', ta, tb), {'step', 'symbol', 'quantity', ...
    'unit', 'old', 'new', 'change', 'old_word', 'new_word'}, {'', '', '', '', '', '', '%', '', ''});
end

function t = capital(t)
t = {gbd.ui.upperFirst(t{1}, 'tr'), gbd.ui.upperFirst(t{2}, 'en')};
end

function t = wordsOf(v)
% A row of numbers or a text of a step.
if isnumeric(v) || islogical(v)
    t = rowText(double(reshape(v, 1, [])));
else
    s = char(strjoin(string(v), ', '));
    t = {gbd.ui.prose(s, 'plain'), gbd.ui.prose(s, 'plain')};
end
end

function t = stepName(D, id)
S = [D.b.steps, D.a.steps];
k = find(strcmp({S.id}, id), 1);
t = {S(k).title_tr, S(k).title_en};
end

function t = stateWords(s)
if isempty(s)
    s = 'not_run';
elseif strcmp(s, 'ranked')
    t = say('data_ranked');
    return
end
t = say(['cand_' s]);
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['diff_' key], varargin{:});
end

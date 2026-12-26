function T = sentences(X)
%SENTENCES The answer of a comparison: one sentence, the way in short, the steps in order.
%   T = gbd.diff.sentences(X) for a comparison X (gbd.diff.explain, its fields D, K, S and
%   full). T has the fields
%     summary_tr, summary_en   the outcome in one sentence: what became of the mass, or that
%                  the result stayed, or that there is no design
%     flow         1xN struct array, the way from the input to the mass in a few words each:
%                  text_tr, text_en, and state: 'input', 'load', 'finding' (the old gearbox
%                  fails), 'pass' (it still does), 'design' or 'result'
%     tiles        1xN struct array, the main numbers side by side: label_tr, label_en, and old,
%                  new and change as {tr, en} texts, change '' for none: the mass, the
%                  efficiency, the torque on the engine shaft and the ratio, as far as the
%                  results have them
%     steps        1xN struct array, the causes (gbd.diff.chain) under the question each
%                  answers: id, title_tr, title_en, text_tr, text_en (cellstr, one per cause)
%                  and proof_tr, proof_en, how the app knows it
%     open_tr, open_en   what this comparison leaves open, a cellstr of sentences; empty when
%                  nothing is
%   Every number is one of the two results, of a trial or of a share. The sentences address
%   nobody, so the page and the report both show them. The texts: data/strings/diff.csv.

D = X.D;
T = struct();
[T.summary_tr, T.summary_en] = both(summaryOf(D));
T.flow = flowOf(D, X.C, X.K);
T.tiles = tilesOf(D);
T.steps = stepsOf(X);
[T.open_tr, T.open_en] = openOf(X);
end

function [tr, en] = both(t)
[tr, en] = t{:};
end

% ---------------------------------------------------------------- the one sentence

function t = summaryOf(D)
total = D.masses(end);
switch D.verdict
    case 'failed'
        if ~any(D.ok)
            t = say('sum_none');
        elseif D.ok(1)
            t = say('sum_lost', mass(total.a));
        else
            t = say('sum_found', mass(total.b));
        end
    case 'identical'
        if isempty(D.inputs)
            t = say('sum_no_input', mass(total.b));
        else
            t = say('sum_same', mass(total.b));
        end
    case 'margins'
        t = say(['sum_margins' whatMoved(D)], mass(total.b));
    case 'architecture'
        [x, y] = apartMass(total.a, total.b);
        t = say('sum_architecture', nameOf(D.arch{1}), nameOf(D.arch{2}), x, y);
    otherwise
        [x, y] = apartMass(total.a, total.b);
        if abs(total.delta) < 0.1           % less than a reader would call a change [kg]
            t = say('sum_near', x, y);
        elseif total.delta > 0
            t = say('sum_up', num(total.delta), percent(total.delta / total.a), x, y);
        else
            t = say('sum_down', num(-total.delta), percent(-total.delta / total.a), x, y);
        end
end
end

function key = whatMoved(D)
% What changed of a gearbox that stayed: its checks against their limits (''), its efficiency
% alone, or neither.
C = D.checks(strcmp({D.checks.about}, 'design'));
key = '';
if all(strcmp({C.state}, 'same'))
    key = '_other';
    if ~sameEta(D)
        key = '_eta';
    end
end
end

% ---------------------------------------------------------------- the way in short

function F = flowOf(D, C, K)
% From the inputs over the load and the old gearbox to the design and its mass. A box stands
% for something that changed, or for the finding that it did not. Inputs that are known to do
% nothing are left out beside others.
F = reshape(struct('text_tr', {}, 'text_en', {}, 'state', {}), 1, 0);
own = D.inputs(strcmp({D.inputs.kind}, 'input'));
idle = K(strcmp({K.kind}, 'idle') & ~strcmp({K.proof}, 'trial'));
idle = strsplit(strjoin({idle.about}, ' '), ' ');
if ~all(ismember({own.id}, idle))
    own = own(~ismember({own.id}, idle));
end
engine = own(strcmp({own.id}, 'engine_id'));
if isempty(own)
    F(end + 1) = box(say('flow_no_input'), 'input');
elseif ~isempty(engine)
    all_ = nnz(strcmp({D.inputs.kind}, 'input'));
    F(end + 1) = box(say('flow_engine', all_ - 1), 'input');
elseif numel(own) > 2
    F(end + 1) = box(say('flow_inputs', numel(own)), 'input');
else
    for x = own
        F(end + 1) = box(inputWords(x), 'input'); %#ok<AGROW>
    end
end
P = {D.a.params, D.b.params};
known = @(id) all(cellfun(@(p) isfield(p, id) && isnumeric(p.(id)) && isscalar(p.(id)) && isfinite(p.(id)), P));
if known('T_design_Nm') && known('n_out_rpm') && known('n_prop_rpm')
    [Ta, Tb] = deal(P{1}.T_design_Nm, P{2}.T_design_Nm);
    [ia, ib] = deal(P{1}.n_out_rpm / P{1}.n_prop_rpm, P{2}.n_out_rpm / P{2}.n_prop_rpm);
    if ~near(Ta, Tb)
        F(end + 1) = box(say('flow_torque', signedPercent((Tb - Ta) / Ta)), 'load');
    end
    if ~near(ia, ib)
        [x, y] = apart(ia, ib);
        F(end + 1) = box(say('flow_ratio', x, y), 'load');
    end
    if near(Ta, Tb) && near(ia, ib) && ~isempty(own)
        F(end + 1) = box(say('flow_load_same'), 'load');
    end
end
t = C.forward;
if t.ok && ~strcmp(D.verdict, 'identical')
    c = D.b.candidates(strcmp({D.b.candidates.code}, D.arch{1}));
    if ~isempty(c) && strcmp(c.status, 'screened')
        F(end + 1) = box(say('flow_arch_out', D.arch{1}), 'finding');
    elseif t.passes && strcmp(D.verdict, 'failed')
        % its strength is not the reason: the step on it says so
    elseif t.passes
        F(end + 1) = box(say('flow_old_passes'), 'pass');
    else
        F(end + 1) = box(say('flow_old_fails'), 'finding');
    end
end
switch D.verdict
    case 'failed'
        if D.ok(2)
            F(end + 1) = box(say('flow_found'), 'design');
        else
            F(end + 1) = box(say('flow_none'), 'finding');
            return
        end
    case {'identical', 'margins'}
        F(end + 1) = box(say('flow_design_same'), 'design');
    case 'architecture'
        F(end + 1) = box(say('flow_architecture', D.arch{1}, D.arch{2}), 'design');
    otherwise
        z = D.design(ismember({D.design.field}, {'z', 'N'}));
        m = D.design(strcmp({D.design.field}, 'm'));
        if ~all([z.same])
            F(end + 1) = box(say('flow_teeth'), 'design');
        elseif ~all([m.same])
            F(end + 1) = box(say('flow_module'), 'design');
        else
            F(end + 1) = box(say('flow_sizes'), 'design');
        end
end
total = D.masses(end);
if ~D.ok(1)
    F(end + 1) = box(say('flow_mass', mass(total.b)), 'result');
elseif near(total.a, total.b)
    F(end + 1) = box(say('flow_mass_same'), 'result');
elseif abs(total.delta) < 0.1               % [kg], as in the sentence above
    F(end + 1) = box(say('flow_mass_near'), 'result');
else
    F(end + 1) = box(say('flow_mass_change', signed(total.delta)), 'result');
end
end

function R = tilesOf(D)
% The mass, the efficiency, the torque and the ratio of both.
R = reshape(struct('label_tr', {}, 'label_en', {}, 'old', {}, 'new', {}, 'change', {}), 1, 0);
P = {D.a.params, D.b.params};
total = D.masses(end);
[x, y] = apartMass(total.a, total.b);
R = tile(R, 'tile_mass', [total.a total.b], x, y, ' kg');
eta = [D.eta.a, D.eta.b];
if sameEta(D)
    eta(1) = eta(2);
end
[x, y] = apart(100 * eta(1), 100 * eta(2));
R = tile(R, 'tile_eta', eta, sign_(x), sign_(y), '');
for r = {@(p) p.T_design_Nm, 'tile_torque', ' N·m'; @(p) p.n_out_rpm / p.n_prop_rpm, 'tile_ratio', ''}'
    try
        v = [r{1}(P{1}), r{1}(P{2})];
    catch                                   % an input that is not given
        continue
    end
    if numel(v) == 2
        [x, y] = apart(v(1), v(2));
        R = tile(R, r{2}, v, x, y, r{3});
    end
end
end

function tf = sameEta(D)
% Less than 0.005 of a per cent is no difference in the efficiency to a reader, as in
% gbd.diff.chain.
tf = abs(D.eta.delta) < 5e-5;
end

function R = tile(R, key, v, x, y, unit)
if ~any(isfinite(v))
    return
end
sides = {strcat(x, {unit}), strcat(y, {unit})};
[sides{~isfinite(v)}] = deal({'—', '—'});
change = {'', ''};
if all(isfinite(v)) && near(v(1), v(2))
    change = say('same');
elseif all(isfinite(v)) && ~strcmp(key, 'tile_eta')     % per cent of per cent would mislead
    change = signedPercent((v(2) - v(1)) / v(1));
end
label = say(key);
R(end + 1) = struct('label_tr', label{1}, 'label_en', label{2}, 'old', {sides{1}}, 'new', {sides{2}}, 'change', {change});
end

function t = inputWords(x)
% A changed input: its name with the change in per cent, or its two values.
label = labelOf(x);
if isfinite(x.change)
    t = say('flow_input', label, signedPercent(x.change));
else
    t = say('flow_input_other', label);
end
end

function b = box(t, state)
b = struct('text_tr', t{1}, 'text_en', t{2}, 'state', state);
end

% ---------------------------------------------------------------- the steps

function S = stepsOf(X)
% The causes under the question each answers, in the order of the chain. The shares of the
% inputs have a table of their own, so their long sentence is left out where they are known.
Q = {
    'inputs',  {'inputs', 'idle'}
    'load',    {'load'}
    'none',    {'none'}
    'arrangement', {'architecture'}
    'old',     {'old'}
    'choice',  {'choice'}
    'sizes',   {'stage', 'shafts'}
    'outcome', {'mass', 'shares', 'efficiency'}
    'limit',   {'limit'}
    };
K = X.K;
shared = strcmp({K.kind}, 'shares') & strcmp({K.proof}, 'runs');
if any(shared)
    [K(shared).text_tr, K(shared).text_en] = both(say('shares_in_table'));
end
S = reshape(struct('id', {}, 'title_tr', {}, 'title_en', {}, 'text_tr', {}, 'text_en', {}, 'proof_tr', {}, ...
    'proof_en', {}), 1, 0);
for q = 1:size(Q, 1)
    k = K(ismember({K.kind}, Q{q, 2}));
    if isempty(k)
        continue
    end
    title = say(['step_' titleKey(Q{q, 1}, X.D)]);
    if strcmp(Q{q, 1}, 'none')
        k = byLine(k);
    end
    proofs = unique({k.proof}, 'stable');
    said = cellfun(@(p) say(['proof_' p]), proofs, 'UniformOutput', false);
    S(end + 1) = struct('id', Q{q, 1}, 'title_tr', title{1}, 'title_en', title{2}, 'text_tr', {{k.text_tr}}, ...
        'text_en', {{k.text_en}}, 'proof_tr', strjoin(cellfun(@(t) t{1}, said, 'UniformOutput', false), ' '), ...
        'proof_en', strjoin(cellfun(@(t) t{2}, said, 'UniformOutput', false), ' ')); %#ok<AGROW>
end
end

function K = byLine(K)
% The message of a run without a design quotes a line per arrangement ('- M1: ...'): each of
% them as an answer of its own, and after them the terms explained at the end of the last.
R = K([]);
for k = K
    tr = regexp(k.text_tr, '\s+- (?=M\d)', 'split');
    en = regexp(k.text_en, '\s+- (?=M\d)', 'split');
    if numel(tr) ~= numel(en)
        [tr, en] = deal({k.text_tr}, {k.text_en});
    elseif numel(tr) > 1
        [tr_end, en_end] = termsApart(tr{end}, en{end});
        [tr, en] = deal([tr(1:end - 1), tr_end], [en(1:end - 1), en_end]);
    end
    for j = 1:numel(tr)
        x = k;
        [x.text_tr, x.text_en] = deal(tr{j}, en{j});
        R(end + 1) = x; %#ok<AGROW>
    end
end
K = R;
end

function [tr, en] = termsApart(tr, en)
% A text and, each on its own, the terms explained at its end (explained of gbd.diff.chain).
words = cellfun(@(t) gbd.calc.shared.say(['diffwords_term_' t]), {'valid', 'short', 'DN', 'critical', 'plain', ...
    'offset', 'hunting', 'flat', 'arrangement'}, 'UniformOutput', false);
[tr, en] = deal({tr}, {en});
found = true;
while found
    k = find(cellfun(@(w) endsWith(tr{1}, w{1}) && endsWith(en{1}, w{2}), words), 1);
    found = ~isempty(k);
    if found
        tr = [{strtrim(tr{1}(1:end - strlength(words{k}{1})))}, words{k}(1), tr(2:end)];
        en = [{strtrim(en{1}(1:end - strlength(words{k}{2})))}, words{k}(2), en(2:end)];
    end
end
end

function key = titleKey(id, D)
key = id;
if strcmp(id, 'none') && D.ok(2)
    key = 'none_before';
end
if strcmp(id, 'choice') && any(strcmp(D.verdict, {'identical', 'margins'}))
    key = 'choice_kept';
elseif strcmp(id, 'choice') && ~D.ok(1)
    key = 'choice_before';
end
end

function [tr, en] = openOf(X)
% What the comparison does not tell.
t = cell(1, 0);
if ~X.full && ~strcmp(X.D.verdict, 'identical')
    t{end + 1} = say('open_digest');
end
out = strcmp({modeOf(X.D.a), modeOf(X.D.b)}, 'left_out');
if any(out)
    keys = {'open_onep_a', 'open_onep_b', 'open_onep_both'};
    t{end + 1} = say(keys{out * [1; 2]});
end
S = X.S;
if isstruct(S) && S.ok && ~S.complete
    t{end + 1} = say('open_shares');
end
tr = cellfun(@(x) x{1}, t, 'UniformOutput', false);
en = cellfun(@(x) x{2}, t, 'UniformOutput', false);
end

function m = modeOf(G)
% How the 1P moment is taken in a run; '' when it does not say.
m = '';
if isfield(G.params, 'onep_mode')
    m = char(G.params.onep_mode);
end
end

% ---------------------------------------------------------------- the words

function t = say(key, varargin)
t = gbd.calc.shared.say(['diff_' key], varargin{:});
end

function t = nameOf(code)
t = {gbd.arch.genericName(code, 'tr'), gbd.arch.genericName(code, 'en')};
if strcmp(t{1}, '—')                        % a code without a name
    t = {code, code};
end
end

function t = signedPercent(x)
t = strcat({signOf(x)}, percent(x));
end

function s = signOf(x)
s = '+';
if x < 0
    s = '−';
end
end

function r = route(part, h, mfg, opts)
%ROUTE The operations that make a part, in their order, each with its reason.
%   r = gbd.prod.route(part, h, mfg)
%   r = gbd.prod.route(part, h, mfg, opts)
%
%   part a gbd.cad.newPart, h its heat treatment (gbd.prod.heat; [] for none), mfg how its
%   blank is made (gbd.prod.facts). opts, every field optional:
%     hob_clear   whether a hob runs out clear of the shoulders beside the teeth (true,
%                 gbd.prod.hobClear); without it the teeth are shaped
%     helix_um    the helix correction of the teeth over the face width [µm], from the
%                 planet carrier tool; it is ground together with the flanks
%     edits       the changes of the user in the order they were made: a table with op,
%                 seq and action ('add' or 'remove') and, where it has the column part, the
%                 rows of this part's id. seq is a number of the route as it stood before
%                 the change, 10, 20, ...: 75 puts an operation between 70 and 80, NaN at
%                 the end. Moving an operation is a remove and an add.
%
%   The route is the rows of data/production/routes.csv whose kind and condition suit the
%   part (gbd.prod.matches), in the order of seq. Fields of r (gbd.prod.shape):
%     ops       the operations: no (10, 20, ...), op, name, machine, why, gate (when it is
%               accepted), spec, ruleId, origin ('kural', or 'kullanıcı' for one the user
%               added or moved) and the source. An operation may come twice
%     skipped   what is left out on purpose or was taken out by the user, with the reason
%     checks    gbd.prod.routeChecks: whether this order can be made. For the planets also
%               helix, not evaluated while the correction of their teeth is not known; and
%               edit_<k> for a change that could not be made
%     version   that of the rule file
%   A gate names the numbers of the heat treatment ({before}, {stock}, {hardness}, {core});
%   a sentence whose number is not known is left out. The last turning of a ring whose teeth are
%   shorter than the full addendum (gbd.calc.planetary.ringTip) names its tip circle.
%   Error gbd:prod:mfg as gbd.prod.facts.

if nargin < 4 || isempty(opts)
    opts = struct();
end
F = gbd.prod.facts(part, h, mfg, opts);
T = gbd.prod.data('routes');
T = T(T.kind == string(part.kind) | T.kind == "any", :);
T = sortrows(T(arrayfun(@(w) gbd.prod.matches(w, F), T.when), :), 'seq');
r = struct('ops', gbd.prod.shape('ops'), 'skipped', gbd.prod.shape('skipped'), 'checks', [], 'version', '');
r.version = char(gbd.prod.data('routes').version(1));
N = numbersOf(h);
for t = table2struct(T).'
    if t.action == "skip"
        r.skipped(end + 1) = struct('op', char(t.op), 'why_tr', char(t.why_tr), 'why_en', char(t.why_en), ...
            'ruleId', char(t.id), 'source_tr', char(t.source_tr), 'source_en', char(t.source_en));
    else
        r.ops(end + 1) = operation(t.op, 'why_tr', t.why_tr, 'why_en', t.why_en, ...
            'gate_tr', filled(t.gate_tr, N, 'tr'), 'gate_en', filled(t.gate_en, N, 'en'), 'spec', t.spec, ...
            'ruleId', t.id, 'source_tr', t.source_tr, 'source_en', t.source_en);
    end
end
r.ops = numbered(reshape(r.ops, 1, []));
r.skipped = reshape(r.skipped, 1, []);

% the correction of the teeth belongs to the step that grinds them
helix = NaN;
if isfield(opts, 'helix_um') && ~isempty(opts.helix_um)
    helix = opts.helix_um;
end
planet = any(strcmp(F.surfaces, 'raceway'));
for k = find(strcmp({r.ops.op}, 'gear_grind'))
    if ~isnan(helix)
        note = gbd.calc.shared.say('route_helix_known', helix);
    elseif isfield(part.gear, 'helix') && ~isempty(part.gear.helix) && part.gear.helix ~= 0
        ends = {'engine', 'propeller'};
        note = gbd.calc.shared.say(['route_helix_' ends{1 + (part.gear.helix < 0)}], abs(1000 * part.gear.helix));
        if planet
            note = strcat(note, {' '}, gbd.calc.shared.say('route_helix_both'));
        end
    elseif planet
        note = gbd.calc.shared.say('route_helix_planet');
    else
        note = gbd.calc.shared.say('route_helix_other');
    end
    r.ops(k).gate_tr = strtrim([r.ops(k).gate_tr ' ' note{1}]);
    r.ops(k).gate_en = strtrim([r.ops(k).gate_en ' ' note{2}]);
end

% a ring whose teeth are shorter than usual gets its tip circle on the lathe
if strcmp(F.teeth, 'internal')
    q = part.gear;
    full = 2 * gbd.cad.gearData(q.z, q.mn, q.beta, q.alpha_n, q.x, true).ra;
    k = find(ismember({r.ops.op}, {'rough_turn', 'finish_turn'}), 1, 'last');
    if q.da - full > 1e-6 && ~isempty(k)
        note = gbd.calc.shared.say('route_short_teeth', round(q.da, 2), round((q.da - full) / 2, 2));
        r.ops(k).gate_tr = strtrim([r.ops(k).gate_tr ' ' note{1}]);
        r.ops(k).gate_en = strtrim([r.ops(k).gate_en ' ' note{2}]);
    end
end

lost = gbd.calc.check();
if isfield(opts, 'edits') && ~isempty(opts.edits)
    [r, lost] = edited(r, opts.edits, part.id);
end
r.checks = [gbd.prod.routeChecks(r.ops, F), lost];
if planet && any(strcmp({r.ops.op}, 'gear_grind'))
    state = 'pass';
    why = {'', ''};
    if isnan(helix)
        state = 'not_evaluated';
        why = gbd.calc.shared.say('route_helix_why');
    end
    r.checks(end + 1) = gbd.calc.check('helix', gbd.calc.shared.say('route_helix'), state, helix, NaN, 'µm', why);
end
end

function o = operation(op, varargin)
% An operation with its name and machine; its other texts as name-value pairs, '' without.
T = gbd.prod.data('operations');
t = T(T.op == string(op), :);
o = cell2struct(repmat({''}, numel(fieldnames(gbd.prod.shape('ops'))), 1), fieldnames(gbd.prod.shape('ops')), 1);
o.no = NaN;
o.op = char(op);
o.name_tr = char(t.name_tr);
o.name_en = char(t.name_en);
o.machine = char(t.machine);
o.origin = 'kural';
for k = 1:2:numel(varargin)
    o.(varargin{k}) = char(varargin{k + 1});
end
end

function ops = numbered(ops)
for k = 1:numel(ops)
    ops(k).no = 10 * k;
end
end

function [r, lost] = edited(r, E, id)
% The route after the changes of the user, one after the other.
lost = gbd.calc.check();
if ismember('part', E.Properties.VariableNames)
    E = E(string(E.part) == id, :);
end
all_ops = gbd.prod.data('operations').op;
known = r.ops;                             % reasons an operation keeps when it is moved
say = @gbd.calc.shared.say;
for k = 1:height(E)
    [op, at] = deal(char(string(E.op(k))), E.seq(k));
    if isnan(at)
        at = Inf;
    end
    if ~ismember(op, all_ops)
        lost(end + 1) = gbd.calc.check(sprintf('edit_%d', k), say('route_edit'), 'finding', NaN, NaN, '–', ...
            say('route_edit_unknown', op)); %#ok<AGROW>
    elseif string(E.action(k)) == "remove"
        here = find(strcmp({r.ops.op}, op));
        if isempty(here)
            o = operation(op);
            lost(end + 1) = gbd.calc.check(sprintf('edit_%d', k), say('route_edit'), 'finding', NaN, NaN, '–', ...
                say('route_edit_lost', {o.name_tr, o.name_en})); %#ok<AGROW>
            continue
        end
        [~, j] = min(abs([r.ops(here).no] - min(at, 1e9)));
        why = say('route_removed');
        r.skipped(end + 1) = struct('op', op, 'why_tr', why{1}, 'why_en', why{2}, ...
            'ruleId', r.ops(here(j)).ruleId, 'source_tr', '', 'source_en', '');
        r.ops(here(j)) = [];
        r.ops = numbered(r.ops);
    else
        o = known(find(strcmp({known.op}, op), 1));
        if isempty(o)
            why = say('route_added');
            o = operation(op, 'why_tr', why{1}, 'why_en', why{2});
        end
        o.origin = 'kullanıcı';
        n = nnz([r.ops.no] <= at);
        r.ops = numbered([r.ops(1:n), o, r.ops(n + 1:end)]);
        r.skipped = r.skipped(~strcmp({r.skipped.op}, op));
    end
end
end

function N = numbersOf(h)
% The numbers of a heat treatment a gate may name, {tr, en}, {} where they are not known.
N = struct('before', {{}}, 'stock', {{}}, 'hardness', {{}}, 'core', {{}});
if isempty(h)
    return
end
N.before = range([h.before_lo, h.before_hi]);
N.stock = range(h.stock);
for f = {'hardness', 'case_HRC'; 'core', 'core_HRC'}.'
    L = gbd.prod.hardnessLimits(h, f{2});  % the limits of the inspection plan, with their unit
    t = range([L.lo, L.hi]);
    if ~isempty(t)
        N.(f{1}) = strcat(t, {' '}, L.unit);
    end
end
end

function t = range(x)
% A number or a range as text in both languages: 0,65–0,85, en az 30.
t = {};
x = x(:).';
num = @(v) {gbd.ui.fmt(v, 'tr', 'Significant', 3), gbd.ui.fmt(v, 'en', 'Significant', 3)};
if all(isnan(x))
    return
elseif isscalar(x) || x(1) == x(end)
    t = num(x(1));
elseif isnan(x(end))
    t = gbd.calc.shared.say('route_at_least', num(x(1)));
elseif isnan(x(1))
    t = gbd.calc.shared.say('route_at_most', num(x(end)));
else
    t = strcat(num(x(1)), '–', num(x(end)));
end
end

function s = filled(text, N, lang)
% The sentences of a gate with their numbers, without those that miss one.
parts = regexp(char(text), '(?<=\.)\s+', 'split');
keep = true(size(parts));
for k = 1:numel(parts)
    for t = regexp(parts{k}, '\{(\w+)\}', 'tokens')
        x = N.(t{1}{1});
        if isempty(x)
            keep(k) = false;
        else
            parts{k} = strrep(parts{k}, ['{' t{1}{1} '}'], x{1 + strcmp(lang, 'en')});
        end
    end
end
s = strjoin(parts(keep), ' ');
end

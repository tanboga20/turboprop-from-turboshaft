function M = plan(res, P, Y, ctx)
%PLAN The maintenance of a design in one structure: what is done, when, with what and why.
%   M = gbd.maint.plan(res)
%   M = gbd.maint.plan(res, P, Y, ctx)
%
%   res   a gbd.run result with a design
%   P     its part plan (gbd.cad.partPlan); [] makes it with the bearings of ctx.brg
%   Y     its oil system (gbd.cad.oil.system); [] lays it out
%   ctx   a struct, each field optional:
%     brg              the bearings the user chose (gbd.cad.bearingSelections)
%     reliability_pct  the percentage the overhaul period is for [%] (gbd.maint.reliability)
%     own              the user's own intervals [h] by the id of the job (gbd.maint.interval)
%     limits           the user's own limits by the id of the row (gbd.maint.wear)
%     lube             the inputs of the lubrication calculator, [] for its defaults
%     bolt             the bolted joint calculation, struct with in and out (gbd.maint.torques)
%     torsion          the result of the torsional dynamics (gbd.maint.events)
%     temps            the temperatures (gbd.therm.states); calculated without it
%     before           an earlier plan of this design with the same bearings, lube, bolt,
%                      torsion and P: what does not depend on the percentage and the user's own
%                      values is taken from it, which saves nearly all the time
%   Fields of M:
%     ok               false without a design; the lists are then empty
%     arch, line_tr, line_en      the arrangement and its tooth counts and modules
%     facts            what the gearbox is: label, value (number or {tr, en}), unit
%     pct, period      the percentage used and the overhaul (gbd.maint.interval)
%     brg, life, rel, why, duty   gbd.maint.bearings, life, reliability, explain, mission
%     jobs             gbd.maint.tasks with their number no in the document
%     events, wear, torques, monitoring, tools, order   the functions of these names
%     symptoms, storage   the tables of data/maintenance as struct arrays
%     oil              the oil and what the gauges show: label, value, unit, note
%     points           the parts of the oil system a mechanic serves: id, label, where_tr,
%                      where_en, count, and jobs, the ids of the jobs done on them
%     unknowns         what this plan does not know: id, text, where to get it
%     P                the part plan used
%     assumed          the oil is that of the calculator's defaults
%     failure          the identifier of the error of the temperatures, '' for none
%   The user's percentage outside the range leaves the period without a value; the reason
%   says so. An error while the temperatures are calculated is not raised: the limits that
%   need them are then those of the new part, and unknowns names it.

M = struct('ok', false, 'arch', '', 'line_tr', '', 'line_en', '', 'facts', rowsOf(), 'pct', NaN, 'period', [], ...
    'brg', [], 'life', [], 'rel', [], 'why', [], 'duty', [], 'jobs', [], 'events', [], 'wear', [], ...
    'torques', [], 'monitoring', [], 'tools', [], 'order', [], 'symptoms', [], 'storage', [], ...
    'oil', rowsOf(), 'points', [], 'unknowns', [], 'P', [], 'assumed', false, 'failure', '');
A = gbd.arch.parts(res);
if isempty(A.arch)
    return
end
if nargin < 2
    P = [];
end
if nargin < 3
    Y = [];
end
full = struct('brg', [], 'reliability_pct', [], 'own', struct(), 'limits', struct(), 'lube', [], 'bolt', [], ...
    'torsion', [], 'temps', [], 'before', []);
if nargin > 3 && ~isempty(ctx)
    for f = reshape(fieldnames(ctx), 1, [])
        full.(f{1}) = ctx.(f{1});
    end
end
ctx = full;
again = ~isempty(ctx.before);
if again
    M = ctx.before;
    P = M.P;
end
M.ok = true;
M.arch = A.arch;
if ~again
    M.brg = gbd.maint.bearings(res, ctx.brg);
end
if isempty(P)
    P = gbd.cad.partPlan(res, struct('bearings', rmfield(M.brg, 'own')));
end
M.P = P;

% ---- when
M.life = gbd.maint.life(res, M.brg);
M.rel = gbd.maint.reliability(M.life);
M.pct = ctx.reliability_pct;
if isempty(M.pct)
    M.pct = M.rel.proposed;
end
use = struct('brg', M.brg, 'life', M.life, 'reliability_pct', M.pct, 'own', ctx.own);
M.period = gbd.maint.interval('overhaul', use);
M.duty = gbd.maint.mission(res);
M.why = gbd.maint.explain(M.life, min(max(M.pct, M.rel.lo), M.rel.hi));

% ---- what
M.jobs = gbd.maint.tasks(res, use);
if again
    M.jobs = numbered(M.jobs, P, M.torques);
    for k = 1:numel(M.wear)
        M.wear(k) = gbd.maint.wear('own', M.wear(k), ctx.limits);
    end
    M.unknowns = unknownsOf(M);
    return
end
lube = gbd.cad.oil.supply(res, ctx.lube);
if isempty(Y)
    Y = gbd.cad.oil.system(P, lube);
end
failure = '';
if isempty(ctx.temps)
    try
        ctx.temps = gbd.therm.states(res, struct('plan', P, 'lube', ctx.lube, 'range', false, 'only', ...
            {{'takeoff', 'continuous', 'idle', 'soak'}}));
    catch err
        failure = err.identifier;
        if isempty(failure)
            failure = 'gbd:maint:temps';
        end
    end
end
M.wear = gbd.maint.wear(res, struct('plan', P, 'temps', ctx.temps, 'lube', lube, 'limits', ctx.limits));
M.torques = gbd.maint.torques(P, ctx.bolt);
M.monitoring = gbd.maint.monitoring(res, M.brg);
M.events = gbd.maint.events(res, ctx.torsion);
M.jobs = numbered(M.jobs, P, M.torques);
M.tools = gbd.maint.toolsFor(M.jobs, M.wear, M.torques, P);
M.order = gbd.maint.order(P, M.torques);
M.symptoms = rowsIn('symptoms');
M.storage = rowsIn('storage');
[M.oil, M.points] = oilOf(lube, Y);
[M.facts, M.line_tr, M.line_en] = factsOf(res, A, P);
M.assumed = lube.assumed;
M.failure = failure;
M.unknowns = unknownsOf(M);
end

% ---------------------------------------------------------------- the jobs

function J = numbered(J, P, T)
% The jobs with their numbers, and the time the opening and closing of the box takes.
D = gbd.maint.data('times');
one = @(id) D.remove_min(D.id == id) + D.install_min(D.id == id);
housings = nnz(strcmp({P.parts.kind}, 'housing'));
bolts = sum([T(strcmp({T.id}, 'joint_bolt')).count]);
for k = 1:numel(J)
    J(k).no = k;
    if strcmp(J(k).id, 'overhaul')
        J(k).minutes = one("prep") + one("drain") + one("rig") + housings * one("lift") + ...
            bolts * one("fastener") + one("fill") + one("second_look") + one("run");
    end
end
J = orderfields(J, ['no'; setdiff(fieldnames(J), {'no'}, 'stable')]);
end

function S = rowsIn(name)
T = gbd.maint.data(name);
S = reshape(table2struct(convertvars(T, @isstring, 'cellstr')), 1, []);
end

% ---------------------------------------------------------------- the oil

function [R, points] = oilOf(lube, Y)
% The oil and what the gauges show when all is well, and the parts a mechanic serves.
say = @gbd.calc.shared.say;
R = rowsOf();
in = lube.in;
out = @(id) valueIn(lube.out.rows, id);
key = ['choice_lube_oil_' char(in.lube_oil)];
R(end + 1) = rowOf('oil', say('maintdoc_oil_type'), {gbd.ui.str(key, 'tr'), gbd.ui.str(key, 'en')}, '', say('maintdoc_oil_type_note'));
R(end + 1) = rowOf('tank', say('maintdoc_oil_tank'), out('V_tank'), 'L', say('maintdoc_oil_tank_note'));
R(end + 1) = rowOf('flow', say('maintdoc_oil_flow'), out('Q_need'), 'L/min', say('maintdoc_oil_flow_note'));
R(end + 1) = rowOf('jet', say('maintdoc_oil_jet'), in.dpjet_kPa, 'kPa', say('maintdoc_oil_jet_note'));
R(end + 1) = rowOf('pump', say('maintdoc_oil_pump'), out('dp_pump'), 'kPa', say('maintdoc_oil_pump_note'));
R(end + 1) = rowOf('feed', say('maintdoc_oil_feed'), in.Tin_C, '°C', say('maintdoc_oil_feed_note'));
R(end + 1) = rowOf('back', say('maintdoc_oil_back'), out('T_hot'), '°C', say('maintdoc_oil_back_note'));

SERVICE = {'tank', {'oil_level', 'oil_change'}; 'filter', {'filter_inspect', 'filter_replace', 'oil_type_filter'}; ...
    'chip', {'chip_check'}; 'sample', {'oil_sample'}; 'drain', {'oil_change'}; 'breather', {'breather'}; ...
    'regulator', {'oil_valves'}; 'thermostat', {'oil_valves'}; 'pump', {'agb_pump'}; 'jet', {'jets'}};
points = struct('id', {}, 'label_tr', {}, 'label_en', {}, 'where_tr', {}, 'where_en', {}, 'count', {}, 'jobs', {});
E = Y.equipment;
for k = 1:size(SERVICE, 1)
    id = SERVICE{k, 1};
    label = say(['maintdoc_point_' id]);
    if strcmp(id, 'jet')
        n = 0;
        for b = reshape(Y.branches, 1, [])
            n = n + numel(b.jets);
        end
        where = say('maintdoc_where_jet');
    else
        e = E(strcmp({E.kind}, id));
        n = numel(e);
        where = say(['maintdoc_where_' id]);
    end
    if n == 0
        where = say('maintdoc_where_none');
    end
    points(end + 1) = struct('id', id, 'label_tr', label{1}, 'label_en', label{2}, 'where_tr', where{1}, ...
        'where_en', where{2}, 'count', n, 'jobs', {SERVICE{k, 2}}); %#ok<AGROW>
end
end

function x = valueIn(rows, id)
x = NaN;
k = strcmp({rows.id}, id);
if any(k)
    x = rows(k).value;
end
end

% ---------------------------------------------------------------- the gearbox

function [R, tr, en] = factsOf(res, A, P)
% What a mechanic must know of the gearbox before touching it.
say = @gbd.calc.shared.say;
in = res.R.in;
entry = gbd.arch.byCode(res.catalog, res.arch);
d = {entry.describe(res.R.best, 'tr'), entry.describe(res.R.best, 'en')};
[tr, en] = deal(d{1}.line, d{2}.line);
prop = A.shafts(strcmp({A.shafts.key}, 'prop'));
R = rowsOf();
R(end + 1) = rowOf('arrangement', say('maintdoc_fact_arrangement'), {d{1}.name, d{2}.name}, '', {'', ''});
if isfield(in, 'P') && isfinite(in.P)
    R(end + 1) = rowOf('power', say('maintdoc_fact_power'), in.P / 1000, 'kW', {'', ''});
end
R(end + 1) = rowOf('n_in', say('maintdoc_fact_n_in'), in.n_PT, 'rpm', {'', ''});
R(end + 1) = rowOf('n_out', say('maintdoc_fact_n_out'), abs(prop.n), 'rpm', {'', ''});
R(end + 1) = rowOf('ratio', say('maintdoc_fact_ratio'), d{1}.ratio, '', say('maintdoc_fact_ratio_note'));
R(end + 1) = rowOf('T_in', say('maintdoc_fact_T_in'), in.T_PT, 'N·m', {'', ''});
if isfinite(d{1}.offset)                    % coaxial shafts have none
    R(end + 1) = rowOf('offset', say('maintdoc_fact_offset'), d{1}.offset, 'mm', say('maintdoc_fact_offset_note'));
end
z = vertcat(P.layout.walls.z);
R(end + 1) = rowOf('length', say('maintdoc_fact_length'), max(z) - min(z), 'mm', {'', ''});
R(end + 1) = rowOf('mass', say('maintdoc_fact_mass'), P.mass.cad_kg, 'kg', say('maintdoc_fact_mass_note'));
R(end + 1) = rowOf('bearings', say('maintdoc_fact_bearings'), bearingsIn(res), '', {'', ''});
end

function n = bearingsIn(res)
L = gbd.maint.life(res);
n = sum([L.items.count]);
end

% ---------------------------------------------------------------- what is not known

function U = unknownsOf(M)
% Every open point, the gravest first, each with where to get it.
say = @gbd.calc.shared.say;
U = struct('id', {}, 'text_tr', {}, 'text_en', {}, 'where_tr', {}, 'where_en', {});
    function add(id, varargin)
        text = say(['maintdoc_unknown_' id], varargin{:});
        where = say(['maintdoc_unknown_' id '_where']);
        U(end + 1) = struct('id', id, 'text_tr', text{1}, 'text_en', text{2}, 'where_tr', where{1}, ...
            'where_en', where{2});
    end
if strcmp(M.period.basis, 'none')
    add('period', {M.period.reason_tr, M.period.reason_en});
end
open = arrayfun(@(j) strcmp(j.interval.basis, 'none'), M.jobs);
if any(open)
    add('intervals', nnz(open), names(M.jobs(open), 'title'));
end
if M.life.n_required > 0
    b = M.life.items(strcmp({M.life.items.basis}, 'required'));
    add('bearings', M.life.n_required, names(b, 'label'));
end
e = M.events(strcmp({M.events.id}, 'sudden_stop'));
if strcmp(e.state, 'not_evaluated')
    add('stop');
end
add('dry');
t = M.torques(strcmp({M.torques.basis}, 'none'));
add('torques', names(t, 'label'));
w = M.wear(strcmp({M.wear.basis}, 'none'));
if ~isempty(w)
    add('limits', names(w, 'label'));
end
p = M.points([M.points.count] == 0);
if ~isempty(p)
    add('points', names(p, 'label'));
end
if ~isempty(M.failure)
    add('temps');
end
if M.assumed
    add('lube');
end
if strcmp(M.duty.basis, 'continuous')
    add('duty');
end
add('tolerances');
add('gears');
end

function t = names(S, field)
% The texts of a field in a row, in both languages.
t = {strjoin({S.([field '_tr'])}, ', '), strjoin({S.([field '_en'])}, ', ')};
end

% ---------------------------------------------------------------- rows

function r = rowsOf()
r = struct('id', {}, 'label_tr', {}, 'label_en', {}, 'value', {}, 'unit', {}, 'note_tr', {}, 'note_en', {});
end

function r = rowOf(id, label, value, unit, note)
r = struct('id', id, 'label_tr', label{1}, 'label_en', label{2}, 'value', {value}, 'unit', unit, ...
    'note_tr', note{1}, 'note_en', note{2});
end

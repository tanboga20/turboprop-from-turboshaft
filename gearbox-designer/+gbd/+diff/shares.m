function S = shares(srcA, srcB, opt)
%SHARES What each changed input does on its own: the run a again with one input of b at a time.
%   S = gbd.diff.shares(srcA, srcB)
%   S = gbd.diff.shares(srcA, srcB, opt)
%
%   srcA and srcB are gbd.run results, or the inputs of one (a gbd.params.Registry or a
%   struct of values, which is run first). Each input the user changed is entered alone into
%   the inputs of a, as the user would, and the design is searched again. A design of a chosen
%   by hand or for a goal is held instead (gbd.goal.held): its tooth counts, modules and face
%   widths stay, and what choosing another design adds is in together. No search is made
%   where its result is known: an input that leaves every value the sizing reads as it was
%   (gbd.diff.sameSizing) keeps the design of a, and one that alone gives the values of b
%   gives the design of b. The take-off power and the maximum continuous power move together,
%   as two ratings of one engine, and so do inputs that say nothing without each other: the
%   rows of the mission, and the 1P moment with its choice. Where more than twice GROUP_AT
%   inputs changed, or they ask for more than GROUP_AT searches, as another engine does, those of one kind (the power, the speeds and the
%   propeller they suit, ...) are changed together, so that each share comes from inputs that
%   fit each other. opt is a struct with any of the fields
%     MaxRuns   the most searches (default 8). 0 only lists the inputs, with the shares that
%               need none
%     RunFcn    what runs a design, res = f(reg), of a held design res = f(reg, 'Choice', ch):
%               @gbd.size.run by default
%     Progress  stop = f(k, K, row), called before the k-th of K searches; true stops them
%     Stopped   tf = f(), asked after a search: true when it was stopped half way, so its
%               result counts for nothing and no other one is made
%   S has the fields
%     ok, message_tr, message_en   false with the reason when a or b gives no design
%     total       struct with mass [kg] and eta, the change from a to b
%     rows        1xK struct array, one per input: ids (cellstr), label_tr, label_en, mass and
%                 eta, the change that input makes alone (NaN when it is not known), arch, the
%                 architecture it gives, status and reason_tr, reason_en:
%                   'ok'         a design was found
%                   'none'       the sizing reads no other value because of it: no search, and
%                                no share in the mass
%                   'no_design'  the inputs give none; the reason is the message of the run
%                   'conflict'   the value conflicts with an input of a: not run
%                   'left_out'   beyond MaxRuns: not run
%                   'goal'       the goal of the design and its conditions, beside other inputs:
%                                only a whole search could say what they do alone. Not run
%                   'cancelled'  stopped before it, or during its search
%     together    struct with mass and eta: the total less the shares, what the inputs do only
%                 in company; NaN while a share is not known. Shares of a design with stepped
%                 sizes do not add up by themselves, and they are those of a change made to a:
%                 undone from b, the same input can count for another amount
%     complete    every share is known
%     held        the design of a was held in the runs made
%     runs        how many searches were made
%     needed      how many the inputs ask for

GROUP_AT = 6;
o = struct('MaxRuns', 8, 'RunFcn', @gbd.size.run, 'Progress', @(varargin) false, 'Stopped', @() false);
if nargin > 2
    for f = reshape(fieldnames(opt), 1, [])
        o.(f{1}) = opt.(f{1});
    end
end
[a, b] = deal(resultOf(srcA, o), resultOf(srcB, o));
S = struct('ok', false, 'message_tr', '', 'message_en', '', 'total', struct('mass', NaN, 'eta', NaN), 'rows', [], ...
    'together', struct('mass', NaN, 'eta', NaN), 'complete', false, 'held', false, 'cancelled', false, 'runs', 0, ...
    'needed', 0);
for r = {a, b}
    if ~r{1}.ok
        [S.message_tr, S.message_en] = deal(r{1}.message, r{1}.message_en);
        return
    end
end
S.ok = true;
base = measured(a, a.params);
S.total = less(measured(b, b.params), base);
S.rows = changedInputs(a.params, b.params, false);
regs = cell(1, 0);
if numel(S.rows) <= 2 * GROUP_AT
    [S.rows, regs] = known(S.rows, a, b, base);
end
if numel(S.rows) > 2 * GROUP_AT || nnz(~cellfun(@isempty, regs)) > GROUP_AT
    [S.rows, regs] = known(changedInputs(a.params, b.params, true), a, b, base);
end
search = ~cellfun(@isempty, regs);
S.needed = nnz(search);
S.held = S.needed > 0 && ~isempty(gbd.goal.held(a));

% ---- the searches
K = min(S.needed, o.MaxRuns);
n = 0;
for k = find(search)
    r = S.rows(k);
    n = n + 1;
    if n > K
        S.rows(k) = because(r, 'left_out', gbd.ui.str('diffwords_share_left_out', 'tr'), ...
            gbd.ui.str('diffwords_share_left_out', 'en'));
        continue
    end
    S.cancelled = S.cancelled || o.Progress(n, K, r);
    if ~S.cancelled
        if S.held
            res = o.RunFcn(regs{k}, 'Choice', gbd.goal.held(a, regs{k}));
        else
            res = o.RunFcn(regs{k});
        end
        S.runs = S.runs + 1;
        S.cancelled = o.Stopped();
    end
    if S.cancelled
        S.rows(k) = because(r, 'cancelled', gbd.ui.str('diffwords_share_cancelled', 'tr'), ...
            gbd.ui.str('diffwords_share_cancelled', 'en'));
        continue
    end
    if ~res.ok
        S.rows(k) = because(r, 'no_design', res.message, res.message_en);
        continue
    end
    x = less(measured(res, res.params), base);
    [r.mass, r.eta, r.arch, r.status] = deal(x.mass, x.eta, res.arch, 'ok');
    S.rows(k) = r;
end
S.complete = all(ismember({S.rows.status}, {'ok', 'none'}));
if S.complete
    S.together = struct('mass', S.total.mass - sum([S.rows.mass]), ...
        'eta', S.total.eta - sum([S.rows.eta]));
end
end

function [R, regs] = known(R, a, b, base)
% The rows R with the shares that need no search; regs holds the inputs of the others.
regs = cell(1, numel(R));
own = registryOf(a);
for k = 1:numel(R)
    r = R(k);
    reg = copy(own);
    for id = r.ids
        reg.set(id{1}, b.params.(id{1}));
    end
    Q = reg.conflicts();
    P = reg.toStruct();
    if ~isempty(Q)
        r = because(r, 'conflict', conflictText(Q, 'tr'), conflictText(Q, 'en'));
    elseif ~isscalar(R) && any(isGoal(r.ids))
        r = because(r, 'goal', gbd.ui.str('diffwords_share_goal', 'tr'), gbd.ui.str('diffwords_share_goal', 'en'));
    elseif ~any(isGoal(r.ids)) && gbd.diff.sameSizing(P, a.params)
        x = less(measured(a, P), base);
        [r.mass, r.eta, r.arch, r.status] = deal(0, x.eta, a.arch, 'none');
    elseif isscalar(R) || ~any(isGoal([R.ids])) && gbd.diff.sameSizing(P, b.params)
        x = less(measured(b, P), base);
        [r.mass, r.eta, r.arch, r.status] = deal(x.mass, x.eta, b.arch, 'ok');
    else
        regs{k} = reg;
    end
    R(k) = r;
end
end

function tf = isGoal(ids)
% The inputs that say what the design is chosen for.
tf = strcmp(ids, 'objective') | startsWith(ids, 'goal_');
end

function res = resultOf(src, o)
% The result src, or the run of the inputs src.
res = src;
if ~(isstruct(src) && all(isfield(src, {'ok', 'params', 'sources', 'R'})))
    res = o.RunFcn(src);
end
end

function m = measured(res, params)
% The mass and the efficiency of the design of res with the parameter values params: the
% losses are calculated at its maximum continuous power.
res.params = params;
m = struct('mass', gbd.arch.massOf(res.R.best), 'eta', gbd.calc.efficiency.designLosses(res).eta);
end

function d = less(x, y)
d = struct('mass', x.mass - y.mass, 'eta', x.eta - y.eta);
end

function R = changedInputs(p, q, wide)
% One row per changed input; those that move together as one, and with wide every input of
% one kind.
R = reshape(struct('ids', {}, 'label_tr', {}, 'label_en', {}, 'mass', {}, 'eta', {}, 'arch', {}, 'status', {}, ...
    'reason_tr', {}, 'reason_en', {}), 1, 0);
defs = gbd.params.definitions();
defs = defs(~strcmp({defs.kind}, 'derived'));
changed = arrayfun(@(d) ~isequaln(p.(d.id), q.(d.id)), defs);
G = groups(wide);
of = zeros(1, numel(defs));                 % the group of each input, 0 for none
for k = 1:size(G, 1)
    of(ismember({defs.id}, G{k, 2})) = k;
end
for j = find(changed)
    if of(j) == 0
        with = j;
    else
        with = find(changed & of == of(j));
        if with(1) ~= j
            continue                        % came with the first of its group
        end
    end
    [tr, en] = deal(defs(j).label_tr, defs(j).label_en);
    if numel(with) > 1
        [tr, en] = deal(gbd.ui.str(G{of(j), 1}, 'tr'), gbd.ui.str(G{of(j), 1}, 'en'));
    end
    R(end + 1) = struct('ids', {{defs(with).id}}, 'label_tr', tr, 'label_en', en, 'mass', NaN, 'eta', NaN, ...
        'arch', '', 'status', '', 'reason_tr', '', 'reason_en', ''); %#ok<AGROW>
end
end

function G = groups(wide)
% The inputs that are changed together, each group with the dictionary row of its name.
defs = gbd.params.definitions();
G = {
    'sensitivity_var_P_TO_kW', {'P_TO_kW', 'P_MC_kW'}
    'diffwords_group_mission', {'mission_mode', 'mission_t', 'mission_T', 'mission_F_N', 'mission_V_kmh', 'mission_h_m'}
    'diffwords_group_onep',    {'onep_mode', 'M_1P_Nm', 'S_wing_m2', 'b_wing_m', 'V_climb_kmh', 'prop_chord_mm', ...
                                'M_shaft_Nm'}
    'diffwords_group_goal',    {defs(isGoal({defs.id})).id}
    };
if wide
    G = {
        'diffwords_group_power',     {'P_TO_kW', 'P_MC_kW', 'T_lim_Nm', 'flat_pct', 'P_req_kW', 'dT_hot_C', 'h_TO_m', ...
                                      'T_corner_C'}
        'diffwords_group_overload',  {'K_transient', 'T_transient_Nm', 'n_over_pct', 'n_cont_pct'}
        'diffwords_group_speeds',    {'n_out_rpm', 'n_prop_rpm', 'D_prop_m', 'M_tip_max', 'M_tip_static_max', ...
                                      'n_cruise_pct', 'V_cruise_kmh', 'h_cruise_m'}
        'diffwords_group_propeller', {'prop_mass_kg', 'prop_Ip_kgm2', 'prop_blades', 'thrust_N', ...
                                      'aircraft_category', 'gyro_yaw_rads', 'gyro_pitch_rads', 'gyro_nz'}
        'diffwords_group_layout',    {'engine_id', 'prop_cg_mm', 'overhang_mm', 'span_prop_mm', 'span_stage_mm', ...
                                      'planet_rim_m', 'ring_rim_m', 'web_ratio'}
        'diffwords_group_screen',    {'architecture', 'axis_layout', 'prop_rotation', 'offset_min_mm'}
        'diffwords_group_materials', {'mat_gear', 'mat_ring', 'mat_pin', 'mat_shaft', 'mat_carrier', 'mat_housing', ...
                                      'mat_race', 'mat_flown'}
        G{2, 1},                     G{2, 2}
        G{3, 1},                     [G{3, 2}, {'MTOW_kg'}]
        G{4, 1},                     G{4, 2}
        };
end
end

function reg = registryOf(res)
% A new registry with the inputs of the run res.
reg = gbd.params.Registry();
for d = gbd.params.definitions()
    if ~strcmp(d.kind, 'derived')
        reg.set(d.id, res.params.(d.id), res.sources.(d.id));
    end
end
end

function r = because(r, status, tr, en)
line = @(s) char(strjoin(strtrim(splitlines(string(s))), ' '));
[r.status, r.reason_tr, r.reason_en] = deal(status, line(tr), line(en));
end

function s = conflictText(Q, lang)
s = strjoin(arrayfun(@(c) gbd.ui.readableText(c.(['msg_' lang]), lang), Q, 'UniformOutput', false), ' ');
end

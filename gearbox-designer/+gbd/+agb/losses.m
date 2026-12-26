function l = losses(X, t, A, res, op)
%LOSSES The power losses of the accessory gearbox and the power that reaches the propeller.
%   l = gbd.agb.losses(X, t, A, res)
%   l = gbd.agb.losses(X, t, A, res, op) for a train X of gbd.agb.sizeTrain on the take-off t,
%   the accessories A (gbd.agb.duties) and the design res. op may give T_oil [°C], oil, Ra
%   [µm] and XL as gbd.calc.efficiency.designLosses takes them; left out, its own defaults and
%   the mean oil temperature of the reducer (115 °C) are used.
%
%   The relations are those of the reducer: gbd.calc.efficiency.meshLoss, bearingLoss and
%   windageLoss. The factors of deep groove ball bearings by Palmgren are f0 = 1.7, 2 and 2.3
%   and f1 = 0.0007, 0.0009 and 0.0009 (P0/C0)^0.5 for the series 60, 62 and 63, those of the
%   roller bearings NU 2 and NU 3 f0 = 2 and f1 = 0.0003 and 0.00035, all with recirculating
%   oil (Schaeffler medias, Friction and increases in temperature). The starter is at rest.
%
%   l has the fields
%     items     struct array: kind ('mesh', 'bearing', 'windage'), name (the shaft), P [W]
%     P         their sum [W]
%     P_acc     power of the accessories, sum of T omega [W]
%     P_takeoff power taken from the reducer, P_acc + P [W]
%     eta       P_acc/P_takeoff
%     P_engine  the maximum continuous power of the engine, else the design power [W]
%     P_reducer losses of the reducer [W] at that power (gbd.calc.efficiency.designLosses):
%               an upper bound, since the power of the accessories leaves it on the way. NaN
%               when they cannot be evaluated
%     P_prop    P_engine - P_takeoff - P_reducer [W]
%   The seals and the accessories' own losses are not in it.

full = struct('T_oil', 115, 'oil', 'mil23699', 'Ra', 0.3, 'XL', 0.8);
if nargin > 4
    for f = reshape(intersect(fieldnames(op), fieldnames(full)), 1, [])
        full.(f{1}) = op.(f{1});
    end
end
oil = gbd.calc.shared.oil(full.oil, full.T_oil);
W = X.W;
items = struct('kind', {}, 'name', {}, 'P', {});
[running, power] = flows(X, A);
for e = X.meshes
    a = W.shafts(e.shafts(1));
    r = gbd.calc.efficiency.meshLoss(e.s.g, running(e.gear) * e.s.g.d1 / 2000, a.n, oil.eta, full.Ra, full.XL);
    items(end + 1) = struct('kind', 'mesh', 'name', W.shafts(e.shafts(2)).name, 'P', r.P_loss); %#ok<AGROW>
end
for j = find([X.shafts.own])
    P = 0;
    for b = X.shafts(j).b.brg
        [f0, f1] = factors(b);
        r = gbd.calc.efficiency.bearingLoss((b.d + b.D) / 2, W.shafts(j).n, oil.nu, b.P, f0, f1);
        P = P + r.P;
    end
    items(end + 1) = struct('kind', 'bearing', 'name', W.shafts(j).name, 'P', P); %#ok<AGROW>
end
for g = W.gears
    s = W.shafts(g.shaft);
    items(end + 1) = struct('kind', 'windage', 'name', s.name, 'P', ...
        gbd.calc.efficiency.windageLoss(g.z * g.mn, g.b, s.n, oil.eta)); %#ok<AGROW>
end
l = struct('items', items, 'P', sum([items.P]), 'P_acc', power, 'P_takeoff', 0, 'eta', 0, ...
    'P_engine', res.R.in.P, 'P_reducer', NaN, 'P_prop', NaN);
if isfield(res.params, 'P_MC_kW') && isfinite(res.params.P_MC_kW)
    l.P_engine = 1000 * res.params.P_MC_kW;
end
l.P_takeoff = l.P_acc + l.P;
l.eta = l.P_acc / l.P_takeoff;
D = gbd.calc.efficiency.designLosses(res);
if D.complete
    l.P_reducer = D.P_loss;
    l.P_prop = l.P_engine - l.P_takeoff - l.P_reducer;
end
end

function [F, P] = flows(X, A)
% The force of the mesh of each gear while the accessories run [N], and their power [W].
W = X.W;
F = zeros(1, numel(W.gears));
P = 0;
for j = 1:numel(W.shafts)
    s = W.shafts(j);
    if s.acc == 0 || A(s.acc).starter
        continue
    end
    a = A(s.acc);
    p = a.T * s.n * pi / 30;                % the torque it is rated at, at the speed it gets
    if ~isnan(a.P)
        p = a.P;
    end
    P = P + p;
    g = find([W.gears.shaft] == j & [W.gears.parent] > 0, 1);
    while ~isempty(g) && g > 0              % up to the take-off, plane by plane
        e = W.gears(g);
        F(g) = F(g) + p / (pi * e.z * e.mn * W.shafts(e.shaft).n / 60000);
        g = e.parent;
        if W.gears(g).parent == 0
            i = W.gears(g).shaft;           % the drive gear: on with the gear of its host
            g = find([W.gears.shaft] == i & [W.gears.parent] > 0, 1);
        end
    end
end
end

function [f0, f1] = factors(b)
% Palmgren's factors of a catalogue bearing.
if strcmp(b.type, 'cyl_roller')
    f0 = 2;
    f1 = 0.0003 + 0.00005 * contains(b.designation, 'NU 3');
    return
end
switch b.designation(1:2)
    case '60'
        [f0, c] = deal(1.7, 0.0007);
    case '62'
        [f0, c] = deal(2, 0.0009);
    otherwise
        [f0, c] = deal(2.3, 0.0009);
end
f1 = c * sqrt(b.P / b.C0);
end

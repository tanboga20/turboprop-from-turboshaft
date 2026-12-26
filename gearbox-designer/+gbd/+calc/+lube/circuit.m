function S = circuit(B, op)
%CIRCUIT The pressures and flows of the oil circuit of a gearbox at one operating point.
%   S  = gbd.calc.lube.circuit(B, op)
%   op = gbd.calc.lube.circuit()       an operating point with every field at its default
%
%   The pump feeds the filter, the cooler and the manifold. From the manifold a tube leads
%   to each group of jets, a branch. Lengths and bores in mm, flows in L/min, pressures in
%   kPa above the housing, speeds in rpm.
%   B, a struct array of branches (gbd.cad.oil.system gives them for a design):
%     id          its name
%     length_mm, bore_mm, bends   its tube; a bore of 0 is a blocked tube
%     rotating    true for jets on a planet carrier, which turns with rpm at full speed; the
%                 oil enters it at the radius r_feed_mm. Jets beside it that stand still may
%                 share its tube; the losses of the way into the carrier then count for the
%                 whole flow, which is on the safe side
%     jets        struct array: d_mm the bore (0 for a plugged jet), need_Lmin the flow its
%                 heat asks for, nom_Lmin the flow of its strainer's rating (Inf: no
%                 strainer), drill_mm and drill_L_mm the drilling that leads to it, r_mm its
%                 distance from the axis it turns about, 0 for one that stands still
%   op, every field optional; the defaults are typical hardware values
%   of engines of this class, assumptions of the app:
%     share       speed over full speed, of the pump and of the carriers (1)
%     T_C, oil    oil temperature (100) and oil, as gbd.calc.lube.oilAt takes it ('mil23699')
%     Q_pump      flow of the pump at full speed (30)
%     p_set       pressure the regulating valve holds in the manifold (550); it lets the
%                 surplus back to the tank
%     p_relief    pressure at which the relief valve of the pump opens (1100)
%     Cd_inf, l_d discharge coefficient of a jet (0.7), its length over its bore (2)
%     dp_strainer pressure drop of a jet's strainer at nom_Lmin (8)
%     K_bend, K_sleeve   losses of a bend (0.4) and of the oil's way into a carrier (1.5), in
%                 dynamic pressures; that of a bend counts in turbulent flow only
%     rough_mm    roughness of the bores (0)
%     other_mm    bores of the orifices that stand for leaks and users outside ([])
%     filter, cooler   structs dp, Q, nu, bypass: the pressure drop dp at the flow Q and the
%                 viscosity nu [mm²/s], in proportion to both, and the drop at which the
%                 bypass valve opens
%     lines       rows [length bore bends loop] of the lines from pump to manifold; loop 1 for
%                 those of the cooler
%     T_loop      below this temperature a valve leaves out the cooler and its lines (60)
%   S has the fields
%     p_manifold, p_pump   pressure in the manifold and behind the pump
%     Q_pump, Q_net        flow of the pump and flow into the branches
%     Q_return, Q_relief   flow back through the regulating and the relief valve
%     Q_other, Q_branch    flow of other_mm and of each branch
%     bypass, loop         struct filter, cooler: true for an open bypass; true for oil
%                          through the cooler
%     jets                 table: branch, jet, d_mm, need, Q [L/min], p [kPa] ahead of the
%                          jet, v [m/s]
%   Q_pump = Q_net + Q_return + Q_relief, and Q_net is the sum over jets and other_mm.
%
%   Model: one-dimensional, steady, full pipes. Pipes by gbd.calc.lube.pipe, jets by
%   gbd.calc.lube.orifice. A turning jet gains rho w² (r² - r_feed²)/2. While
%   the pump can hold p_set the manifold has it; below that its pressure falls until the
%   branches take what the pump gives. The friction factor of
%   turbulent flow is that of Blasius.
%   Nothing is thrown for a circuit without flow; its flows are 0.

full = defaults();
if nargin == 0
    S = full;
    return
end
for f = reshape(fieldnames(op), 1, [])
    full.(f{1}) = op.(f{1});
end
op = full;
oil = gbd.calc.lube.oilAt(op.oil, op.T_C);
[op.nu, op.rho] = deal(oil.nu, oil.rho);
op.loop = op.T_C >= op.T_loop;
op.swirl = 20 * (1 + 2.25 * op.l_d) * op.nu * 1e-6;      % m²/s, over the bore a speed

Qp = op.Q_pump * op.share;
D_set = demand(op, B, op.p_set);
if D_set <= Qp
    [pm, Qnet] = deal(op.p_set, D_set);
else
    [pm, Qnet] = deal(manifoldAt(op, B, Qp, D_set), Qp);
end
[dp, bypass] = supply(op, Qp);
Qrel = 0;
if pm + dp > op.p_relief && Qp > 0
    % the relief valve takes the rest: the flow at which the pump meets its pressure
    over = @(Q) manifoldAt(op, B, Q, D_set) + supply(op, Q) - op.p_relief;
    Qd = fzero(over, [0, Qp]);
    Qrel = Qp - Qd;
    if Qd <= D_set
        [pm, Qnet] = deal(manifoldAt(op, B, Qd, D_set), Qd);
    end
    [dp, bypass] = supply(op, Qd);
end

S = struct('p_manifold', pm, 'p_pump', pm + dp, 'Q_pump', Qp, 'Q_net', Qnet, ...
    'Q_return', max(0, Qp - Qrel - Qnet), 'Q_relief', Qrel, 'Q_other', sum(others(op, pm)), ...
    'Q_branch', zeros(1, numel(B)), 'bypass', bypass, 'loop', op.loop);
rows = cell(0, 7);
for k = 1:numel(B)
    [S.Q_branch(k), Q, p] = branch(op, pm, B(k));
    for j = 1:numel(Q)
        q = B(k).jets(j);
        v = 0;
        if q.d_mm > 0
            v = Q(j) / 6e4 / (pi / 4 * (q.d_mm * 1e-3)^2);
        end
        rows(end + 1, :) = {string(B(k).id), j, q.d_mm, q.need_Lmin, Q(j), p(j), v}; %#ok<AGROW>
    end
end
S.jets = cell2table(rows, 'VariableNames', {'branch', 'jet', 'd_mm', 'need', 'Q', 'p', 'v'});
end

function [dp, b] = supply(op, Q)
% Pressure lost between pump and manifold, and the bypass valves that are open.
b = struct('filter', false, 'cooler', false);
[dp, b.filter] = element(op, op.filter, Q);
if op.loop
    [d, b.cooler] = element(op, op.cooler, Q);
    dp = dp + d;
end
for r = op.lines.'
    if op.loop || ~r(4)
        dp = dp + tube(op, Q, r(1), r(2), r(3), 0);
    end
end
end

function [dp, open] = element(op, e, Q)
% Pressure drop of the filter or the cooler, held by its bypass valve.
dp = e.dp * Q / e.Q * op.nu / e.nu;
open = dp > e.bypass;
dp = min(dp, e.bypass);
end

function dp = tube(op, Q, L, d, bends, K)
% Pressure lost in a tube with bends and the entry loss K.
if Q <= 0
    dp = 0;
    return
end
P = gbd.calc.lube.pipe(Q, d, L / 1000, op.rough_mm, op.nu, op.rho);
if ~strcmp(P.regime, 'laminar')
    K = K + op.K_bend * bends;
end
dp = P.dp + K * op.rho * P.v^2 / 2000;
end

function Q = jetFlows(op, p, b)
% Flows of the jets of a branch whose tube ends at the pressure p. Strainer and jet give a
% quadratic equation, a drilling with laminar flow adds to its linear term; a turbulent one
% is put there with the resistance at the flow of the last step.
n = numel(b.jets);
Q = zeros(1, n);
if n == 0
    return
end
[nu, rho] = deal(op.nu, op.rho);
d = [b.jets.d_mm];
L = [b.jets.drill_L_mm];
bore = [b.jets.drill_mm];
if b.rotating
    w = 2 * pi / 60 * b.rpm * op.share;
    r = [b.jets.r_mm];
    p = p + rho * w^2 * (r > 0) .* (r.^2 - b.r_feed_mm^2) * 1e-6 / 2000;
end
k = 1 ./ (6e4 * pi / 4 * (d * 1e-3).^2);
c = op.swirl ./ (d * 1e-3);
c0 = rho / 2000 * c.^2 - p;
c1 = rho / 1000 * k .* c / op.Cd_inf;
c2 = rho / 2000 * (k / op.Cd_inf).^2 + op.dp_strainer ./ [b.jets.nom_Lmin].^2;
R = zeros(1, n);
R(L > 0) = 128 * nu * rho * L(L > 0) ./ (pi * bore(L > 0).^4) / 6e4;    % kPa per L/min
on = d > 0 & c0 < 0;
solve = @(R) (-(c1 + R) + sqrt(max(0, (c1 + R).^2 - 4 * c2 .* c0))) ./ (2 * c2);
x = solve(R);
Q(on) = x(on);
turbulent = on & L > 0 & Q / 6e4 * 4 ./ (pi * bore) * 1e3 / (nu * 1e-6) >= 2300;
for i = find(turbulent)
    for step = 1:60
        before = Q(i);
        r = R;
        r(i) = tube(op, before, L(i), bore(i), 1, 0) / before;
        x = solve(r);
        Q(i) = (before + x(i)) / 2;
        if abs(Q(i) - before) < 1e-10 * before
            break
        end
    end
end
end

function [Q, q, p] = branch(op, pm, b)
% Flow of a branch at the manifold pressure pm, of its jets, and the pressure ahead of each.
q = zeros(1, numel(b.jets));
if b.bore_mm > 0 && pm > 0
    loss = @(Q) tube(op, Q, b.length_mm, b.bore_mm, b.bends, op.K_sleeve * b.rotating);
    rest = @(p) pm - loss(sum(jetFlows(op, p, b))) - p;
    if rest(0) > 0
        q = jetFlows(op, fzero(rest, [0, pm]), b);
    else
        % the turning jets draw more than the tube can bring
        q = jetFlows(op, 0, b);
        q = q * fzero(@(s) loss(s * sum(q)) - pm, [0, 1]);
    end
end
Q = sum(q);
p = zeros(size(q));
for i = find(q > 0)
    p(i) = gbd.calc.lube.orifice(q(i), b.jets(i).d_mm, op.nu, op.rho, op.Cd_inf, op.l_d);
end
end

function Q = others(op, pm)
% Flows of the leaks and of the users outside.
Q = zeros(size(op.other_mm));
for i = 1:numel(Q)
    jet = struct('d_mm', op.other_mm(i), 'nom_Lmin', Inf, 'drill_mm', 1, 'drill_L_mm', 0);
    Q(i) = jetFlows(op, pm, struct('jets', jet, 'rotating', false));
end
end

function Q = demand(op, B, pm)
% Flow the manifold passes at the pressure pm.
Q = sum(others(op, pm));
for i = 1:numel(B)
    Q = Q + branch(op, pm, B(i));
end
end

function p = manifoldAt(op, B, Q, D_set)
% Pressure at which the manifold passes the flow Q, p_set where it would take more.
p = op.p_set;
if Q <= 0
    p = 0;
elseif Q < D_set
    p = fzero(@(x) demand(op, B, x) - Q, [0, op.p_set]);
end
end

function op = defaults()
op = struct('share', 1, 'T_C', 100, 'oil', 'mil23699', 'Q_pump', 30, 'p_set', 550, 'p_relief', 1100, ...
    'Cd_inf', 0.7, 'l_d', 2, 'dp_strainer', 8, 'K_bend', 0.4, 'K_sleeve', 1.5, 'rough_mm', 0, ...
    'other_mm', [], 'filter', struct('dp', 35, 'Q', 30, 'nu', 5.1, 'bypass', 170), ...
    'cooler', struct('dp', 8.74, 'Q', 23.5, 'nu', 3.88, 'bypass', 240), ...
    'lines', [250 12 2 0; 1500 16 4 1; 1500 16 4 1], 'T_loop', 60);
end

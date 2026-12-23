function [v, toTorque, scale] = simscapeValues(m, links, run, step)
%SIMSCAPEVALUES The run-time parameters of the Simscape model for one event.
%   [v, toTorque, scale] = simscapeValues(m, links, run, step) gives for the drive train m
%   (gbd.calc.torsion.assemble of links) and the event run (gbd.calc.torsion.simscapeRun)
%   the struct v, a field per parameter of gbd.calc.torsion.simscapeModel, and the factors
%   toTorque that turn the torques of the model into those of assemble. One second of the
%   model is scale seconds of the drive train.
%     time        scale is 1 for a model with a variable step (step 0). A program has the
%                 fixed step [s] it was built with; scale makes that a share 1/FINE of the
%                 shortest period of the event, or a little less, so that the event ends with
%                 a step. Angles, stiffnesses and torques stay, inertias are divided by
%                 scale², dampers by scale
%     teeth       a mesh of stiffness k along the line of action is a torsional spring
%                 k r_b² on the shaft of base radius r_b, a backlash j along that line the
%                 angle j/r_b; at the start it touches where it carries the steady torque,
%                 a mesh without one on its driving flank
%     stop        the speed of the turbine is prescribed: its inertia is HEAVY times that of
%                 the whole train, so that nothing the train does changes it, under the
%                 torque that brings it to rest in t1. The air's torque on the propeller falls
%                 with the square of its speed (assumption of the app), which goes down as the
%                 turbine's does
%     damping     dampers in parallel with the springs, c = τ k, with the τ >= 0 that bring
%                 the modes nearest to the damping ratio zeta: they give the mode i the ratio
%                 ω_i Σ s_iq τ_q/2, s_iq the share of the link q in its strain energy (least
%                 squares on zeta). The lowest mode twists links that the higher ones twist
%                 faster, so it stays below zeta, on the safe side for the torques

HEAVY = 1e6;
FINE = 10;                                  % with 16 no torque of the default page differs by 0.3 %
n = size(m.M, 1);
e = numel(m.k);
rho = m.ratio(:);
turns = simscapeTurns(links, n)';
ring = strcmp(links.kind, 'ring');
shaft = strcmp(links.kind, 'shaft');
lever = links.rb_i_mm(:) / 1000;            % where the spring of a link sits
lever(ring) = links.rb_j_mm(ring) / 1000;
lever(shaft) = 1;
sense = turns(links.i(:));                  % a stretch is positive as rotor i turns
toTorque = sense .* m.arm ./ lever;
k = m.k .* lever.^2;

load = zeros(n, 1);                         % the steady torques on the rotors
load(1) = run.T0;
load(n) = load(n) - run.T0 / rho(n);
force = m.A' \ load;
force(abs(force .* lever) < 1e-9 * max(abs(force .* lever))) = 0;
start = sense .* force .* lever;

J = diag(m.M);
if strcmp(run.event, 'stop')
    J(1) = HEAVY * sum(J .* rho.^2);
end
[Phi, w] = normalModes(diag(J), m.K);
Phi = Phi(:, m.motions + 1:end);
w = w(m.motions + 1:end);
scale = 1;
if step > 0
    scale = 2 * pi / w(end) / FINE / step;
    if run.t1 > 0                           % the event ends with a step
        scale = run.t1 / step / ceil(run.t1 / step / scale);
    end
end
tau = zeros(e, 1);
if run.zeta > 0
    share = (m.k .* (m.A * Phi).^2)' ./ w.^2;
    tau = lsqnonneg(share .* w / (2 * run.zeta), ones(numel(w), 1));
end

% the loads, over the time of the model
J = J / scale^2;
c = tau .* k / scale;
t1 = run.t1 / scale;
[Tc, Ts, Tb, Ta] = deal(0);
if strcmp(run.event, 'stop')
    Tb = -J(1) * run.w0 * scale / t1;
    Ta = 1 / t1;
elseif t1 > 0
    Tc = run.T0;
    Ts = (run.factor - 1) * run.T0 / t1;
else
    Tc = run.factor * run.T0;
end
v = struct('Tc', Tc, 'Ts', Ts, 'Tb', Tb, 'Te', max(t1, 1e-6), 'Tp', turns(n) * load(n), 'Ta', Ta);
for i = 1:n
    v.(sprintf('J%d', i)) = J(i);
end
for q = 1:e
    v.(sprintf('k%d', q)) = k(q);
    v.(sprintf('c%d', q)) = c(q);
    if shaft(q)
        v.(sprintf('p%d', q)) = start(q);
        continue
    end
    v.(sprintf('g%d', q)) = links.rb_j_mm(q) / links.rb_i_mm(q);
    gap = max(run.gap_mm / 1000 / lever(q), 1e-10);     % the block takes no gap of zero
    if start(q) > 0 || (start(q) == 0 && sense(q) > 0)
        v.(sprintf('u%d', q)) = -start(q) / k(q);
        v.(sprintf('v%d', q)) = -start(q) / k(q) - gap;
    else
        v.(sprintf('u%d', q)) = -start(q) / k(q) + gap;
        v.(sprintf('v%d', q)) = -start(q) / k(q);
    end
end
end

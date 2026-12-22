function c = simscapeCompare(m, links, prop, in)
%SIMSCAPECOMPARE The two events of the page in Simscape Driveline beside the page's method.
%   c = simscapeCompare(m, links, prop, in) runs the drive train m (gbd.calc.torsion.assemble
%   of links, prop the link of the propeller) for the inputs in of gbd.calc.torsion.spec six
%   times (gbd.calc.torsion.simscapeRun): each event without damping and without backlash,
%   the same case the page's method is asked here; with the damping ratio zeta; and with
%   the damping and the backlash too. The last two start from the steady torque, in the
%   stop as well, for the backlash opens where the torque reverses. c has the fields
%     ok, reason   as gbd.calc.torsion.simscapeRun
%     stop, step   a struct per event ([] without ok):
%       own, sim     largest torque in the propeller shaft, undamped, by the page's method
%                    and by Simscape [N·m]
%       diff         their difference over own [%]
%       calm, gap    the same with damping and steady torque, without and with backlash
%       link         the mesh whose torque with backlash is the largest over its steady one
%       calmLink, gapLink   that ratio without and with backlash
%       apart        the largest share of the time in which the teeth of a mesh are apart
%       t_end        length of the runs [s]
%       t, T, calmt, calmT   the torque of the propeller shaft with and without backlash,
%                    at 4000 times at most, for a drawing
%   A run lasts AFTER periods of the first mode of the event longer than the event, in which
%   the torque swings back; when that is more than LONG periods it ends there.

AFTER = 2;
LONG = 20;
w0 = in.n1_rpm * pi / 30;
stop = gbd.calc.torsion.stopResponse(m, w0, in.tstop_s, 0);
step = gbd.calc.torsion.stepResponse(m, in.T1_Nm, in.kstep, in.tramp_s, 0);
lowest = [stop.f1, gbd.calc.torsion.modes(m).f(1)];
events = {'stop', 'step'};
t1 = [in.tstop_s, in.tramp_s];
own = {stop, step};
t_end = min(t1 + AFTER ./ lowest, LONG ./ lowest);
runs = struct('event', {}, 'w0', {}, 'T0', {}, 'factor', {}, 't1', {}, 'zeta', {}, 'gap_mm', {}, 't_end', {});
for k = 1:2
    calm = struct('event', events{k}, 'w0', w0, 'T0', in.T1_Nm, 'factor', in.kstep, 't1', t1(k), ...
        'zeta', in.zeta, 'gap_mm', 0, 't_end', t_end(k));
    bare = calm;
    bare.zeta = 0;
    if k == 1
        bare.T0 = 0;                        % the page's stop leaves the steady torque out
    end
    open = calm;
    open.gap_mm = in.backlash_mm;
    runs = [runs, bare, calm, open]; %#ok<AGROW>
end
r = gbd.calc.torsion.simscapeRun(m, links, runs);
c = struct('ok', r.ok, 'reason', {r.reason}, 'stop', [], 'step', []);
if ~r.ok
    return
end
steady = abs(step.start);
mesh = find(~strcmp(links.kind, 'shaft') & steady > 1e-6 * max(steady));
for k = 1:2
    [bare, calm, open] = deal(r.runs(3 * k - 2), r.runs(3 * k - 1), r.runs(3 * k));
    e = struct();
    e.own = max(abs(own{k}.T(prop, own{k}.t <= t_end(k))));
    e.sim = bare.peak(prop);
    e.diff = 100 * abs(e.sim / e.own - 1);
    e.calm = calm.peak(prop);
    e.gap = open.peak(prop);
    e.link = [];
    [e.calmLink, e.gapLink, e.apart] = deal(NaN);
    if ~isempty(mesh)
        [e.gapLink, at] = max(open.peak(mesh) ./ steady(mesh));
        e.link = mesh(at);
        e.calmLink = calm.peak(e.link) / steady(e.link);
        e.apart = max(open.apart(mesh));
    end
    e.t_end = t_end(k);
    at = unique(round(linspace(1, numel(open.t), 4000)));
    [e.t, e.T] = deal(open.t(at), open.T(prop, at));
    at = unique(round(linspace(1, numel(calm.t), 4000)));
    [e.calmt, e.calmT] = deal(calm.t(at), calm.T(prop, at));
    c.(events{k}) = e;
end
end

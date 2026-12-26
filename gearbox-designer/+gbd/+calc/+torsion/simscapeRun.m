function r = simscapeRun(m, links, runs, by, limit)
%SIMSCAPERUN The torques of a drive train in Simscape Driveline, with or without backlash.
%   r = gbd.calc.torsion.simscapeRun(m, links, runs) runs the drive train m
%   (gbd.calc.torsion.assemble of links) in its Simscape model, once for every element of
%   the struct array runs:
%     event    'stop': the turbine comes to rest at a constant rate, its speed prescribed,
%              and the air's torque on the propeller falls with the square of the speed;
%              'step': its torque rises linearly from T0 to factor T0, the air's torque on
%              the propeller stays (with T0 = 0 in the stop: the events of
%              gbd.calc.torsion.stopResponse and stepResponse)
%     w0       speed of the turbine before a stop [rad/s]
%     T0       steady torque of the turbine at the start [N·m]
%     factor   torque of the turbine after a step over T0
%     t1       time of the stop or of the rise [s]
%     zeta     damping ratio the dampers are chosen for (0: none)
%     gap_mm   backlash of every mesh along its line of action [mm] (0: a linear spring)
%     t_end    end of the run [s]
%   In MATLAB the model is one of data/simscape when the drive train has such a form
%   (gbd.calc.torsion.simscapeForms), otherwise it is built for it; Simulink, Simscape and
%   Simscape Driveline are needed. In the compiled app it is the program made from that
%   model (make_simscape_models), and only these forms can run. by, 'model' or 'program',
%   chooses otherwise; [] keeps the choice. A run ends after limit seconds of the clock
%   (default 240), without a result. r has the fields
%     ok       every run gave a result
%     reason   {tr, en}, why not; {} with ok
%     runs     a struct array: t (row, s), T (torque of each link over t in the sense of
%              assemble, N·m), peak (largest |T| of each link), apart (share of the time in
%              which the teeth of a link do not touch)

if nargin < 5
    limit = 240;
end
if nargin < 4 || isempty(by)
    by = 'model';
    if isdeployed
        by = 'program';
    end
end
r = struct('ok', false, 'reason', {{}}, 'runs', struct('t', {}, 'T', {}, 'peak', {}, 'apart', {}));
name = '';
order = 1:height(links);
[form, rows] = gbd.calc.torsion.simscapeForms(links);
if ~isempty(form)                           % the links in the order of its model
    name = form.name;
    order = rows;
    links = links(order, :);
    [m.A, m.k, m.arm] = deal(m.A(order, :), m.k(order), m.arm(order));
end
root = fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), 'data', 'simscape');
if strcmp(by, 'program')
    file = fullfile(root, 'programs', name);
    if isempty(name)
        r.reason = gbd.calc.shared.say('torsion_sim_form');
        return
    elseif ~(isfile([file '.exe']) && isfile([file '.mat']))
        r.reason = gbd.calc.shared.say('torsion_sim_program');
        return
    end
    step = load([file '.mat'], 'step').step;
else
    t = gbd.calc.shared.toolbox('simscape');
    if ~t.ok
        r.reason = {t.reason_tr, t.reason_en};
        return
    end
    step = 0;
    file = fullfile(root, [name '.slx']);
    if isempty(name) || ~isfile(file)
        file = '';
    end
end
values = cell(1, numel(runs));
scale = ones(1, numel(runs));
try
    for k = 1:numel(runs)
        [values{k}, toTorque, scale(k)] = simscapeValues(m, links, runs(k), step);
    end
    values = [values{:}];
    t_end = [runs.t_end] ./ scale;
    if strcmp(by, 'program')
        out = simscapeProgram(file, values, t_end, limit);
    else
        out = simscapeInMatlab(file, links, values, t_end, limit);
    end
catch err
    out = struct('message', err.message);
end
failed = find(~cellfun(@isempty, {out.message}), 1);
if ~isempty(failed)
    r.reason = gbd.calc.shared.say('torsion_sim_failed', limit, out(failed).message);
    return
end
mesh(order, 1) = ~strcmp(links.kind, 'shaft');
for k = 1:numel(runs)
    T(order, :) = toTorque .* out(k).T;
    peak = max(abs(T), [], 2);
    free = abs(T) <= 1e-9 * max(peak);
    step = [diff(out(k).t), 0];
    r.runs(k) = struct('t', scale(k) * out(k).t, 'T', T, 'peak', peak, ...
        'apart', mesh .* (free * step') / out(k).t(end));
    clear T
end
r.ok = true;
end

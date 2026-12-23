function [L, why] = build(in, t, s, ~, made)
%BUILD The design of M2 with the tooth sets and the sized stages given.
%   L = gbd.arch.m2.build(in, t, s)
%   [L, why] = gbd.arch.m2.build(in, t, s, e_min, made)
%
%   The handle build of the architecture (gbd.arch.catalog). in are its legacy-form inputs,
%   t a struct with the tooth sets t1 and t2 of its stages (L.t1, L.t2 of a design) and s
%   the two stages, {s1, s2} (gbd.arch.stage.planetarySize, gbd.arch.stage.variant), the
%   second sized at the largest torque and speed of its pairs (gbd.arch.stage.sizingPoint).
%   e_min, the smallest axis offset, is not read: M2 is coaxial. L is the design as
%   gbd.arch.m2.run keeps it (its header lists the fields); [] when a shaft finds no
%   diameter, a bearing exceeds DN_max, a shaft misses its critical speed margin or a sun
%   does not fit on its shaft. why is then the cause and its reading, {cause, reading}
%   (gbd.arch.layout.shaftFailure), else {}. The pitch line speed limits are not checked
%   here: they stand in the key.
%   made (optional) is a struct with what the caller already has, each field optional:
%     prop    the two outputs of gbd.arch.layout.propShaft(in), the same for every design
%     quill   the two outputs of gbd.arch.layout.quillShaft for the input shaft of t1 and s1
%     parts   the parts of the two stages (stageParts)

if nargin < 5
    made = struct();
end
[t1, t2, s1, s2] = deal(t.t1, t.t2, s{1}, s{2});
if isfield(made, 'parts')
    [p1, p2] = made.parts{:};
else
    [p1, p2] = deal(stageParts(t1, s1, in), stageParts(t2, s2, in));
end
if isfield(made, 'prop')
    [prop, ptop] = made.prop{:};
else
    [prop, ptop] = gbd.arch.layout.propShaft(gbd.arch.layout.forShaft(in, 'prop'));
end
if isfield(made, 'quill')
    [quill, qtop] = made.quill{:};
else
    [quill, qtop] = gbd.arch.layout.quillShaft(in.T_PT, in.n_PT, s1.b + quillExtra(), p1.sun, ...
        gbd.arch.layout.forShaft(in, 'quill'));
end
L = [];
[mid, mtop] = deal([]);
if ~isempty(quill)                          % the input shaft is checked first
    [mid, mtop] = gbd.arch.layout.quillShaft(in.T_PT * t1.i, in.n_PT / t1.i, interLength(s2.b, p2.t_c), p2.sun, ...
        gbd.arch.layout.forShaft(in, 'inter'));
end
why = gbd.arch.layout.shaftFailure(struct('name', {'in', 'mid'}, 'x', {quill, mid}, 'top', {qtop, mtop}), ...
    prop, ptop, in, sunsOf(s1, s2));
if isempty(why)
    L = design(t1, t2, s1, s2, p1, p2, quill, mid, prop, in);
end
end

function L = design(t1, t2, s1, s2, p1, p2, quill, inter, prop, in)
% A valid design of M2 from its tooth sets, its stages, the parts of the stages and its
% three shafts: the mass breakdown of the rough model (box), the housing envelope, the
% lower bound LB of its pair (bound) and the key.
own = [rgb_mass('shaft', in, quill.sh.d_o, quill.sh.d_i, quill.L), ...
    rgb_mass('shaft', in, inter.sh.d_o, inter.sh.d_i, inter.L)];
[mass, env] = box(p1, p2, s1.b, s2.b, own, prop, in);
i = t1.i * t2.i;
key = struct('mass', mass.total, 'ratio', i, 'ratio_err', abs(i / in.i_target - 1), ...
    'hunt', t1.hunt_sp && t1.hunt_pr && t2.hunt_sp && t2.hunt_pr, 'v', [s1.r_sp.v, s2.r_sp.v], ...
    'v_max', [vMax(), vMax()], 'offset', NaN);
L = struct('t1', t1, 't2', t2, 's1', s1, 's2', s2, 'quill', quill, 'inter', inter, 'prop', prop, ...
    'mass', mass, 'env', env, 'key', key, 'bound', box(p1, p2, s1.b, s2.b, [], prop, in).total);
end

function x = interLength(b, t_c)
% The length of the intermediate shaft [mm], an assumption of the app: from the output
% plate of the first carrier to the far face of the second sun, across the 30 mm between
% the stage zones of the housing (15 mm at each end of a zone), the input plate of the
% second carrier (t_c = 0.25 b_2) and the second sun (b = b_2).
x = b + t_c + 30;
end

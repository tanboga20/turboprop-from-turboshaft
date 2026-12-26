function C = sizeCarriers(res, opts)
%SIZECARRIERS How thick the plates of the planet carriers have to be, and the slope their planets are ground with.
%   C = gbd.calc.carrierfea.sizeCarriers(res) for a gbd.run result with a design. The torque twists a carrier,
%   and its pins tilt. This tilt comes with every load in the same sense, so the teeth of the planets are ground with it:
%   the correction f_m of gbd.calc.carrierfea.compute, in whole µm. At a small load the pins stand nearly
%   straight, and the teeth carry the correction the other way round (check part_load). Where that is more
%   than the rating allows, the correction gets smaller, as long as what is left of the tilt at the rated
%   load stays within the rating too (check tilt_share). Where no correction does both, the plates grow in steps of 1 mm,
%   to 0.75 of the face width at the most. The posts fill the room between the planets
%   already, and most of the tilt is theirs: where thicker plates do not cure it, the plates stay as they were.
%   opts: progress, called with the number of the stage and that of the solution.
%   C is a struct array, one per planetary stage in the order of gbd.arch.parts:
%     stage     its number
%     t0_mm     the thickness of the plates by the rule, t_mm the one found
%     corr_um   the correction: positive where metal goes off at the end of the propeller
%     rest_um   what is left of the tilt at the rated load, along the line of action
%     part0, part   the hardest load at the end of the tooth with t0_mm and with t_mm, in parts of the allowed one
%     tilt_um   the tilt over the face width at the rated load
%     ok        whether both checks hold
%   [] without planetary stages, without the PDE Toolbox and where no carrier can be computed.

MOST = 0.75;                               % of the face width (assumption)
RUNS = 5;                                  % solutions per stage
if nargin < 2
    opts = struct();
end
C = struct('stage', {}, 't0_mm', {}, 't_mm', {}, 'corr_um', {}, 'rest_um', {}, 'part0', {}, 'part', {}, 'tilt_um', {}, 'ok', {});
t = gbd.calc.shared.toolbox('pde');
stages = numel(gbd.arch.parts(res).planetary);
if ~t.ok || stages == 0
    C = [];
    return
end
if ~isfield(res, 'detail') || ~isstruct(res.detail) || ~isscalar(res.detail)
    res.detail = struct();
end
res.detail.carriers = [];
for k = 1:stages
    at = zeros(0, 2);                      % rows [thickness, share of the allowed load]
    t = [];
    for n = 1:RUNS
        if isfield(opts, 'progress') && ~isempty(opts.progress)
            opts.progress(k, n);
        end
        x = res;
        if ~isempty(t)
            x.detail.carriers = struct('stage', k, 't_mm', t, 'corr_um', 0);
        end
        q = solve(x, k);
        if isempty(q)
            C = [];
            return
        end
        at(end + 1, :) = [q.t, q.part]; %#ok<AGROW>
        if n == 1
            first = q;
        end
        most = max(floor(MOST * q.b), ceil(first.t));
        if q.ok || q.t >= most
            break
        end
        slope = 0.5;                       % the share falls like the root of the tilt: its exponent
        if n > 1
            slope = min(max(-diff(log(at(end - 1:end, 2))) / diff(log(at(end - 1:end, 1))), 0.15), 3);
        end
        t = min(max(ceil(q.t * max(q.part / 0.98, 1)^(1 / slope)), floor(q.t) + 1), most);
    end
    if ~q.ok
        q = first;
    end
    C(k) = struct('stage', k, 't0_mm', first.t, 't_mm', q.t, 'corr_um', q.corr, 'rest_um', q.rest, 'part0', first.part, ...
        'part', q.part, 'tilt_um', q.tilt, 'ok', q.ok);
end
end

function q = solve(res, k)
% The carrier of stage k with the correction its own tilt asks for; [] when it cannot be computed.
q = [];
S = gbd.calc.carrierfea.designSets(res);
v = S(k).values;
spec = gbd.calc.carrierfea.spec();
in = cell2struct(reshape({spec.inputs.default}, [], 1), reshape({spec.inputs.id}, [], 1), 1);
for id = reshape(fieldnames(v), 1, [])
    in.(id{1}) = v.(id{1});
end
in.corr_um = 0;
out = gbd.calc.carrierfea.compute(in);
fm = valueOf(out, 'fm');
if isnan(fm)
    return
end
way = 1;                                   % a flexible pin can give back more than the plate tilts
if v.back_mrad > 0 && valueOf(out, 'seat') < valueOf(out, 'back')
    way = -1;
end
for um = round(fm):-1:ceil(fm / 2)         % the largest correction that holds at every load
    in.corr_um = um;
    out = gbd.calc.carrierfea.compute(in); % the same solution, from memory
    state = @(id) out.checks(strcmp({out.checks.id}, id));
    [a, b] = deal(state('part_load'), state('tilt_share'));
    if isnan(a.value) || isnan(b.value)
        return
    end
    if ~strcmp(a.state, 'finding') || strcmp(b.state, 'finding')
        break
    end
end
q = struct('t', v.tA_mm, 'b', v.b_mm, 'corr', way * in.corr_um, 'rest', fm - in.corr_um, 'part', a.value / 100, ...
    'tilt', valueOf(out, 'tilt'), 'ok', ~any(strcmp({a.state, b.state}, 'finding')));
end

function x = valueOf(out, id)
r = out.rows(strcmp({out.rows.id}, id));
x = NaN;
if ~isempty(r)
    x = r(1).value;
end
end

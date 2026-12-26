function p = shaftPart(id, x, G, opts)
%SHAFTPART A shaft of the plan, or a gear cut on it, in its place.
%   p = gbd.cad.plan.shaftPart(id, x)            gbd.cad.part.shaft
%   p = gbd.cad.plan.shaftPart(id, x, G, opts)   gbd.cad.part.gear on that shaft
%
%   x: sh with d_o and d_i [mm]; stations of gbd.cad.plan.station and flange ([], or z with
%   the first face of the propeller flange), both in the frame of the assembly, pattern, what
%   the propeller asks of that flange (gbd.cad.plan.propFlange); xy, the axis
%   [x y], a row per instance; src, the place of sh in the design ('L.inp.sh.'); mass, that
%   of the mass model [kg].
%   G: the gear as gbd.cad.part.gear takes it, with phase [deg]; its first face is that of
%   the station 'teeth'. opts: group and src of gbd.cad.part.gear. A shoulder beside the teeth
%   that the hob would hit (hob_run of gbd.prod.measure) is left out, where that helps. A ring
%   put on after the teeth are cut takes its place (gbd.cad.plan.spacers).
%   The part starts at its own z = 0, which stands at the least z of the stations.

lo = min([x.stations.z0]);
st = x.stations;
for k = 1:numel(st)
    [st(k).z0, st(k).z1] = deal(st(k).z0 - lo, st(k).z1 - lo);
end
[flangeSource, thicknessSource] = deal('rule:flange_d_ratio', 'rule:flange_t');
spec = struct('d_o', x.sh.d_o, 'd_i', x.sh.d_i, 'stations', st, 'flange', []);
if ~isempty(x.flange)
    spec.flange = struct('d', x.pattern.d, 't', x.pattern.t, 'z', x.flange - lo, ...
        'holes', x.pattern.holes, 'dowels', x.pattern.dowel_holes, 'nose', x.pattern.nose);
    if x.pattern.d > gbd.cad.rule('flange_d_ratio') * x.sh.d_o
        flangeSource = 'calc:gbd.cad.plan.propFlange';
    end
    if x.pattern.t > gbd.cad.rule('flange_t')
        thicknessSource = 'calc:gbd.cad.plan.propFlange';
    end
end
p = bodyOf(id, spec, x, flangeSource, thicknessSource);
phase = 0;
if nargin > 2
    opts.src.z0 = 'layout';
    phase = G.phase;
    p = cutOn(p);
    [room, ~, M] = gbd.prod.measure(p, 'hob_run');
    if room < M.limit                       % the hob would hit the shoulder beside the teeth
        spec.clear = M.limit;
        q = cutOn(bodyOf(id, spec, x, flangeSource, thicknessSource));
        [room, ~, M] = gbd.prod.measure(q, 'hob_run');
        if ~(room < M.limit)
            p = q;
        end
    end
end
p.mass_model_kg = x.mass;
p = gbd.cad.plan.place(p, [x.xy, repmat(lo, size(x.xy, 1), 1)], phase);

    function q = cutOn(shaft)
        opts.shaft = shaft;
        opts.shaft.z0 = st(strcmp({st.role}, 'teeth')).z0;
        q = gbd.cad.part.gear(id, rmfield(G, 'phase'), [], opts);
    end
end

function p = bodyOf(id, spec, x, flangeSource, thicknessSource)
% The shaft without teeth, with the sources of its sizes.
p = gbd.cad.plan.sources(gbd.cad.part.shaft(id, spec), {'spec.d_o', [x.src 'd_o']; ...
    'spec.d_i', [x.src 'd_i']; 'spec.stations', 'layout'; ...
    'spec.flange.d', flangeSource; 'spec.flange.t', thicknessSource; ...
    'spec.flange.holes', 'calc:gbd.cad.plan.propFlange'; 'spec.flange.dowels', 'calc:gbd.cad.plan.propFlange'; ...
    'spec.flange.nose', 'calc:gbd.cad.plan.propFlange'});
end

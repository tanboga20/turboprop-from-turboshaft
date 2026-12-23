function [L, why] = chosenDesign(build, in, t, points, e_min)
%CHOSENDESIGN The design of a choice: its stages at the chosen modules, widths and factors.
%   [L, why] = gbd.arch.select.chosenDesign(build, in, t, points, e_min)
%
%   build is the handle build of the architecture (gbd.arch.catalog), in its legacy-form
%   inputs with the chosen stages (in.stage: gbd.arch.stage.only), t the tooth set as build
%   takes it, points the sizing point of each stage (the handle points of the architecture)
%   and e_min the smallest axis offset (NaN: none). L is the design, [] when a stage fails a
%   criterion or the design one of its own. why is then {cause, reading} with the cause of
%   gbd.arch.select.causes (stage1_gears, shaft, ...), else {}.
%   gbd.arch.m0.run to gbd.arch.m4.run build a chosen design with it.

L = [];
s = cell(1, numel(points));
for k = 1:numel(points)
    p = points(k);
    [s{k}, w] = gbd.arch.stage.variant(p.t, p.T, p.n, in, in.stage(k), p.n_lo);
    if isempty(s{k})
        name = 'stage';
        if numel(points) > 1
            name = sprintf('stage%d', k);
        end
        why = {[name '_' w.cause], w.reading};
        return
    end
end
[L, why] = build(in, t, s, e_min);
end

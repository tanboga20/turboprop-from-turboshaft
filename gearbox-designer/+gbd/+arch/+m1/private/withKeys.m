function D = withKeys(D, in)
% The valid designs D, each with its mass (gbd.arch.layout.drawnMass) and its key
% (gbd.arch.catalog): mass, ratio and ratio
% error, hunting teeth in both planet meshes, the pitch line speeds
% of the two stages (the first stage and the sun-planet mesh) with their limits (200 m/s
% for a helical and 100 for a spur stage: NASA RP-1152, Table 1, PDF p. 9, footnote a; the
% helix angle in.beta1 tells which the first stage is, the planetary stage is spur), and
% the centre distance of the first stage.
v_max = [200 100];
if in.beta1 == 0
    v_max = [100 100];
end
for k = 1:numel(D)
    D(k).mass = gbd.arch.layout.drawnMass('M1', D(k), in);
end
keys = arrayfun(@(L) struct('mass', L.mass.total, 'ratio', L.t.i, ...
    'ratio_err', abs(L.t.i / in.i_target - 1), 'hunt', L.t.hunt_sp && L.t.hunt_pr, ...
    'v', [L.s1.r.v, L.s2.r_sp.v], 'v_max', v_max, 'offset', L.s1.g.a), D, 'UniformOutput', false);
[D.key] = keys{:};
end

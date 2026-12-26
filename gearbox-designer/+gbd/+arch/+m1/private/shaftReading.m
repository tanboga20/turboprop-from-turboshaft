function r = shaftReading(t, s1, in)
% The first shaft of M1 that finds no diameter, in the order rgb_layout sizes them (the
% input, the intermediate, then the propeller shaft; rgb_layout.m:46-62), with its
% criterion nearest to its limit at the largest diameter tried
% (gbd.arch.layout.shaftReading): the first-stage shafts by gbd.arch.layout.gearShaft,
% which gives the shafts of rgb_layout (its gear at mid-span, the disc masses of
% rgb_layout.m:47-48), the propeller shaft by gbd.arch.layout.propShaft.
L1 = s1.b + in.span1_extra;
r1 = s1.r;
shafts = {'in', s1.g.d1, in.T_PT, in.n_PT, 'pinion'; 'mid', s1.g.d2, in.T_PT * t.u1, in.n_PT / t.u1, 'gear2'};
for j = 1:2
    [name, d, T, n, part] = shafts{j, :};
    loads = struct('x', L1 / 2, 'F1', r1.Ft, 'F2', r1.Fr, 'C1', 0, 'C2', r1.Fa * d / 2 / 1e3);
    disc = struct('x', L1 / 2, 'm', rgb_mass(part, in, d, s1.b));
    [x, top] = gbd.arch.layout.gearShaft(loads, r1.Fa, T, n, L1, disc, in);
    if isempty(x)
        r = gbd.arch.layout.shaftReading(top, name, in);
        return
    end
end
[~, top] = gbd.arch.layout.propShaft(in);
r = gbd.arch.layout.shaftReading(top, 'prop', in);
end

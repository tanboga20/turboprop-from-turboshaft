function A = axialLoads(res)
%AXIALLOADS The thrust that each main shaft passes to the housing.
%   A = gbd.cad.plan.axialLoads(res): res a gbd.run result. A has the fields pinion, mid, idler
%   and prop, the shafts of gbd.cad.plan.bearingRow, each a struct with
%     P    the largest axial load of its four-point bearing [N]: P0 of gbd.arch.parts, which is
%          the load at K_over times the torque and at the full thrust of the propeller. 0 for a
%          shaft without one, or whose gears push nowhere.
%     M    the moment that comes to the same bearings at the limit load [N·m]: that of the
%          propeller, its weight at the load factor and its gyroscopic moment
%          (gbd.arch.layout.propMoments); Inf for a gear shaft, where it is not split off
%     way  the direction along z the load has while the propeller pulls: -1 at the pinion, 1 at
%          the others, whose helix has the other hand
%   The load is taken in both directions (assumption of the app): the thrust of a propeller in
%   reverse is no greater than that ahead, and a gear turns its axial force round only when the
%   torque turns round.

D = gbd.arch.parts(res);
[~, M] = gbd.arch.layout.propMoments(res.R.in);
names = {'pinion', 'inp'; 'mid', 'mid'; 'idler', 'idler'; 'prop', 'prop'};
for n = names.'
    k = strcmp({D.bearings.key}, [n{2} '_QJ']);
    A.(n{1}) = struct('P', 0, 'M', Inf, 'way', 1);
    if any(k)
        A.(n{1}).P = max(abs([D.bearings(k).P0]));
    end
end
A.prop.M = M;
A.pinion.way = -1;
end

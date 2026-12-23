function M = meshes(code, L, mc)
%MESHES The gear meshes of a design as the noise index reads them, quickly.
%   M = gbd.calc.noise.meshes(code, L, mc) reads the design L of the arrangement code ('M0'
%   to 'M4'; res.R.best or an element of a search's designs). mc is the maximum continuous
%   torque over the design torque (gbd.calc.noise.point; 1 when left out). M is a 1xK
%   struct array, one per kind of mesh, in the order of gbd.arch.parts, with the fields
%     g       the pair, with the fields of legacy gear_geometry (gear 1 the smaller gear)
%     T1, n1  torque [N·m] at the maximum continuous power and speed [rpm] of gear 1, in a
%             planetary stage relative to the carrier
%     count   how many such meshes work side by side: the planets of a stage, the two
%             paths of M3, else 1
%     z_c     in a planetary stage the teeth of the gear in the middle, sun or ring, which
%             set the phase between the planets; else 0
%     C_a     tip relief [um]; NaN: the rule of gbd.calc.noise.index
%     L       its length [base pitches]; NaN: the rule
%   An unknown code gives an empty list.

if nargin < 3
    mc = 1;
end
M = struct('g', {}, 'T1', {}, 'n1', {}, 'count', {}, 'z_c', {}, 'C_a', {}, 'L', {});
switch code
    case 'M0'
        M = pair(L.s, 1, mc);
    case 'M1'
        M = [pair(L.s1, 1, mc), planets(L.t, L.s2, mc)];
    case 'M2'
        M = [planets(L.t1, L.s1, mc), planets(L.t2, L.s2, mc)];
    case 'M3'
        M = [pair(L.s1, 2, mc), pair(L.s2, 2, mc)];
    case 'M4'
        M = planets(L.t, L.s, mc);
end
end

function m = pair(s, count, mc)
m = one(s.g, s.r, count, 0, mc);
end

function m = planets(t, s, mc)
m = [one(s.g_sp, s.r_sp, t.N, t.zs, mc), one(s.g_pr, s.r_pr, t.N, t.zr, mc)];
end

function m = one(g, r, count, z_c, mc)
% The stored rating gives the torque and the speed the stage was sized at.
m = struct('g', g, 'T1', mc * r.Ft * g.d1 / 2000, 'n1', 60000 * r.v / (pi * g.d1), 'count', count, ...
    'z_c', z_c, 'C_a', NaN, 'L', NaN);
end

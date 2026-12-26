function [S, F] = shaftStress(P, res)
%SHAFTSTRESS The strength of the parts whose radial oil holes carry torque past them.
%   [S, F] = gbd.cad.oil.shaftStress(P, res): P the part plan with its oil system
%   (gbd.cad.oil.addTo), res the gbd.run result it was made from. Lengths in mm.
%
%   S is a struct array, an element for the hollow input shaft and one for the coupling to the
%   propeller shaft, each where it has holes: part (its id), z_mm (the height of the holes in
%   the assembly) and the fields of gbd.cad.oil.holeStress. The engine turns the input shaft
%   at its rear end, so the whole torque goes past the holes, which lie outside of both
%   rollers: no bending is left there. The hole of the coupling lies between its two joints,
%   where the whole torque of the propeller goes through too.
%   F: the finding shaft_stress for a safety below 1.

S = struct('part', {}, 'z_mm', {}, 'n', {}, 'd_mm', {}, 'd_o', {}, 'd_i', {}, 'T_Nm', {}, 'T_lim_Nm', {}, ...
    'tau_MPa', {}, 'hoop_MPa', {}, 'sigma_MPa', {}, 'limit_MPa', {}, 'safety_yield', {}, 'safety_start', {}, 'safety', {});
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
D = gbd.arch.parts(res);
of = @(key) D.shafts(strcmp({D.shafts.key}, key));
for b = P.oil.branches
    H = b.drills(strcmp({b.drills.kind}, 'shaft'));
    if isempty(H)
        continue
    end
    if ~isempty(b.joint)
        K = P.layout.coupling;
        q = gbd.cad.oil.holeStress(of('prop'), numel(H), H(1).d_mm, K.d, K.d_i);
    else
        q = gbd.cad.oil.holeStress(of('inp'), numel(H), H(1).d_mm);
    end
    q.part = H(1).in;
    q.z_mm = H(1).from(3);
    S(end + 1) = orderfields(q, S); %#ok<AGROW>
end
for q = S([S.safety] < 1)
    p = P.parts(strcmp({P.parts.id}, q.part));
    msg = gbd.calc.shared.say('caddrill_shaft_stress', {p.name_tr, p.name_en}, round(q.sigma_MPa), q.limit_MPa, ...
        round(q.safety_start, 2));
    F(end + 1) = struct('code', 'shaft_stress', 'msg_tr', msg{1}, 'msg_en', msg{2}); %#ok<AGROW>
end
end

function [S, F] = shaftStress(P, res)
%SHAFTSTRESS The strength of the parts whose radial oil holes carry torque past them.
%   [S, F] = gbd.cad.oil.shaftStress(P, res): P the part plan with its oil system
%   (gbd.cad.oil.addTo), res the gbd.run result it was made from. Lengths in mm.
%
%   S is a struct array, an element for the hollow input shaft, one for the coupling to the
%   propeller shaft and one for the hub of the last carrier, each where it has holes: part (its id),
%   z_mm (the height of the holes in the assembly) and the fields of gbd.cad.oil.holeStress. The engine
%   turns the input shaft at its rear end, so the whole torque goes past the holes, which lie outside
%   of both rollers: no bending is left there. The hole of the coupling lies under its rear teeth. It
%   counts, on the safe side, as if the whole torque of the propeller went past it. The hub of a carrier has the teeth of the
%   coupling in its bore, and they begin in its plate already. Past the holes goes what the teeth
%   ahead of them take. Assumption of the app, on the safe side: the coupling is tilted until the
%   rear ends of the teeth just carry nothing, and their load rises evenly to the front end. Without
%   such teeth the whole torque goes past the holes. They count as if they went through the whole wall,
%   from the outside of the hub to the oil groove round the teeth, and the hub has the metal of the
%   carrier.
%   F: the finding shaft_stress for a safety below 1.

S = struct('part', {}, 'z_mm', {}, 'n', {}, 'd_mm', {}, 'd_o', {}, 'd_i', {}, 'T_Nm', {}, 'T_lim_Nm', {}, ...
    'tau_MPa', {}, 'hoop_MPa', {}, 'sigma_MPa', {}, 'limit_MPa', {}, 'safety_yield', {}, 'safety_start', {}, 'safety', {});
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
D = gbd.arch.parts(res);
of = @(key) D.shafts(strcmp({D.shafts.key}, key));
for b = P.oil.branches
    if b.rotating && strcmp(b.sleeve.type, 'hub')
        S(end + 1) = orderfields(hub(P, b, of('prop')), S); %#ok<AGROW>
    end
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

function q = hub(P, b, s)
% The hub of a carrier beside the holes that take the oil in, s the propeller shaft behind it.
k = b.sleeve;
[d_o, d_i] = deal(2 * k.r_feed, 2 * k.r_root);
if ~isempty(b.joint)
    K = P.layout.coupling;
    ahead = min(max((K.z0 + K.L - k.z_groove + k.d_feed / 2) / K.L, 0), 1);        % the teeth ahead of the holes
    [s.T, s.T_lim] = deal(s.T * ahead * (2 - ahead), s.T_lim * ahead * (2 - ahead));
end
own = arrayfun(@(h) strcmp(h.in, b.id) && abs(h.from(3) - k.z_groove) < 1e-6 && abs(norm(h.from(1:2)) - k.r_feed) < 1e-6, b.drills);
metal = gbd.mat.of(s.in, 'carrier');
if ~strcmp(metal, gbd.mat.of(s.in, 'shaft'))
    s.in = gbd.mat.put(s.in, struct('shaft', metal));
end
k_b = 1.51 * d_o^-0.157;                                   % the size factor of the shaft check, over 51 mm
if d_o <= 51
    k_b = 1.24 * d_o^-0.107;
end
s.ref.sh.S_e = min(0.5 * s.in.shaft_su, 700) * s.in.ka * k_b * s.in.ke;
q = gbd.cad.oil.holeStress(s, nnz(own), k.d_feed, d_o, d_i);
q.part = b.id;
q.z_mm = k.z_groove;
end

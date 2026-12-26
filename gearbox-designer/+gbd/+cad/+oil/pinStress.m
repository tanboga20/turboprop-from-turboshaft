function [S, F] = pinStress(P, res)
%PINSTRESS The bending stress of the planet pins with their oil holes.
%   [S, F] = gbd.cad.oil.pinStress(P, res): P the part plan with its oil system
%   (gbd.cad.oil.addTo), res the gbd.run result it was made from. Lengths in mm.
%
%   S is a struct array, one row per stage:
%     part, stage       ids of the pin and of the stage (gbd.arch.parts)
%     F_N               the load of the pin at the largest transient torque: the design's gear
%                       load times K_over, with the centrifugal load of the planet across it
%     span_mm           between the middles of the two carrier plates
%     M_Nm              the larger of two: F/8 (2 span - w) in the middle of a pin on two hinges, the load spread
%                       over the width w of the planet, and the moment at a plate, where the pin helps the posts to
%                       hold the far plate (gbd.calc.carrierfea.carrierFrame, a pin that does not lean in its hole)
%     sigma_solid_MPa   without oil holes: 32 M D/(pi (D^4 - d^4))
%     sigma_MPa         with them: the holes of the fullest section taken out of the second
%                       moment of area as if they lay where the bending is largest, and three
%                       times the stress beside a hole
%     limit_MPa         the yield strength of the shafts of the design (in.shaft_sy)
%     safety            limit over sigma
%   The pin turns with the carrier, so the load stands still on it and the yield strength is
%   the limit, not a fatigue strength.
%   Three times the stress is the known value for a small round hole in a wide plate under
%   tension. Assumption of the app: it is used at the place of the largest bending. The holes
%   lie at right angles to the gear load, where the bending stress is nearly zero, so the real
%   stress is lower. Assumption of the app too: the pin has the strength of the shafts.
%   A flexible pin has no row: gbd.calc.housingfea.flexPin checks it. The oil leaves its core in the
%   middle, where nothing bends it, and enters through its seat, where private/transfer.m keeps the stress
%   beside the hole below that of the core.
%   F: the finding pin_stress for a pin above its limit.

S = struct('part', {}, 'stage', {}, 'F_N', {}, 'span_mm', {}, 'M_Nm', {}, 'sigma_solid_MPa', {}, 'sigma_MPa', {}, ...
    'limit_MPa', {}, 'safety', {});
F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
D = gbd.arch.parts(res);
for s = D.planetary
    p = P.parts(strcmp({P.parts.kind}, 'pin') & [P.parts.group] == str2double(s.key(end)));
    if isempty(p)
        continue
    end
    p = p(1);
    of = @(name) p.params(strcmp({p.params.name}, name)).value;
    if any(strcmp({p.params.name}, 'd_core'))
        continue
    end
    [Do, Di, L, gap] = deal(of('d'), of('bore'), of('L'), of('b'));
    b = s.ref.brg;
    P0 = hypot(b.F_gear * s.in.K_over, b.F_c);
    span = (L + gap) / 2;
    M = max(P0 / 8 * (2 * span - min(s.b, gap)), atPlate(P, res, s, P0, Do, Di, gap)) / 1e3; % N·m
    I = pi / 64 * (Do^4 - Di^4);
    % the holes of each section: a strip d wide from the bore to the skin, far from the axis
    H = p.features(strcmp({p.features.type}, 'Drill'));
    lost = 0;
    for k = 1:numel(H)
        z = H(k).args.from(3);
        here = 0;
        seen = zeros(0, 1);
        for h = H
            a = h.args;
            side = sign(a.from(1) + a.to(1));              % coaxial holes of one side count once
            if abs(a.from(3) - z) < a.d / 2 && ~any(seen == side)
                same = arrayfun(@(q) abs(q.args.from(3) - z) < q.args.d / 2 && sign(q.args.from(1) + q.args.to(1)) == side, H);
                here = here + max(arrayfun(@(q) q.args.d, H(same))) * (Do^3 - Di^3) / 24;
                seen(end + 1) = side; %#ok<AGROW>
            end
        end
        lost = max(lost, here);
    end
    solid = M * 1e3 * Do / 2 / I;
    sigma = solid;
    if ~isempty(H)
        sigma = 3 * M * 1e3 * Do / 2 / (I - lost);
    end
    limit = s.in.shaft_sy;
    S(end + 1) = struct('part', p.id, 'stage', s.key, 'F_N', P0, 'span_mm', span, 'M_Nm', M, ...
        'sigma_solid_MPa', solid, 'sigma_MPa', sigma, 'limit_MPa', limit, 'safety', limit / sigma); %#ok<AGROW>
    if sigma > limit
        msg = gbd.calc.shared.say('caddrill_pin_stress', {p.name_tr, p.name_en}, round(sigma), limit);
        F(end + 1) = struct('code', 'pin_stress', 'msg_tr', msg{1}, 'msg_en', msg{2}); %#ok<AGROW>
    end
end
end

function M = atPlate(P, res, s, F, d, bore, gap)
% The moment of the pin at the face of a plate [N·mm], 0 for a plan without the carrier of this stage.
M = 0;
c = P.parts(strcmp({P.parts.kind}, 'carrier') & [P.parts.group] == str2double(s.key(end)));
if isempty(c)
    return
end
c = cell2struct({c(1).params.value}, matlab.lang.makeValidName({c(1).params.name}), 2);
for name = {'post_w', 'post_t', 'd_hub'}
    if ~isfield(c, name{1})
        c.(name{1}) = 0;
    end
end
E = gbd.mat.plate(gbd.mat.of(res.R.in, 'carrier'));
b = min(s.b, gap);
r = gbd.calc.carrierfea.carrierFrame(struct('N', s.N, 'a', c.pin_circle_d / 2, 'd_pin', d, 'd_bore', bore, 'b', b, ...
    'gap', (gap - b) / 2, 'post_w', c.post_w, 'post_t', c.post_t, 'F', F, 'E', E, 'nu', 0.3, 't_A', c.plate_t, ...
    't_B', c.plate_t, 'R_c', c.plate_d / 2, 'r_in', max(c.d_sun_bore, c.d_hub) / 2, 'E_pin', 206000), []);
M = max(r.M_pin);
end

function s = springLaw(b, values, E)
%SPRINGLAW How far a rolling bearing gives under its load.
%   s = gbd.calc.bearing.springLaw(b, values, E): b a bearing of gbd.arch.parts, values its inputs of
%   gbd.calc.bearing.designSets, E the modulus of its steel [MPa]. s has the fields
%     K, power   the law F = K δ^power [N, mm]: across the axis for a roller bearing, along it for a four-point one
%     count      its rollers or balls, d_w and l_w [mm] their size (l_w NaN for balls), C0 [N], name of the
%                catalogue bearing, '' where none carries the load: the size it needs at least then
%     k          the force divided by the way at the largest load of the duty [N/mm]: K^(1/power) F^(1 - 1/power)
%   ISO 16281:2025, 6.2 and 6.3. A steel roller gives Q = 35948 L_we^(8/9) δ^(10/9) ((42), (43)), a ball
%   Q = c_P δ^(3/2) ((39), (40)). The rollers are those of gbd.calc.bearing.rollerSize, as in the life of the bearing.
%   Assumptions: no clearance and no preload, so half of the rollers carry; the balls have the size and the number
%   that rollerSize gives to rollers, a contact angle of 35 degrees and the grooves 0,52 and 0,53 D_w of (B.1), (B.2).

pick = gbd.calc.bearing.choose(values);
row = [];
if ~any(strcmp(pick.result, 'none'))
    row = gbd.calc.bearing.rowOf(pick.designation);
end
if isempty(row) || height(row) ~= 1                  % none in the catalogue: the size it needs at least
    [d, D, C, C0, name] = deal(b.d, 1.6 * b.d, b.ref.C_req, b.ref.C0_req, '');
else
    [d, D, C, C0, name] = deal(row.d, row.D, row.C, row.C0, char(row.designation));
end
g = gbd.calc.bearing.rollerSize(d, D, C, C0);
s = struct('K', NaN, 'k', NaN, 'power', 10 / 9, 'count', g.Z, 'd_w', g.D_w, 'l_w', g.L_w, 'C0', C0, 'name', name);
if strcmp(b.type, 'roller')
    turn = 2 * pi * (0:g.Z - 1) / g.Z;
    s.K = 35948 * g.L_w^(8 / 9) * sum(max(cos(turn), 0).^(19 / 9));
else
    a = 35;                                          % degrees, the contact angle
    w = g.D_w * cosd(a) / g.D_pw;
    deep = groove(4 - 1 / 0.52 + 2 * w / (1 - w), (1 / 0.52 + 2 * w / (1 - w)), g.D_w) + ...
        groove(4 - 1 / 0.53 - 2 * w / (1 + w), (1 / 0.53 - 2 * w / (1 + w)), g.D_w);
    c = pi / sqrt(4.5) * E / (1 - 0.3^2) * deep^(-3 / 2);
    [s.power, s.l_w] = deal(3 / 2, NaN);
    s.K = g.Z * c * sind(a)^(5 / 2);                 % each ball: δ = δ_a sin α, F_a = Z Q sin α
end
s.k = s.K^(1 / s.power) * max(b.F(:, 2 + ~strcmp(b.type, 'roller')))^(1 - 1 / s.power);
end

function g = groove(total, difference, D_w)
% K (Σρ/(χ² E))^(1/3) of one contact of a ball, ISO 16281:2025 (36) and Annex E: total D_w Σρ, difference D_w Σρ F(ρ),
% χ the ratio of the axes of the ellipse, K and E the complete elliptic integrals of 1 - 1/χ².
want = difference / total;
x = fzero(@(x) ratio(x) - want, [1 + 1e-6, 1e3]);
[K, E] = ellipke(1 - 1 / x^2);
g = K * (total / D_w / (x^2 * E))^(1 / 3);

    function F = ratio(x)
        [K1, E1] = ellipke(1 - 1 / x^2);
        F = ((x^2 + 1) * E1 - 2 * K1) / ((x^2 - 1) * E1);
    end
end

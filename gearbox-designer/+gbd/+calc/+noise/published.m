function P = published(M, P_W, n_slow)
%PUBLISHED The sound power of a gearbox by four published ways, each with its range.
%   P = gbd.calc.noise.published(M, P_W, n_slow) for the meshes M at their torque T1
%   (gbd.calc.noise.meshes), the power P_W [W] and the speed n_slow of the slowest shaft
%   [rpm] is a 1x4 struct array with the fields
%     id        'heli', 'trend', 'ratio', 'general'
%     low, high sound power level [dB re 1 pW]; equal but for 'ratio'
%     valid     whether the gearbox lies where the way was derived or measured
%     detail    'heli': per element of M the fields f [Hz], T [N·m], L [dB] and valid; NaN and
%               false for the planet-ring mesh, which its stage already counts. Else []
%
%   heli     NASA CP-2052 (1978), p. 668, sound power of each gear mesh, tau in lbf in, f in Hz:
%              spur gears      20 lg tau + 37.8 lg f - 91,    2nd and 3rd harmonic -5, -22 dB
%              planet system   12.8 lg tau + 37.8 lg f - 59,  -10.5, -23 dB
%            tau is the torque that enters the mesh (its Fig. 13): of the pinion and of the
%            sun. That of the sun gives the 98.5 dB its Fig. 9 predicts at 348 Hz within 1 dB,
%            the torque of the carrier 8 dB more. Helical gears are taken as spur gears, which makes them
%            louder than they are. Range:
%            mesh frequencies of 348 to 3060 Hz (p. 663 and Table I) and torques of 1270 to
%            36,000 N·m (the lines of Fig. 13). Only the meshes in the range are added; when
%            there is none the way does not hold and gives the sum of all.
%   trend    NASA CR-191057, Fig. 47 (p. 104), the "typical industry trend from wide range of
%            transmissions": 107.7 dB at 1890 hp to 115.1 dB at 5030 hp, read off the figure,
%            within 0.2 dB. It is sound power: "dB re 10^-12 Watts". The measured AH-64
%            gearbox (110.8 dB at 2828 hp, p. 103) lies on it.
%   ratio    Houser 1991 in NASA TM-105331, p. 1-2: a very good gearbox gives 10^-8 to 10^-7
%            of its power off as sound.
%   general  UFC 3-450-01 (2022), (B-17): L_p = 78 + 3 lg n + 4 lg hp in every octave band from
%            125 to 8000 Hz, 3 and 6 dB less at 63 and 31 Hz, at 3 ft in a room of 800 ft2. The
%            bands are added, and the sound power is 8 dB above the sound pressure there
%            (Table C-2). Range: that of its Table B-27, 50 to 2000 hp and 600 to 4800 rpm.

hp = P_W / 745.69987;
P = struct('id', {'heli', 'trend', 'ratio', 'general'}, 'low', NaN, 'high', NaN, 'valid', false, 'detail', []);

% ---- the helicopter formula, mesh by mesh
K = numel(M);
d = struct('f', cell(1, K), 'T', NaN, 'L', NaN, 'valid', false);
for k = 1:K
    m = M(k);
    d(k).f = m.g.z1 * m.n1 / 60;
    if m.z_c == 0
        d(k).T = m.T1;
        d(k).L = 20 * log10(d(k).T * 8.8507458) + 37.8 * log10(d(k).f) - 91 + sumOf([0, -5, -22]) + 10 * log10(m.count);
    elseif ~m.g.internal
        d(k).T = m.count * m.T1 * m.z_c / m.g.z1;            % all planets on the sun
        d(k).L = 12.8 * log10(d(k).T * 8.8507458) + 37.8 * log10(d(k).f) - 59 + sumOf([0, -10.5, -23]);
    end
    d(k).valid = d(k).f >= 348 && d(k).f <= 3060 && d(k).T >= 1270 && d(k).T <= 36000;
end
use = [d.valid];
P(1).valid = any(use);
if ~any(use)
    use = ~isnan([d.L]);
end
[P(1).low, P(1).high] = deal(sumOf([d(use).L]));
P(1).detail = d;

% ---- the measured trend, the share of the power, the general formula
[P(2).low, P(2).high] = deal(107.7 + 17.4 * log10(hp / 1890));
P(2).valid = hp >= 1890 && hp <= 5030;
P(3).low = 10 * log10(1e-8 * P_W / 1e-12);
P(3).high = P(3).low + 10;
P(3).valid = P_W > 0;
bands = sumOf([zeros(1, 7), -3, -6]);
[P(4).low, P(4).high] = deal(78 + 3 * log10(n_slow) + 4 * log10(hp) + bands + 8);
P(4).valid = hp >= 50 && hp <= 2000 && n_slow >= 600 && n_slow <= 4800;
end

function L = sumOf(L)
% The level of several sounds together.
L = 10 * log10(sum(10.^(L / 10)));
end

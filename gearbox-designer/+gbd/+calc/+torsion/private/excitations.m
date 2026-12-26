function x = excitations(n1, ratio, blades, range)
%EXCITATIONS The frequencies at which the turbine and the propeller push the drive train.
%   x = excitations(n1, ratio, blades, range) is a struct array for the first rotor at n1
%   [rpm], the propeller at ratio n1 with the given number of blades and the steady speed
%   range [lo hi] as shares of n1: once a turn of the propeller (1P), each blade passing
%   (n_B P) and twice that, and once and twice a turn of the turbine. Its fields:
%     name    {tr, en}
%     short   its short name in a drawing, {tr, en}
%     from    'propeller' or 'turbine'
%     f       frequency at n1 [Hz]
%     lo, hi  its band over the range [Hz]

P = n1 * ratio / 60;
T = n1 / 60;
list = {
    'torsion_x_1p',     1,          P, 'propeller'
    'torsion_x_blade',  blades,     P, 'propeller'
    'torsion_x_blade2', 2 * blades, P, 'propeller'
    'torsion_x_turb1',  1,          T, 'turbine'
    'torsion_x_turb2',  2,          T, 'turbine'};
x = struct('name', {}, 'short', {}, 'from', {}, 'f', {}, 'lo', {}, 'hi', {});
for k = 1:size(list, 1)
    [key, order, f, from] = list{k, :};
    short = gbd.calc.shared.say('torsion_x_prop_short', order);
    if strcmp(from, 'turbine')
        short = gbd.calc.shared.say('torsion_x_turb_short', order);
    end
    x(k) = struct('name', {gbd.calc.shared.say(key, order)}, 'short', {short}, 'from', from, ...
        'f', order * f, 'lo', order * f * range(1), 'hi', order * f * range(2));
end
end

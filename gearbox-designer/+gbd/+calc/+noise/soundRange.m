function R = soundRange(P)
%SOUNDRANGE The range the sound power of a gearbox lies in, from the published ways.
%   R = gbd.calc.noise.soundRange(P) for P of gbd.calc.noise.published is [low, high] [dB re
%   1 pW]: from the lowest to the highest of the ways that hold for the gearbox, at least 10 dB
%   to each side of their middle (an assumption of the app: the best way known, a calculation
%   with the finished and measured housing, still missed the measurement by 3 to 5 dB, NASA
%   CR-191057, p. 100, and the sound of one pair of gears moved by up to 25 dB with its speed,
%   NASA TM-106647, p. 2). Whole numbers, rounded outward. NaN when no way holds.

P = P([P.valid]);
R = [NaN, NaN];
if ~isempty(P)
    middle = (min([P.low]) + max([P.high])) / 2;
    half = max(10, max([P.high]) - middle);
    R = [floor(middle - half), ceil(middle + half)];
end
end

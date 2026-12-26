function [H, D] = transmissionError(ea, eb, c, w, C_a, L, fit)
%TRANSMISSIONERROR The loaded transmission error of a gear mesh over one tooth pitch.
%   [H, D] = gbd.calc.noise.transmissionError(ea, eb, c, w, C_a, L)
%   [H, D] = gbd.calc.noise.transmissionError(ea, eb, c, w, [], L, [w_fit, c_fit])
%     ea, eb   transverse contact ratio and overlap ratio [-]
%     c        mean mesh stiffness per width c_ga [N/(mm um)] (gbd.calc.shared.meshStiffness)
%     w        line load in the base plane, F_bt/b [N/mm]
%     C_a, L   relief of the profile at both ends of the path of contact: its amount [um] and
%              its length in base pitches; it grows linearly from 0 to C_a at the end
%     fit      with an empty C_a: the relief that fits the line load w_fit, at which the mean
%              stiffness is c_fit: the largest deflection of the teeth without relief, so that
%              a tooth enters and leaves the mesh without a load at that torque
%   H is 1x3: the amplitudes of the error at once, twice and three times the mesh
%   frequency [um]. D has the fields phase (0 to 1, a tooth pitch), e (the error there [um]),
%   C_a and L.
%
%   A tooth pair at xi (0 to ea, in base pitches from the start of contact) has the stiffness
%   K_max cos(b_0 (xi - ea/2)), b_0 = ((1.11 + ea/2)^2/2 - 1.17)^(-1/2), and the load
%   K (delta - C(xi)), none where the relief C is larger than the deflection delta: Pedrero,
%   Pleguezuelos and Sanchez, Forschung im Ingenieurwesen 83, 401-408, 2019 (open access,
%   https://doi.org/10.1007/s10010-019-00379-w), (1), (2), (12) and (13), and (11) for the
%   amount of the relief. K_max is such that the mean over a pitch is c. Choices of the app:
%     - a helical gear is a row of spur slices across its width (8, and 8 more for each whole eb), each
%       ahead of the next by its part of eb; the slices are not coupled;
%     - the load is not even across the width: one side carries 1.15 times the mean, the K_Hb
%       the app sizes its gears with. In a helical gear the slices then do not cancel wholly;
%       without it the error would vanish at every whole eb, which no real gear does. In a spur
%       gear all slices swing together, and it is left out;
%     - an internal pair has the course of an external one;
%     - the contact outside the nominal path of a loaded tooth without relief is left out.
%   Without a load the error is that of the relief alone.

persistent W
if isempty(W)
    W = {exp(-2i * pi * (1:3)' * (0:127) / 128) / 64, exp(-2i * pi * (1:3)' * (0:31) / 32) / 16};
end
helical = eb > 1e-9;
N = 128 - 96 * helical;                 % a spur gear jumps where a pair enters or leaves
M = 1 + (7 + 8 * ceil(eb)) * helical;
uneven = 0.15 * helical;                % K_Hb - 1
phase = ((1:N)' - 0.5) / N;
place = ((1:M) - 0.5)' / M;                                 % of the slice across the width
pairs = -ceil(eb) * helical - 1:ceil(ea);
xi = reshape(place * eb * helical + pairs, 1, []);
place = reshape(repmat(place, 1, numel(pairs)), 1, []);
near = xi < ea & xi + 1 > 0;                                % the pairs that touch in this pitch
xi = phase + xi(near);
b0 = ((1.11 + ea / 2)^2 / 2 - 1.17)^-0.5;
k = b0 / (2 * sin(b0 * ea / 2) * M) * cos(b0 * (xi - ea / 2)) .* (xi >= 0 & xi <= ea);
if isempty(C_a)
    C_a = fit(1) / (fit(2) * min(sum(k, 2)));
end
k = c * k;
C = 0 * xi + 2 * uneven * w / c * place(near);              % the gap each pair has to close
if C_a > 0 && L > 0
    C = C + C_a / L * (max(0, L - xi) + max(0, xi - ea + L));
end
if w > 0
    e = w / min(sum(k, 2)) + max(C_a, 0) + 2 * uneven * w / c + zeros(N, 1);
else
    C(k == 0) = Inf;                % no load: the pair with the least relief touches
    e = min(C, [], 2);
end
for pass = 1:20 * (w > 0)           % Newton from above: exact once the pairs in contact are known
    on = k .* (e > C);
    next = (w + sum(on .* C, 2)) ./ sum(on, 2);
    if max(abs(next - e)) <= 1e-10 * (1 + max(e))
        break
    end
    e = next;
end
H = abs(W{1 + helical} * e)';
if nargout > 1
    D = struct('phase', phase, 'e', e, 'C_a', C_a, 'L', L);
end
end

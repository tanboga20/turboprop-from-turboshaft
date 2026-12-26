function [I, D] = index(M, varargin)
%INDEX How loud a design is against another one: the noise index [dB], low is quiet.
%   I = gbd.calc.noise.index(code, L, op) for a design L of the arrangement code ('M0' to
%   'M4') is the index in cruise; op = gbd.calc.noise.point(in, P_MC) is the same for all
%   designs of a search. It takes less than a millisecond.
%   [I, I_mc] = gbd.calc.noise.index(code, L, op) also gives that at the maximum continuous
%   torque, in as much time again.
%   [I, D] = gbd.calc.noise.index(M, share) for the meshes M (gbd.calc.noise.meshes) at the
%   share of their torque T1 (1 when left out) is one number; index(M, share, fit) fits the
%   tip relief to the share fit of T1 instead of 1. D has per mesh the fields
%     f       mesh frequency [Hz]
%     C_a, L  tip relief [um] and its length [base pitches]
%     c       mean mesh stiffness per width [N/(mm um)], w line load F_bt/b [N/mm]
%     H       amplitudes of the transmission error at f, 2f and 3f [um]
%     F       amplitudes of the tooth force of one mesh there, in the plane of action [N], c b H
%     R       what the phase between the planets takes away there [dB]
%     level   the parts of the sum there [dB], -Inf where nothing is heard
%   The index of a design is 10 lg of the sum of 10^(level/10) over its meshes and their first
%   three frequencies, less that of the reference: the spur gears no. 1 of NASA TM-106647 at
%   5000 rpm and 256 N·m have the index 0. Only differences count, and only those above
%   gbd.calc.noise.resolution.
%
%     level = 9.8 lg(F_all) + 37.8 lg(f*/1000 Hz) - R,      F_all = N F or, in M3, sqrt(2) F
%
%     - 9.8 = 20 x 0.49: in the tests of NASA TM-106647 the sound power followed the
%       calculated transmission error with the slopes 0.56, 0.36 and 0.55 (Figs. 12 to 14),
%       0.49 on average. The report warns that the slope belongs to that rig;
%     - 37.8 lg f: NASA CP-2052, p. 668. f* is f held within 348 and 3060 Hz, the mesh
%       frequencies the formula was derived and tested with; a sound above 20 kHz is not heard
%       and does not count (assumption of the app);
%     - F: a gear cannot follow the error at these frequencies, so the tooth force swings by
%       the error times the mesh stiffness (assumption of the app: no resonance of the gears);
%     - R, the phase between N equally spaced planets (NASA/CR-2001-210939, pp. 83, 91-92):
%       at h times the mesh frequency the meshes work together when h z_c/N is whole: R = 0.
%       When (h z_c + 1)/N or (h z_c - 1)/N is whole their sum turns the shaft no more but
%       pushes it aside with a force of N F/2 that goes round: half the power, F_all lower by
%       sqrt(2), R = 9.8 lg sqrt(2) = 1.5 dB. Two planets push along one line with the whole
%       force: R = 0. Else they cancel: R = 11 dB, what planet phasing has brought in a test
%       (Scheidler and Asnani, NASA, Inter-Noise 2016, p. 4, after Schlegel 1967). The two
%       paths of M3 are taken as independent, their powers add;
%     - tip relief: the amount fits the maximum continuous torque (transmissionError), the
%       length is the part of the path with one pair more in contact, ea - 1, above ea = 2 it is
%       ea - 2 (assumption of the app);
%     - every mesh has the same way into the housing and from there into the air, and the phase
%       between the sun and the ring meshes of a stage is left out (assumptions of the app).
%   A mesh with a transverse contact ratio below 1 or above 3 gives NaN: the course of the
%   tooth stiffness does not hold there.

REFERENCE = 49.677763;              % dB, the reference gears (NoiseCalcTest)
if ischar(M)
    op = varargin{2};
    M = gbd.calc.noise.meshes(M, varargin{1}, op.mc);
    I = gbd.calc.noise.index(M, op.cruise / op.mc);
    if nargout > 1
        D = gbd.calc.noise.index(M);
    end
    return
end
share = 1;
fit = 1;
if nargin > 1
    share = varargin{1};
end
if nargin > 2
    fit = varargin{2};
end
K = numel(M);
total = 0;
if nargout > 1
    D = struct('f', cell(1, K), 'C_a', [], 'L', [], 'c', [], 'w', [], 'H', [], 'F', [], 'R', [], 'level', []);
end
for k = 1:K
    m = M(k);
    g = m.g;
    ea = g.eps_alpha;
    if ~(isreal(ea) && ea >= 1 && ea <= 3)
        total = NaN;
        continue
    end
    w1 = 2000 * m.T1 / (g.d1 * g.b);                    % tangential line load at T1
    c = stiffness(g, share * w1);
    w = share * w1 / cos(g.alpha_t);
    C_a = m.C_a;
    fitted = [];
    if isnan(C_a)
        C_a = [];
        fitted = [fit * w1 / cos(g.alpha_t), c];
        if min(fit, share) * w1 < 100           % below 100 N/mm the stiffness follows the load
            fitted(2) = stiffness(g, fit * w1);
        end
    end
    len = m.L;
    if isnan(len)
        len = ea - 1 - (ea > 2);
    end
    [H, E] = gbd.calc.noise.transmissionError(ea, g.eps_beta, c, w, C_a, len, fitted);
    F = c * g.b * H * (w > 0);
    f = g.z1 * m.n1 / 60 * [1 2 3];
    [R, together] = phase(m.z_c, m.count);
    level = 9.8 * log10(together * F) + 37.8 * log10(min(max(f, 348), 3060) / 1000) - R;
    level(f > 20000) = -Inf;
    total = total + sum(10.^(level / 10));
    if nargout > 1
        D(k) = struct('f', f(1), 'C_a', E.C_a, 'L', len, 'c', c, 'w', w, 'H', H, 'F', F, 'R', R, 'level', level);
    end
end
I = 10 * log10(total) - REFERENCE;
end

function c = stiffness(g, w)
% The mean mesh stiffness c_ga at the line load w; without a load that of the least one.
s = gbd.calc.shared.meshStiffness(g, max(w, 1));
c = s.c_ga;
end

function [R, together] = phase(z_c, N)
% What the phase between N planets takes away at once, twice and three times the mesh
% frequency, and how many times the force of one mesh they give together at most.
R = [0 0 0];
together = sqrt(N);
if z_c > 0
    together = N;
    turn = mod((1:3) * z_c, N);
    R(turn ~= 0) = 11;
    R(turn ~= 0 & (turn == 1 | turn == N - 1)) = 9.8 * log10(sqrt(2)) * (N > 2);
end
end

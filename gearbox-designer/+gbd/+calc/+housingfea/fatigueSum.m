function [D, S] = fatigueSum(in, rows, Kf)
%FATIGUESUM How much of its fatigue life a steel part uses up over the life of the gearbox.
%   [D, S] = gbd.calc.housingfea.fatigueSum(in, rows, Kf): in the inputs of the run, each row of rows a
%   load that comes n times, [n amplitude mean] with the nominal stresses in MPa (for combined
%   stresses those of von Mises), Kf the fatigue notch factor of the place. D is the sum of n/N over
%   the rows (Miner), 1 the limit; S [MPa] for each row the fully reversed stress that is as bad.
%
%   The endurance limit is that of the shafts of the design, Se = ka ke 0.5 su, and the mean stress
%   counts as in their check (Goodman): with the margin nf_min on every stress
%     S = nf_min Kf amplitude/(1 - nf_min mean/su).
%   A stress up to Se may come without end, which is the check of the shafts. Above it the life
%   N lies on the straight line, in logarithms, from Se at 1e6 to 0.77 su at 1000 turns. The 0.77
%   is what bars of the steel 4340 with 150 ksi bore for 1000 turns; those with 200 ksi bore 0.99 su
%   (MIL-HDBK-5J, figures 2.3.1.3.8(c) and (k)), and the shafts of the app lie between them.

su = in.shaft_su;
Se = in.ka * in.ke * 0.5 * su;
S = in.nf_min * Kf * rows(:, 2) ./ max(1 - in.nf_min * rows(:, 3) / su, 0);
S(rows(:, 2) <= 0) = 0;
N = 1e3 * (0.77 * su ./ S).^(3 / log10(0.77 * su / Se));
N(S <= Se) = Inf;
D = sum(rows(:, 1) ./ N);
end

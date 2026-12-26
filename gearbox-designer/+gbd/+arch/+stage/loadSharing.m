function [N, K] = loadSharing(S)
%LOADSHARING The load sharing factor K_gamma of a planetary stage by its planet count.
%   [N, K] = gbd.arch.stage.loadSharing() gives the planet counts N = [3 4 5] and their
%   factors K: the load of the most loaded planet over the mean one.
%     4 and 5 planets: 1.15 and 1.19 (rgb_inputs), AGMA 6123-C16, Table 7, application
%       level 3, one member floating
%     3 planets: 1.05. That table gives 1.00 for three planets, which holds a floating sun
%       for a perfect one. On a three-planet stage of a helicopter gearbox the most and the
%       least loaded planet lay about 2 to 4 per cent of the mean load apart in a test
%       (T. L. Krantz, Gear Tooth Stress Measurements of Two Helicopter Planetary Stages,
%       NASA TM-105651, 1992, Table 3 and conclusion 4). The most loaded one then carries at
%       most 1.04 times the mean; 1.05 covers that and is an assumption of the app.
%   Every place that needs the table reads it here.
%   [N, K] = gbd.arch.stage.loadSharing(S) gives the factors of the design whose parameter
%   values S holds: its inputs K_gamma_3, K_gamma_4 and K_gamma_5, which start at the
%   factors above; one that S lacks (a run of an earlier version) keeps its default.

base = rgb_inputs();
[N, K] = deal(base.N_list, base.Kgam);
K(N == 3) = 1.05;
if nargin > 0
    for k = 1:numel(N)
        id = sprintf('K_gamma_%d', N(k));
        if isfield(S, id) && isscalar(S.(id)) && isfinite(S.(id))
            K(k) = S.(id);
        end
    end
end
end

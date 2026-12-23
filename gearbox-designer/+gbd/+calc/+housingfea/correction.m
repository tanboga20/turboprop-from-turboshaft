function r = correction(M, SH_min, SF_min)
%CORRECTION The crown that helps tilted meshes most, and what it leaves of their safety.
%   r = gbd.calc.housingfea.correction(M, SH_min, SF_min): M a struct array of meshes that
%   share one crown, as the sun and the ring do with the teeth of the planets, or the same
%   mesh under several loads. Fields: f, the misalignment over the face width [µm]; w, the
%   line load [N/mm]; c, the mesh stiffness c_γβ [N/(mm µm)]; KHb, the face load factor of the
%   sizing; SH and SF, the safety factors against pitting and tooth root breakage with it, NaN
%   where they are not judged. SH_min and SF_min are the ones asked for.
%   Fields of r:
%     crown   the crown at both ends of the teeth [µm]
%     K       per mesh, the face load factor from the tilt with it (gbd.calc.housingfea.crownedLoad)
%     SH, SF  per mesh, the safety factors that are left with the crown
%     score   per mesh, the smaller of SH/SH_min and SF/SF_min; 1 or more is enough. NaN
%             without safety factors
%     bare    per mesh, the score without a crown, SH0 and SF0 the safety factors
%     width   how many times wider the teeth have to be, with a crown made for them, so that
%             every mesh has a score of 1; 1 when they are wide enough, NaN above twice
%     tilt    to which share of itself the tilt has to fall for the same; 1 when it may stay
%
%   The sizing allows with K_Hβ for all deviations together. The tilt adds its own share:
%   K_Hβ + K - 1. The pitting safety goes with 1/sqrt of the factor and the root safety with
%   1/K_Fβ, which grows no faster than K_Hβ (ISO 6336-1). Wider teeth carry a smaller line
%   load and feel the same tilt angle over a longer width; the other factors count as the same.

f = abs([M.f]);
[K, r] = deal(zeros(size(f)), struct());
for k = 1:numel(M)
    K(k) = gbd.calc.housingfea.crownedLoad(f(k), M(k).w, M(k).c, 0);
end
[r.SH0, r.SF0, r.bare] = left(M, K, 1, SH_min, SF_min);
[r.crown, r.K] = best(1, 1);
[r.SH, r.SF, r.score] = left(M, r.K, 1, SH_min, SF_min);
[r.width, r.tilt] = deal(1);
if any(r.score < 1)
    r.width = NaN;
    if good(2, 1)
        r.width = halve(@(s) good(s, 1), 2, 1);
    end
    r.tilt = NaN;
    if good(1, 0)
        r.tilt = halve(@(q) good(1, q), 0, 1);
    end
end

    function [C, K] = best(s, q)
        % The crown for teeth s times as wide with q times the tilt, and the K of each mesh.
        of = @(C) arrayfun(@(k) gbd.calc.housingfea.crownedLoad(f(k) * s * q, M(k).w / s, M(k).c, C), 1:numel(M));
        top = max(f) * s * q;
        C = 0;
        if top > 0
            C = fminbnd(@(C) worst(of(C), s), 0, 3 * top, optimset('TolX', 1e-4 * top));
        end
        K = of(C);
    end

    function x = worst(K, s)
        % What the crown has to make small: how far the worst mesh is from its safety.
        [~, ~, score] = left(M, K, s, SH_min, SF_min);
        x = max(1 ./ score);
        if ~isfinite(x)
            x = max(K);
        end
    end

    function tf = good(s, q)
        [~, K] = best(s, q);
        [~, ~, score] = left(M, K, s, SH_min, SF_min);
        tf = all(score >= 1 - 1e-9 | isnan(score));
    end
end

function [SH, SF, score] = left(M, K, s, SH_min, SF_min)
% The safety factors with the face load factors K from the tilt and teeth s times as wide.
share = s * [M.KHb] ./ ([M.KHb] + K - 1);
SH = [M.SH] .* sqrt(share);
SF = [M.SF] .* share;
score = min(SH / SH_min, SF / SF_min);
score(isnan([M.SH]) | isnan([M.SF])) = NaN;
end

function x = halve(ok, yes, no)
% Where ok changes between yes, for which it is true, and no.
for k = 1:14
    x = (yes + no) / 2;
    if ok(x)
        yes = x;
    else
        no = x;
    end
end
x = yes;
end

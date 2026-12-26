function r = correction(M, SH_min, SF_min, of, crown)
%CORRECTION The crown that helps tilted meshes most, and what it leaves of their safety.
%   r = gbd.calc.housingfea.correction(M, SH_min, SF_min): M a struct array of meshes that
%   share one crown, as the sun and the ring do with the teeth of the planets, or the same
%   mesh under several loads. Fields: f, the misalignment over the face width [µm]; w, the
%   line load [N/mm]; c, the mesh stiffness c_γβ [N/(mm µm)]; KHb, the face load factor of the
%   sizing; SH and SF, the safety factors against pitting and tooth root breakage with it, NaN
%   where they are not judged; over, the load of the rating over that of f and w, K_A K_v (1 when
%   left out; the same for all meshes). SH_min and SF_min are the ones asked for; a mesh with a field least
%   that is not empty has its own [S_H S_F] there, as one with its gaps at the worst end of their ranges.
%   r = gbd.calc.housingfea.correction(M, SH_min, SF_min, of) for teeth whose crown changes the
%   tilt: a crowned tooth holds its gear less upright. of(C, s, q) returns the misalignment of
%   every mesh of M at the load of w with a crown that acts there as C [µm], with teeth s times as
%   wide and q times the tilt of the housing (gbd.calc.housingfea.planetTilt). f of M then only counts for the results without
%   a crown.
%   A fifth input is the crown to take [µm], or NaN for the best one; width and tilt are then left out.
%   Fields of r:
%     crown   the crown at both ends of the teeth [µm]
%     f       per mesh, the misalignment with it at the load of w [µm]
%     K       per mesh, the face load factor with it, from all deviations together
%             (gbd.calc.housingfea.crownedLoad); not below that of the sizing
%     SH, SF  per mesh, the safety factors that are left with the crown
%     score   per mesh, the smaller of SH/SH_min and SF/SF_min; 1 or more is enough. NaN
%             without safety factors
%     bare    per mesh, the score without a crown, SH0 and SF0 the safety factors, K0 the face load factor
%     width   how many times wider the teeth have to be, with a crown made for them, so that
%             every mesh has a score of 1; 1 when they are wide enough, NaN above twice
%     tilt    to which share of itself the tilt has to fall for the same; 1 when it may stay
%
%   The sizing allows with its K_Hβ for the deviations of making and mounting. They count as a
%   misalignment f_s of their own, the one that gives this K_Hβ on teeth without a crown (ISO 6336-1,
%   Method C): f_s = 2 (K_Hβ - 1) F_m/(b c_γβ), above K_Hβ = 2 f_s = K_Hβ² F_m/(2 b c_γβ). The tilt adds to
%   it, the worst case, less what running-in takes off (gbd.calc.housingfea.runIn), and the contact
%   follows from the sum. Adding the factors themselves would count too much where the teeth lift
%   off at one end. A crown could bring K below the K_Hβ of the sizing; this is not counted.
%   The safety factors are those of the load F_t K_A K_v K_γ, so the contact is that of this load. f_s, f
%   and w grow alike with it, the crown is ground once: at the load of w it acts as crown/over.
%   The pitting safety goes with 1/sqrt of the factor and the root safety with 1/K_Fβ, which
%   grows no faster than K_Hβ (ISO 6336-1). Teeth of planets may be rated with a larger K_Hβ than making and mounting
%   give: KHb_made of M is then the factor of these alone, and f_s comes from it (gbd.calc.housingfea.ownTilt). Wider teeth carry a smaller line load and feel the
%   same tilt angle over a longer width; f_s in µm and the other factors count as the same.

if nargin < 4
    of = @(C, s, q) abs([M.f]) * s * q; %#ok<INUSD>
end
if ~isfield(M, 'over')
    [M.over] = deal(1);
end
if ~isfield(M, 'KHb_made')
    [M.KHb_made] = deal(NaN);
end
over = M(1).over;
f = abs([M.f]);
[K, r] = deal(zeros(size(f)), struct());
for k = 1:numel(M)
    K(k) = whole(k, f(k), 1, 0);
end
[SH_min, SF_min] = gbd.calc.housingfea.leastOf(M, SH_min, SF_min);
[r.SH0, r.SF0, r.bare] = left(M, K, 1, SH_min, SF_min);
r.K0 = K;
if nargin > 4 && isfinite(crown)
    r.crown = crown;
    [r.K, r.f] = factors(crown, 1, 1);
else
    [r.crown, r.K, r.f] = best(1, 1);
end
[r.SH, r.SF, r.score] = left(M, r.K, 1, SH_min, SF_min);
[r.width, r.tilt] = deal(1);
if any(r.score < 1) && nargin < 5
    r.width = NaN;
    if good(2, 1)
        r.width = halve(@(s) good(s, 1), 2, 1);
    end
    r.tilt = NaN;
    if good(1, 0)
        r.tilt = halve(@(q) good(1, q), 0, 1);
    end
end

    function [K, raw] = whole(k, f, s, C)
        % The face load factor of mesh k, its teeth s times as wide, from the misalignment f and that
        % of the sizing; raw is what the contact alone gives, which a crown can bring lower.
        own = gbd.calc.housingfea.ownTilt(M(k).KHb, M(k).w, M(k).c, M(k).KHb_made);
        F = own + gbd.calc.housingfea.runIn(f, own, over);
        raw = gbd.calc.housingfea.crownedLoad(F, M(k).w / s, M(k).c, C / over);
        K = max(raw, M(k).KHb);
    end

    function [C, K, f] = best(s, q)
        % The crown for teeth s times as wide with q times the tilt, and the K and f of each mesh.
        top = over * max(of(0, s, q));
        top = max([top, over * of(top / over, s, q)]);   % a crown can let the float tilt more
        C = 0;
        if top > 0
            C = fminbnd(@(C) worst(C, s, q), 0, 3 * top, optimset('TolX', max(0.02, 1e-3 * top)));
        end
        [K, f] = factors(C, s, q);
    end

    function [K, f, raw] = factors(C, s, q)
        f = abs(of(C / over, s, q));
        [K, raw] = arrayfun(@(k) whole(k, f(k), s, C), 1:numel(M));
    end

    function x = worst(C, s, q)
        % What the crown has to make small: how far the worst mesh is from its safety, and where
        % all are as good as the sizing the load factor itself.
        [K, ~, raw] = factors(C, s, q);
        [~, ~, score] = left(M, K, s, SH_min, SF_min);
        x = max(1 ./ score);
        if ~isfinite(x)
            x = max(K);
        end
        x = x + 1e-3 * max(raw);
    end

    function tf = good(s, q)
        [~, K] = best(s, q);
        [~, ~, score] = left(M, K, s, SH_min, SF_min);
        tf = all(score >= 1 - 1e-9 | isnan(score));
    end
end

function [SH, SF, score] = left(M, K, s, SH_min, SF_min)
% The safety factors with the face load factors K and teeth s times as wide.
share = s * [M.KHb] ./ K;
SH = [M.SH] .* sqrt(share);
SF = [M.SF] .* share;
score = min(SH ./ SH_min, SF ./ SF_min);
score(isnan([M.SH]) | isnan([M.SF])) = NaN;
end

function x = halve(ok, yes, no)
% Where ok changes between yes, for which it is true, and no.
for k = 1:9
    x = (yes + no) / 2;
    if ok(x)
        yes = x;
    else
        no = x;
    end
end
x = yes;
end

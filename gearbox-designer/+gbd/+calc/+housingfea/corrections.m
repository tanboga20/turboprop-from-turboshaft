function T = corrections(H, A, SH_min, SF_min, crown, W)
%CORRECTIONS What corrections of the teeth make of the tilt of each mesh.
%   T = gbd.calc.housingfea.corrections(H, A, SH_min, SF_min, crown):
%   Per mesh what a correction of its teeth does (gbd.calc.housingfea.correction): planets,
%   whether it is one of the planets of a carrier, whose teeth have one crown for all of them;
%   worst, the number of the worst mesh of that crown; crown, K with it, the safety factors SH and
%   SF that are left with it (for a mesh of two shafts without it, which a helix correction then
%   makes good) and their score; for the group width and tilt. A crown that is given [µm] is taken for the planets
%   as it is. real, the K the teeth run with: with the crown for the planets, for the mesh of two shafts with what the
%   design gives it: its corrected helix (H.meshes.helix), which is in the tilt already, and its crown
%   (H.meshes.crown), which then stands in place of the best one. allowed, the K that uses up what the rating has over the safety factors asked
%   for, with the pitting safety as 1/sqrt(K) and the root safety as 1/K; without safety factors that of the sizing.
%   slope [mrad], the misalignment over the face width.
%   T = gbd.calc.housingfea.corrections(H, A, SH_min, SF_min, crown, W) with W of gbd.calc.housingfea.worstGaps: the
%   crown is then also made for the gaps of the bearings at the worst ends of their ranges, where the teeth need the
%   safety factors of the table for that state (teeth_tilted, W) and no more. SH_w, SF_w, the ones left there, real_w
%   and allowed_w as real and allowed; NaN without W. A mesh of two shafts whose helix is not corrected yet counts
%   there with what the gaps add to the middle alone: the correction takes the rest away.

T = struct('planets', {}, 'worst', {}, 'crown', {}, 'K', {}, 'SH', {}, 'SF', {}, 'score', {}, 'width', {}, 'tilt', {}, ...
    'real', {}, 'allowed', {}, 'slope', {}, 'bare', {}, 'SH_w', {}, 'SF_w', {}, 'real_w', {}, 'allowed_w', {});
if nargin < 6
    W = [];
end
M = rmfield(H.meshes, setdiff(fieldnames(H.meshes), {'w', 'c', 'KHb', 'KHb_made', 'SH', 'SF'}));
for k = 1:numel(M)
    [M(k).f, M(k).over, M(k).least] = deal(A.f_um(k), H.over, []);
end
least = gbd.audit.limit('teeth_tilted', 'W') * [1 1];
planets = ~isfinite([H.meshes.dir]);
allowed = gbd.calc.housingfea.allowedK([M.KHb], [M.SH], [M.SF], SH_min, SF_min);
allowed_w = gbd.calc.housingfea.allowedK([M.KHb], [M.SH], [M.SF], least(1), least(2));
for k = 1:numel(M)
    group = k;
    if planets(k)
        group = find(planets & strcmp({H.meshes.a}, H.meshes(k).a));
    end
    if planets(k) && ~isempty(A.X) && any(A.on == k)
        group = A.on;                                % in the order of the balance: the sun first
        N = M(group);
        X = A.X;
        if ~isempty(W)
            X = [X, W.X];
            for i = 1:numel(W.X)
                N = [N, worstOf(M(group), W.f(i, :))]; %#ok<AGROW>
            end
        end
        of = @(C, s, q) gbd.calc.housingfea.planetTilt(X, C, s, q);
    else
        N = M(group);
        if ~isempty(W)
            f = W.f_um(:, group);
            if ~planets(k) && ~(isfield(H.meshes, 'crown') && H.meshes(k).crown > 0)
                f = f - A.f_um(k);
            end
            N = [N, worstOf(M(group), f(1, :)), worstOf(M(group), f(2, :))]; %#ok<AGROW>
        end
        of = @(C, s, q) abs([N.f]) * s * q; %#ok<INUSD>
    end
    r = gbd.calc.housingfea.correction(N, SH_min, SF_min, of);
    if planets(k) && isfinite(crown)
        g = gbd.calc.housingfea.correction(N, SH_min, SF_min, of, crown);
        for x = {'crown', 'f', 'K', 'SH', 'SF', 'score'}
            r.(x{1}) = g.(x{1});
        end
    end
    ground = ~planets(k) && isfield(H.meshes, 'crown') && H.meshes(k).crown > 0;
    if ground
        g = gbd.calc.housingfea.correction(N, SH_min, SF_min, of, H.meshes(k).crown);
        for x = {'crown', 'f', 'K', 'SH', 'SF', 'score'}
            r.(x{1}) = g.(x{1});
        end
    end
    own = find(group == k);
    others = own + numel(group):numel(group):numel(N);        % the same mesh with its gaps at the ends
    need = r.score(1:numel(group));
    if all(isnan(need))
        need = -r.K(1:numel(group));
    end
    [~, worst] = min(need);
    if planets(k) || ground
        [SH, SF, score, real] = deal(r.SH(own), r.SF(own), r.score(own), r.K(own));
    else
        [SH, SF, score, real] = deal(r.SH0(1), r.SF0(1), min(M(k).SH / SH_min, M(k).SF / SF_min), r.K0(1));
    end
    [SH_w, SF_w, real_w] = deal(NaN);
    if ~isempty(others)
        [SH_w, SF_w, real_w] = deal(min(r.SH(others)), min(r.SF(others)), max(r.K(others)));
    end
    T(k) = struct('planets', planets(k), 'worst', group(worst), 'crown', r.crown, 'K', r.K(own), 'SH', SH, ...
        'SF', SF, 'score', score, 'width', r.width, 'tilt', r.tilt, 'real', real, 'allowed', allowed(k), ...
        'slope', abs(A.f_um(k)) / H.meshes(k).width, 'bare', min(r.bare(1:numel(group))), ...
        'SH_w', SH_w, 'SF_w', SF_w, 'real_w', real_w, 'allowed_w', allowed_w(k));
end

    function m = worstOf(m, f)
        % The meshes m with the misalignments f of the worst gaps and what is asked of them there.
        f = num2cell(f);
        [m.f] = f{:};
        [m.least] = deal(least);
    end
end

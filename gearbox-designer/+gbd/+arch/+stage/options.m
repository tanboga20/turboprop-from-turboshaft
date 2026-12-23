function V = options(t, T, n, in, K, n_lo)
%OPTIONS The modules and face widths a stage passes with, each with its strength and mass.
%   V = gbd.arch.stage.options(t, T, n, in)
%   V = gbd.arch.stage.options(t, T, n, in, K)
%   V = gbd.arch.stage.options(t, T, n, in, K, n_lo)
%
%   t, T, n and n_lo are the tooth set, the torque [N·m] and the speeds [rpm] of the stage as
%   gbd.arch.stage.variant takes them (the handle points of an architecture gives them), in
%   the legacy-form inputs and K the face load factor K_Hbeta it is rated with (NaN or left
%   out: that of in). Every module of in.modules is tried with every width ratio of
%   gbd.arch.stage.widths: no window of modules, as a high K_Hbeta or a goal other than the
%   mass can ask for a module far above the smallest one.
%   V is a 1xm struct array of those that pass every criterion of the search, by ascending
%   width ratio, then module, with the fields
%     mn, psi, KHb   the variant (gbd.arch.stage.only)
%     s      the sized stage (gbd.arch.stage.variant)
%     S_H, S_F   the smallest contact and root safety of its meshes at the rated torque
%     mass   the mass of its gears [kg] (legacy rgb_mass: pinion and gear, or sun, planets,
%            ring and carrier)
%   and 1x0 when none passes. gbd.goal.bounds bounds many stages at once with
%   the same relations; this function gives the stages themselves.

if nargin < 5 || isempty(K)
    K = NaN;
end
if nargin < 6
    n_lo = n;
end
found = {};
for psi = gbd.arch.stage.widths()
    for m = in.modules
        v = struct('mn', m, 'psi', psi, 'KHb', K);
        s = gbd.arch.stage.variant(t, T, n, in, v, n_lo);
        if isempty(s)
            continue
        end
        if isnan(K)
            v.KHb = in.f.KHb;
        end
        if isfield(t, 'zs')
            [S_H, S_F] = deal(min(s.r_sp.S_H, s.r_pr.S_H), ...
                min([s.r_sp.S_F1, s.r_sp.S_F2, s.r_pr.S_F1, s.r_pr.S_F2]));
            mass = rgb_mass('sun', in, s.ds, s.b) + t.N * s.m_planet + rgb_mass('ring', in, s.dr, s.m, s.b) ...
                + rgb_mass('carrier', in, s.ds, s.dp, s.brg.d_pin, t.N, s.b);
        else
            [S_H, S_F] = deal(s.r.S_H, min(s.r.S_F1, s.r.S_F2));
            mass = rgb_mass('pinion', in, s.g.d1, s.b) + rgb_mass('gear2', in, s.g.d2, s.b);
        end
        found{end + 1} = struct('mn', v.mn, 'psi', v.psi, 'KHb', v.KHb, 's', s, 'S_H', S_H, 'S_F', S_F, ...
            'mass', mass); %#ok<AGROW>
    end
end
V = reshape(struct('mn', {}, 'psi', {}, 'KHb', {}, 's', {}, 'S_H', {}, 'S_F', {}, 'mass', {}), 1, 0);
if ~isempty(found)
    V = [found{:}];
end
end

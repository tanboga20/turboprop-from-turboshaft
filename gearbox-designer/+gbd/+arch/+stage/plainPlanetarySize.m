function [s, why] = plainPlanetarySize(set, Ts, ns, in, n_lo)
%PLAINPLANETARYSIZE Smallest module a planetary stage with plain planet bearings passes with.
%   s = gbd.arch.stage.plainPlanetarySize(set, Ts, ns, in)
%   s = gbd.arch.stage.plainPlanetarySize(set, Ts, ns, in, n_lo)
%   [s, why] = gbd.arch.stage.plainPlanetarySize(...)
%
%   The inputs are those of gbd.arch.stage.planetarySize, and so are the modules tried
%   (in.modules), the post gap rule and the gears (gbd.arch.stage.planetStage); only
%   the planet bearing is a plain journal bearing (gbd.arch.stage.plainPlanet with the oil,
%   clearance and limits of gbd.arch.stage.plainOptions) in place of the rollers.
%   Bearing: its diameter D is 1, 0.9, 0.8, 0.7 or 0.6 times the largest bore the rim
%   leaves (planet_bearing's D_or), its width in.brg_Lw_ratio b, the share the rollers
%   take. Of the diameters that pass, the one with the least friction loss is taken.
%   Load, as planet_bearing: the tangential forces of the two meshes of the most heavily
%   loaded planet (K_gamma included) and, perpendicular to them, the centrifugal load of
%   the planet. The planet's mass is its steel ring from the pitch circle to the bore D
%   (the lining as steel) without rollers; the pin belongs to the carrier and does not load
%   the film.
%   Transient load: in.K_over times the gear load. Its film is checked from the running
%   speed, where it is mostly the thinnest, to the overspeed in.overspeed with its
%   centrifugal load: at both ends and just above every step of the film limit between them
%   (gbd.arch.stage.plainStates); the state nearest its limit decides. The mean pressure is
%   checked with the overspeed, the largest load. The outlet temperature is checked at the
%   rated load only.
%   Lower speeds: n_lo [rpm], ns by default, is the lowest speed of the sun of a stage sized
%   once for several speeds, ns being the highest (the second stage of M2:
%   gbd.arch.stage.sizingPoint). A slower bearing has a thinner film, so the film is then
%   checked at the torque Ts from n_lo on too, at the rated and at the transient load.
%   No life is computed; the wear of starts and stops is not covered.
%
%   s is the planetStage output with m_planet, brg and bearing_ok of the plain bearing;
%   [] when no module passes. s.brg has the fields
%     kind          'plain'
%     D_or, d_pin   bore of the planet and pin diameter, both D: they differ by the
%                   clearance psi D                                        [mm]
%     L_w           width                                                  [mm]
%     F_gear, F_c, P100   gear load, centrifugal load, their resultant     [N]
%     plain         the gbd.arch.stage.plainPlanet output
%   and none of a roller bearing (rollers, C, C0, L10, s0).
%   why is [] when a module passes; otherwise a struct with cause and reading as
%   planetarySize gives them. cause is 'gap', 'gears' or, when the gears pass at some
%   module but the bearing at none, what its governing check is about at the module and
%   diameter where it comes nearest to passing: 'film', 'pressure' or 'temperature'. why
%   then has a third field, only: for each of these three the reading of the bearing that
%   fails on nothing else and comes nearest to passing, [] when there is none. The limit
%   that stands alone in the way of a set is not always the one nearest to passing: a
%   smaller pressure needs a larger bearing, which runs hotter. A bearing beyond the range
%   of the input of its limit (p_plain_MPa, T_oil_out_C) does not count: no entry admits it.

SHARES = [0.6 0.7 0.8 0.9 1];     % of the largest bore: assumption of the app, a search grid
if nargin < 5
    n_lo = ns;
end
kg = in.Kgam(in.N_list == set.N);
s = [];
[why, gears, bearing] = deal([]);
opt = gbd.arch.stage.plainOptions(in);
only = struct('film', [], 'pressure', [], 'temperature', []);
if nargout > 1
    top = limitsOfInputs();
end
life = gbd.arch.stage.planetLife(set.zs, set.zp, set.zr, set.N, ns, in);
for m = in.modules
    if m * set.gap < in.post_gap_min
        continue
    end
    b = ceil(in.psi2 * min(set.zs * m, set.zp * m));
    t = gbd.arch.stage.planetStage(set.zs, set.zp, set.zr, set.N, m, b, Ts, ns, in, life);
    if ~t.gears_ok
        if nargout > 1
            gears = nearer(gears, 'gears', gearRows(t, in));
        end
        continue
    end
    bore = t.brg.D_or;
    B = in.brg_Lw_ratio * b;
    F_gear = 2 * 2000 * Ts / set.N * kg / t.ds;
    w = 2 * pi * t.n_c / 60;
    best = [];
    for D = SHARES * bore
        mass = in.rho_steel * pi / 4 * (t.dp^2 - D^2) * b;
        F_c = mass * (t.ds + t.dp) / 2 / 1000 * w^2;
        F = hypot(F_gear, F_c);
        opt = gbd.arch.stage.plainStates(opt, F_gear, F_c, t.n_p_rel, D, in, n_lo / ns);
        % the mean pressure costs nothing: where it fails, the film is computed only if the
        % bearing could still come nearer to passing than those before it
        room = opt.p_lim_MPa * D * B / max([F, opt.F_st]);
        if room < 1 && (nargout < 2 || ~isempty(bearing) && room <= bearing.reading.margin ...
                && opt.p_lim_MPa / room > top.pressure)
            continue
        end
        if nargout < 2
            % no reading is asked for: only a smaller loss than the best so far is of use.
            % The loss grows with the diameter, so the smallest one comes first
            opt.P_top_W = Inf;
            if ~isempty(best)
                opt.P_top_W = best.plain.P_f_W;
            end
        end
        p = gbd.arch.stage.plainPlanet(D, B, F, t.n_p_rel, opt);
        if p.ok && (isempty(best) || p.P_f_W < best.plain.P_f_W)
            best = struct('kind', 'plain', 'D_or', D, 'd_pin', D, 'L_w', B, ...
                'F_gear', F_gear, 'F_c', F_c, 'P100', F, 'plain', p);
            m_planet = mass;
        elseif ~p.ok && nargout > 1
            bearing = nearer(bearing, p.cause, p.checks);
            only = alone(only, p.checks, top);
        end
    end
    if ~isempty(best)
        s = t;
        s.m_planet = m_planet;
        s.brg = best;
        s.bearing_ok = true;
        why = [];
        return
    end
end
if nargout > 1
    if ~isempty(bearing)
        why = bearing;
        why.only = only;
    elseif ~isempty(gears)
        why = gears;
    else
        why = struct('cause', 'gap', 'reading', gbd.arch.select.reading( ...
            {'g_post', max(in.modules) * set.gap, '>=', in.post_gap_min, 'mm'}));
    end
end
end

function why = nearer(why, cause, rows)
% Of why and the governing check of rows, the one nearer to passing, with its cause.
r = gbd.arch.select.reading(rows);
if isempty(why) || r.margin > why.reading.margin
    why = struct('cause', cause, 'reading', r);
end
end

function top = limitsOfInputs()
% The largest pressure [MPa] and outlet temperature [°C] the inputs of the limits take.
persistent kept
if isempty(kept)
    defs = gbd.params.definitions();
    hi = @(id) defs(strcmp({defs.id}, id)).hi;
    kept = struct('film', Inf, 'pressure', hi('p_plain_MPa'), 'temperature', hi('T_oil_out_C'));
end
top = kept;
end

function only = alone(only, rows, top)
% only with the bearing of the checks rows, when all it fails on is about one thing (the
% film, the pressure or the temperature) and its values are within the range top of the
% input of that limit; the reading nearest to passing is kept.
fails = false(size(rows, 1), 1);
for k = 1:numel(fails)
    if strcmp(rows{k, 3}, '>=')
        fails(k) = ~(rows{k, 2} >= rows{k, 4});
    else
        fails(k) = ~(rows{k, 2} <= rows{k, 4});
    end
end
about = repmat({'film'}, size(rows, 1), 1);
about(startsWith(rows(:, 1), 'p_m')) = {'pressure'};
about(strcmp(rows(:, 1), 'T_ex')) = {'temperature'};
c = unique(about(fails));
if ~isscalar(c) || any(isnan([rows{fails, 2}])) ...
        || ~strcmp(c{1}, 'film') && any([rows{fails, 2}] > top.(c{1}))
    return
end
r = gbd.arch.select.reading(rows(fails, :));
if isempty(only.(c{1})) || r.margin > only.(c{1}).margin
    only.(c{1}) = r;
end
end

function rows = gearRows(s, in)
% The rating checks of both meshes of the stage s, rated and static, as the stage entry
% names them (gbd.arch.entries.planetaryStage).
rows = cell(0, 5);
mesh = {'sp', s.r_sp, s.rs_sp; 'pr', s.r_pr, s.rs_pr};
for j = 1:2
    [k, r, rs] = mesh{j, :};
    rows = [rows; {    %#ok<AGROW>
        ['S_H,' k],          r.S_H,    '>=', in.SH_min, '–'
        ['S_F,1,' k],        r.S_F1,   '>=', in.SF_min, '–'
        ['S_F,2,' k],        r.S_F2,   '>=', in.SF_min, '–'
        ['S_H,' k ',st'],    rs.S_H,   '>=', in.SH_min, '–'
        ['S_F,1,' k ',st'],  rs.S_F1,  '>=', in.SF_min, '–'
        ['S_F,2,' k ',st'],  rs.S_F2,  '>=', in.SF_min, '–'}];
end
end

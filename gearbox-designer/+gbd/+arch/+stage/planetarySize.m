function [s, why] = planetarySize(set, Ts, ns, in, n_lo)
%PLANETARYSIZE Smallest module a planetary stage passes with.
%   s = gbd.arch.stage.planetarySize(set, Ts, ns, in)
%   s = gbd.arch.stage.planetarySize(set, Ts, ns, in, n_lo)
%   [s, why] = gbd.arch.stage.planetarySize(...)
%
%   set is a tooth-count set of the stage (gbd.arch.stage.planetarySets, or any struct
%   with zs, zp, zr, N and gap), Ts [N·m] and ns [rpm] the torque and speed of its sun
%   and in the sizing inputs (gbd.arch.baseInputs; in.N_list must hold set.N). The
%   stage (sun input, fixed ring, carrier output) is sized with the face width
%   ceil(psi2 min(d_s, d_p)): the first module
%   of in.modules that leaves post_gap_min between the planets and at which the gears (rated
%   and static) and the planet bearing pass. The gears are rated by gbd.arch.stage.planetStage,
%   over the mission when one is given; without one the whole life runs at the full torque.
%   With in.roller (gbd.arch.baseInputs) the roller bearing also has to reach the life asked for
%   with the tilt of its pin, its clearance and the hot oil (gbd.arch.stage.rollerLife, ISO
%   16281); where it does not, the next modules are tried in the same way.
%   Plain planet bearings (gbd.arch.stage.isPlain(in)) are sized by
%   gbd.arch.stage.plainPlanetarySize instead, whose s and why are then returned; only
%   that reads n_lo [rpm], the lowest speed of the sun of a stage sized once for several
%   speeds (ns by default).
%   s is the gbd.arch.stage.planetStage output; [] when no module passes. Many stages at once:
%   gbd.arch.stage.planetarySizes.
%   why is [] when a module passes; otherwise it says why none does, for the message of
%   a run without a valid design (gbd.arch.select.causes): a struct with cause, the first of
%   these that holds, and reading, the best value of it reached (gbd.arch.select.reading,
%   the names of the stage and bearing entries):
%     gap    no module leaves post_gap_min: the post gap g_post of the largest module
%     gears  the gears pass at no module the post gap allows: the rating check nearest
%            to its minimum (S_H and S_F of both meshes, rated and static) at the module
%            where it comes nearest
%     L10    the gears pass at some module, the planet bearing at none: of its mission
%     s0     life L_10,mis, its life L_nm with tilt, clearance and oil and its static safety
%            s_0, the one furthest below its limit at the module where the bearing comes
%            nearest; cause names that one (L10 for either life)

if gbd.arch.stage.isPlain(in)
    if nargin < 5
        n_lo = ns;
    end
    if nargout > 1
        [s, why] = gbd.arch.stage.plainPlanetarySize(set, Ts, ns, in, n_lo);
    else
        s = gbd.arch.stage.plainPlanetarySize(set, Ts, ns, in, n_lo);
    end
    return
end
[s, ~, seen, margin] = gbd.arch.stage.planetarySizes(set, Ts, ns, in);
s = s{1};
why = [];
if isempty(s) && nargout > 1
    why = cause(set, Ts, ns, in, seen, margin);
end
end

function s = rated(t, m, Ts, ns, in, life)
b = ceil(in.psi2 * min(t.zs * m, t.zp * m));
s = gbd.arch.stage.planetStage(t.zs, t.zp, t.zr, t.N, m, b, Ts, ns, in, life);
end

function why = cause(t, Ts, ns, in, seen, margin)
% Why no module of the list passes the stage of set t (planetarySize, output why). seen has the stages
% that the search has rated already, one place for each module, and margin what the formulas of the search
% say about its gears (gbd.arch.stage.planetarySizes). Of the modules whose gears surely fail, only those
% that can come nearest to passing are rated in full, and only when no module has gears that hold.
SURE = 1e-6;
[gears, bearing, stages, life, late] = deal({}, {}, {}, [], []);
for k = 1:numel(in.modules)
    m = in.modules(k);
    if m * t.gap < in.post_gap_min
        continue
    end
    if isempty(seen{k}) && margin(k) < 1 - SURE
        late(end + 1) = k; %#ok<AGROW>
        continue
    end
    s = stage(k);
    if s.gears_ok
        rows = {
            'L_10,mis',  s.brg.L10_mission,  '>=', gbd.arch.stage.leastL10(in), 'h'
            's_0',       s.brg.s0,           '>=', in.s0_min,  '–'};
        [bearing{end + 1}, stages{end + 1}] = deal(rows, s); %#ok<AGROW>
    else
        gears{end + 1} = {k, gbd.arch.select.reading(gearRows(s, in))}; %#ok<AGROW>
    end
end
if isempty(bearing)
    near = max([margin(late), cellfun(@(g) g{2}.margin, gears)]);
    for k = late(margin(late) > near * (1 - SURE))
        gears{end + 1} = {k, gbd.arch.select.reading(gearRows(stage(k), in))}; %#ok<AGROW>
    end
end
if ~isempty(bearing)
    r = bestBearing(bearing, stages, t, in);
    c = 's0';
    if any(strcmp(r.name, {'L_10,mis', 'L_nm'}))
        c = 'L10';
    end
    why = struct('cause', c, 'reading', r);
elseif ~isempty(gears)
    why = struct('cause', 'gears', 'reading', best(gears));
else
    why = struct('cause', 'gap', 'reading', gbd.arch.select.reading( ...
        {'g_post', max(in.modules) * t.gap, '>=', in.post_gap_min, 'mm'}));
end

    function s = stage(k)
        s = seen{k};
        if isempty(s)
            if isempty(life)
                life = gbd.arch.stage.planetLife(t.zs, t.zp, t.zr, t.N, ns, in);
            end
            s = rated(t, in.modules(k), Ts, ns, in, life);
        end
    end
end

function r = bestBearing(rows, stages, t, in)
% Of the modules whose teeth hold, the reading nearest to passing: rows has the checks of the planet bearing
% of each, stages its stage. The life L_nm takes the most time and can only lower a reading, so it is
% calculated for the best one until that has it.
R = cellfun(@gbd.arch.select.reading, rows);
whole = repmat(~isfield(in, 'roller'), size(R));
[~, k] = max([R.margin]);
while ~whole(k)
    s = stages{k};
    if ~isfield(s.brg, 'L_nm')
        s = gbd.arch.stage.rollerLife(s, t, in);
    end
    R(k) = gbd.arch.select.reading([rows{k}; {'L_nm', s.brg.L_nm, '>=', in.L10_req, 'h'}]);
    whole(k) = true;
    [~, k] = max([R.margin]);
end
r = R(k);
end

function r = best(G)
% Of the readings of the gears, each {place of its module, reading}, the one nearest to passing: of equal
% ones that of the smallest module.
G = vertcat(G{:});
[~, order] = sort([G{:, 1}]);
R = [G{order, 2}];
[~, k] = max([R.margin]);
r = R(k);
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

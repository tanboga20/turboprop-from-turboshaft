function [s, why] = planetarySize(set, Ts, ns, in, n_lo)
%PLANETARYSIZE Smallest module a planetary stage passes with.
%   s = gbd.arch.stage.planetarySize(set, Ts, ns, in)
%   s = gbd.arch.stage.planetarySize(set, Ts, ns, in, n_lo)
%   [s, why] = gbd.arch.stage.planetarySize(...)
%
%   set is a tooth-count set of the stage (gbd.arch.stage.planetarySets, or any struct
%   with zs, zp, zr, N and gap), Ts [N·m] and ns [rpm] the torque and speed of its sun
%   and in the legacy-form inputs (gbd.arch.baseInputs; in.N_list must hold set.N). The
%   stage (sun input, fixed ring, carrier output) is sized by legacy size_stage2, which
%   takes the sun torque T_PT u1 and speed n_PT/u1 from a first-stage ratio u1: here on
%   the set with u1 = 1 and on a copy of in with T_PT = Ts and n_PT = ns. It returns the
%   first module of in.modules that leaves post_gap_min between the planets and at which
%   the gears (rated and static) and the planet bearing pass.
%   Plain planet bearings (gbd.arch.stage.isPlain(in)) are sized by
%   gbd.arch.stage.plainPlanetarySize instead, whose s and why are then returned; only
%   that reads n_lo [rpm], the lowest speed of the sun of a stage sized once for several
%   speeds (ns by default).
%   s is the size_stage2 output (legacy planet_stage); [] when no module passes.
%   why is [] when a module passes; otherwise it says why none does, for the message of
%   a run without a valid design (gbd.arch.select.causes), the modules tried again as
%   size_stage2 tries them (size_stage2.m:20-29): a struct with cause, the first of
%   these that holds, and reading, the best value of it reached (gbd.arch.select.reading,
%   the names of the stage and bearing entries):
%     gap    no module leaves post_gap_min: the post gap g_post of the largest module
%     gears  the gears pass at no module the post gap allows: the rating check nearest
%            to its minimum (S_H and S_F of both meshes, rated and static) at the module
%            where it comes nearest
%     L10    the gears pass at some module, the planet bearing at none: of its mission
%     s0     life L_10,mis and its static safety s_0, the one nearer to its limit at the
%            module where the bearing comes nearest; cause names that one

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
t = set;
t.u1 = 1;
in.T_PT = Ts;
in.n_PT = ns;
s = size_stage2(t, in);
why = [];
if isempty(s) && nargout > 1
    why = cause(t, Ts, ns, in);
end
end

function why = cause(t, Ts, ns, in)
% Why no module of the list passes the stage of set t (planetarySize, output why).
[gears, bearing] = deal({});
for m = in.modules
    if m * t.gap < in.post_gap_min
        continue
    end
    b = ceil(in.psi2 * min(t.zs * m, t.zp * m));
    s = planet_stage(t.zs, t.zp, t.zr, t.N, m, b, Ts, ns, in);
    if s.gears_ok
        bearing{end + 1} = gbd.arch.select.reading({ %#ok<AGROW>
            'L_10,mis',  s.brg.L10_mission,  '>=', in.L10_req, 'h'
            's_0',       s.brg.s0,           '>=', in.s0_min,  '–'});
    else
        gears{end + 1} = gbd.arch.select.reading(gearRows(s, in)); %#ok<AGROW>
    end
end
if ~isempty(bearing)
    r = best(bearing);
    c = 's0';
    if strcmp(r.name, 'L_10,mis')
        c = 'L10';
    end
    why = struct('cause', c, 'reading', r);
elseif ~isempty(gears)
    why = struct('cause', 'gears', 'reading', best(gears));
else
    why = struct('cause', 'gap', 'reading', gbd.arch.select.reading( ...
        {'g_post', max(in.modules) * t.gap, '>=', in.post_gap_min, 'mm'}));
end
end

function r = best(R)
% Of the readings R, one per module, the one nearest to passing.
R = [R{:}];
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

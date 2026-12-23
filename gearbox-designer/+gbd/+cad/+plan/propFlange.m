function F = propFlange(params, d_o, load)
%PROPFLANGE The propeller flange of the shaft: the bolts and dowels that join the propeller.
%   F = gbd.cad.plan.propFlange(params, d_o, load): params the inputs of the run (res.params),
%   d_o [mm] the outer diameter of the propeller shaft, load what the flange passes at the
%   limit load: T [N m] the torque, M [N m] the bending moment (gyroscopic moment and weight),
%   F [N] the thrust, and sy [MPa] the yield strength of the shaft steel. Left out, the flange
%   has the pattern of its propeller and nothing is checked.
%
%   The propeller is the entry of the propeller library with the diameter, mass and blade
%   count of the inputs. data/cad/propeller_flanges.csv holds the bolt circles that the type
%   certificates publish. The holes have the diameter of the bolts: the clearance is a matter
%   of the maker's installation drawing. Where no pattern is published, the app sizes one of
%   its own, and the propeller has to be made for it: the lightest flange of the threads M12 to
%   M24, class 10.9, with 8, 12 or 16 bolts that pass the checks of the bolt page
%   (gbd.calc.bolt.compute, mode 'axial'). Dowels as thick as the bolts stand midway between
%   them. The bolts are at least four diameters apart, so that one diameter of steel is left
%   between a bolt and a dowel (assumption of the app).
%
%   The dowels alone carry the torque. Friction between the faces helps, but it hangs on how
%   the propeller is tightened, which its maker prescribes, so it is not counted. Shear of a
%   dowel: 2 T/(D_c n) over its section, at most that of the shaft steel with the yield safety
%   1.5, as the shaft-hub page takes it for spline teeth. A hardened dowel is stronger than
%   that. All dowels count as equally loaded in a published pattern. In one of the app only the
%   share rule('prop_dowel_share') of them counts, as no pattern is drilled without error.
%   The flange is a plate held by the shaft. The most loaded bolt bends the sector of it that
%   belongs to this bolt, at the shaft as wide as the round over the number of bolts: t =
%   sqrt(6 F_A (D_c - d_o)/2 / (pi d_o/n sy/1.5)). The neighbours help in fact, so this is on
%   the safe side.
%   Fields of F, lengths in mm:
%     state      'known', 'own' (sized here), 'unknown' (no pattern and no load given), 'tight'
%                (the bolts of the pattern do not fit round this shaft: they need a bolt
%                diameter between their circle and the shaft) or 'weak' (the published dowels do
%                not carry the torque, or no pattern of the app does)
%     propeller, model, flange   its id in the library, its model and the letter of its flange
%     n, d_bolt, circle, dowels, d_dowel   the pattern; NaN when it is not known
%     class      the property class of the bolts, '' for those of a published pattern
%     thread     'M16', '' for a published pattern
%     tau, tau_all, dowels_needed   the shear of a dowel [MPa], the allowed one, and how many
%                dowels of this size it takes; NaN without a load
%     t          the thickness of the flange: rule('flange_t'), or what its bending asks for
%     d          the diameter of the flange: rule('flange_d_ratio') d_o, or as much as leaves
%                1.5 bolt diameters between a bolt and the edge (NASA RP-1228, as the joint of
%                the housing)
%     holes      rows [x y d] of the bolts, 0x3 without holes
%     dowel_holes   the same of the dowels; 0x3 for a published pattern, whose dowel places are
%                not published
%     gap        how far the flange stands ahead of the housing: rule('flange_gap'), or as much
%                as the bolts need to be put in from behind, the flange and
%                rule('prop_bolt_reach') bolt diameters for thread and head
%     source_tr, source_en
%     text_tr, text_en   what the flange has and what it lacks

if nargin < 3
    load = [];
end
F = struct('state', 'unknown', 'propeller', '', 'model', '', 'flange', '', 'n', NaN, 'd_bolt', NaN, ...
    'circle', NaN, 'dowels', NaN, 'd_dowel', NaN, 'class', '', 'thread', '', 'tau', NaN, 'tau_all', NaN, ...
    'dowels_needed', NaN, 't', gbd.cad.rule('flange_t'), 'd', gbd.cad.rule('flange_d_ratio') * d_o, 'holes', zeros(0, 3), ...
    'dowel_holes', zeros(0, 3), 'gap', gbd.cad.rule('flange_gap'), 'source_tr', '', 'source_en', '', ...
    'text_tr', '', 'text_en', '');
root = fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))));
T = gbd.lib.readLibrary(fullfile(root, 'data', 'cad', 'propeller_flanges.csv'), ...
    {'bolts', 'bolt_in', 'circle_in', 'dowels', 'dowel_in'});
L = gbd.lib.propellers();
given = [number(params, 'D_prop_m'), number(params, 'prop_mass_kg'), number(params, 'prop_blades')];
k = find(all(abs([L.D_m, L.mass_kg, L.blades] - given) < 1e-6, 2), 1);
row = [];
if ~isempty(k)
    F.propeller = char(L.id(k));
    row = find(T.propeller == L.id(k), 1);
end
if ~isempty(load)
    F.tau_all = load.sy / sqrt(3) / 1.5;
end
if isempty(row)
    F = ownPattern(F, d_o, load);
    return
end
[F.model, F.flange, F.source_tr, F.source_en] = deal(char(T.model(row)), char(T.flange(row)), ...
    char(T.source_tr(row)), char(T.source_en(row)));
[F.n, F.dowels] = deal(T.bolts(row), T.dowels(row));
[F.d_bolt, F.circle, F.d_dowel] = deal(25.4 * T.bolt_in(row), 25.4 * T.circle_in(row), 25.4 * T.dowel_in(row));
if (F.circle - d_o) / 2 < F.d_bolt
    F.state = 'tight';
    text = gbd.calc.shared.say('cadplan_prop_flange_tight', F.model, F.circle, d_o);
else
    F.state = 'known';
    F = drilled(thick(F, d_o, load), 0);
    text = gbd.calc.shared.say('cadplan_prop_flange_known', F.model, F.n, F.d_bolt, F.circle);
    F = sheared(F, load);
    if F.tau > F.tau_all
        F.state = 'weak';
        text = gbd.calc.shared.say('cadplan_prop_flange_weak', F.model, F.dowels, F.d_dowel, F.tau, F.tau_all, F.dowels_needed);
    end
end
[F.text_tr, F.text_en] = text{:};
end

function F = ownPattern(F, d_o, load)
% The lightest pattern of the app that passes, F.state 'unknown' without a load.
if isempty(load)
    text = gbd.calc.shared.say('cadplan_prop_flange_unknown');
    [F.text_tr, F.text_en] = text{:};
    return
end
in = gbd.calc.defaults(gbd.calc.bolt.spec());
[in.strength_class, in.bolt_mode] = deal('c10_9', 'axial');
best = [];
for d = [12 14 16 20 24]
    for n = [8 12 16]
        G = F;
        [G.n, G.d_bolt, G.d_dowel, G.class, G.thread] = deal(n, d, d, '10.9', sprintf('M%d', d));
        head = gbd.cad.rule('prop_bolt_head') * d;
        G.circle = max(d_o + head + 2 * gbd.cad.rule('running_clearance') + d, 4 * d * n / pi);
        [in.thread, in.FA_N] = deal(G.thread, 4000 * load.M / (n * G.circle) + load.F / n);
        if ~all(strcmp({gbd.calc.bolt.compute(in).checks.state}, 'pass'))
            continue
        end
        G.dowels = n;                                      % one between every two bolts, or fewer
        G = sheared(G, load);
        may = [n / 4, n / 2, n];
        may = may(gbd.cad.rule('prop_dowel_share') * may >= G.dowels_needed);
        if isempty(may)
            continue
        end
        G.dowels = may(1);
        G = drilled(thick(sheared(G, load), d_o, load), G.dowels);
        if isempty(best) || G.d^2 * G.t < best.d^2 * best.t
            best = G;
        end
    end
end
if isempty(best)
    F.state = 'weak';
    text = gbd.calc.shared.say('cadplan_prop_flange_none');
else
    F = best;
    F.state = 'own';
    text = gbd.calc.shared.say('cadplan_prop_flange_own', F.n, F.thread, F.dowels, F.d_dowel, F.circle);
end
[F.text_tr, F.text_en] = text{:};
end

function F = sheared(F, load)
% The shear of the dowels under the torque and how many it takes.
if isempty(load)
    return
end
one = pi / 4 * F.d_dowel^2;
all = 2000 * load.T / F.circle;
[F.tau, F.dowels_needed] = deal(all / F.dowels / one, ceil(all / one / F.tau_all - 1e-9));
end

function F = thick(F, d_o, load)
% The thickness of the flange under its most loaded bolt, whole millimetres.
if isempty(load)
    return
end
FA = 4000 * load.M / (F.n * F.circle) + load.F / F.n;
t = sqrt(6 * FA * (F.circle - d_o) / 2 / (pi * d_o / F.n * load.sy / 1.5));
F.t = max(F.t, ceil(t - 1e-9));
end

function F = drilled(F, dowels)
% The flange for this pattern: its diameter, its way from the housing, the places of the bolts
% and, for a pattern of the app, of the dowels between them.
F.d = max(F.d, F.circle + 3 * F.d_bolt);
F.gap = max(F.gap, F.t + gbd.cad.rule('prop_bolt_reach') * F.d_bolt ...
    + gbd.cad.rule('running_clearance'));
at = @(a, d) [F.circle / 2 * cosd(a), F.circle / 2 * sind(a), repmat(d, numel(a), 1)];
F.holes = at(90 + 360 / F.n * (0:F.n - 1).', F.d_bolt);
if dowels > 0
    F.dowel_holes = at(90 + 180 / F.n + 360 / dowels * (0:dowels - 1).', F.d_dowel);
end
end

function x = number(S, name)
x = NaN;
if isfield(S, name) && isnumeric(S.(name)) && isscalar(S.(name))
    x = S.(name);
end
end

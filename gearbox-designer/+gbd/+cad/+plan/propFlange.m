function F = propFlange(params, d_o)
%PROPFLANGE The propeller flange of the shaft: its bolt holes, where the pattern is published.
%   F = gbd.cad.plan.propFlange(params, d_o): params the inputs of the run (res.params), d_o
%   [mm] the outer diameter of the propeller shaft.
%
%   The propeller is the entry of the propeller library with the diameter, mass and blade
%   count of the inputs. data/cad/propeller_flanges.csv holds the bolt circles that the type
%   certificates publish. The holes have the diameter of the bolts: the clearance is a matter of the
%   maker's installation drawing. The places of the dowels are not published, so that the
%   flange has none.
%   Fields of F, lengths in mm:
%     state      'known', 'unknown' (no propeller of the library, or none with a published
%                pattern) or 'tight' (the bolts do not fit round this shaft: they need a bolt
%                diameter between their circle and the shaft)
%     propeller, model, flange   its id in the library, its model and the letter of its flange
%     n, d_bolt, circle, dowels, d_dowel   the pattern; NaN when it is not known
%     d          the diameter of the flange: rule('flange_d_ratio') d_o, or as much as leaves
%                1.5 bolt diameters between a bolt and the edge (NASA RP-1228, as the joint of
%                the housing)
%     holes      rows [x y d], 0x3 without holes
%     source_tr, source_en
%     text_tr, text_en   what the flange has and what it lacks

F = struct('state', 'unknown', 'propeller', '', 'model', '', 'flange', '', 'n', NaN, 'd_bolt', NaN, ...
    'circle', NaN, 'dowels', NaN, 'd_dowel', NaN, 'd', gbd.cad.rule('flange_d_ratio') * d_o, ...
    'holes', zeros(0, 3), 'source_tr', '', 'source_en', '', 'text_tr', '', 'text_en', '');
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
if isempty(row)
    text = gbd.calc.shared.say('cadplan_prop_flange_unknown');
    [F.text_tr, F.text_en] = text{:};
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
    F.d = max(F.d, F.circle + 3 * F.d_bolt);
    a = 90 + 360 / F.n * (0:F.n - 1).';
    F.holes = [F.circle / 2 * cosd(a), F.circle / 2 * sind(a), repmat(F.d_bolt, F.n, 1)];
    text = gbd.calc.shared.say('cadplan_prop_flange_known', F.model, F.n, F.d_bolt, F.circle);
end
[F.text_tr, F.text_en] = text{:};
end

function x = number(S, name)
x = NaN;
if isfield(S, name) && isnumeric(S.(name)) && isscalar(S.(name))
    x = S.(name);
end
end

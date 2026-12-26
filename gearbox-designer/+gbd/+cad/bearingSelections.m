function B = bearingSelections(inS, outS, res)
%BEARINGSELECTIONS The bearing the selector found, as gbd.cad.partPlan takes it.
%   B = gbd.cad.bearingSelections(inS, outS, res)
%
%   inS and outS: the inputs and the result of the calculator calc.bearing (toolInputs and
%   toolResult of a page; [] for none). It holds one calculation at a time, for one bearing.
%   The lists of several calculations can be joined: [B1, B2], the last one of a position
%   counts. res: the gbd.run result whose bearing it is.
%
%   B is a struct array with position, designation, d, D, B [mm] and catalog_ref, the file,
%   the page and the reading date of its row. The selection is the pick of the result
%   (gbd.calc.bearing.select): the lightest standard bearing that fits, else the aircraft
%   bearing to order, else the size to ask a maker for; the part plan says which of them it
%   is (gbd.cad.partPlan). For a bearing no load reaches it is the lightest one for the bore
%   and the speed. It has no element without a result, in the check mode (which chooses
%   nothing) and where nothing fits.
%   The calculator does not say for which bearing of the design it was run. The position is
%   that of the bearing whose duty it holds (gbd.calc.bearing.designSets): type, load
%   spectrum, speed and static loads. Bearings of one duty have an element each. The bore may
%   differ, partPlan reports it. Without a match, or without res, the position is '' and the
%   plan has the finding brg_unknown_position.
%   Names: the keys of gbd.arch.parts 'inp_roller', 'mid_QJ', 'prop_roller_out' are the
%   positions 'pinion_roller', 'mid_qj', 'prop_roller_out' of the part plan. A calculation for a
%   bearing of the accessory gearbox gives no element: that box is laid out round the bearings
%   gbd.agb.run chose, so another one would need another box.

B = struct('position', {}, 'designation', {}, 'd', {}, 'D', {}, 'B', {}, 'catalog_ref', {});
if nargin < 3
    res = [];
end
if ~(holds(inS, {'brg_mode', 'brg_type'}) && holds(outS, {'pick'}) ...
        && strcmp(inS.brg_mode, 'select') && holds(outS.pick, {'designation'}))
    return
end
row = gbd.calc.bearing.rowOf(outS.pick.designation);
if isempty(row)
    return
end
file = 'bearings.csv';
if isnan(row.mass)
    file = 'bearings_aero.csv';
end
positions = positionsOf(inS, res);
B = struct('position', positions, 'designation', char(row.designation), 'd', row.d, 'D', row.D, ...
    'B', row.B, 'catalog_ref', sprintf('data/%s, %s, %s', file, row.source_url, row.read_date));
B = reshape(B, 1, []);
end

function tf = holds(s, names)
tf = isstruct(s) && isscalar(s) && all(isfield(s, names));
end

function list = positionsOf(inS, res)
% The positions of the design whose duty the inputs hold, {''} for none.
list = {''};
sets = gbd.calc.bearing.designSets(res, 'all');
if isempty(sets)
    return
end
parts = gbd.calc.shared.ofDesign('all_parts', res, @(r) gbd.arch.parts(r, 'all'));
keys = regexprep({parts.bearings.key}, {'^inp_', '_QJ$'}, {'pinion_', '_qj'});
box = startsWith(keys, 'agb_');
same = false(1, numel(sets));
for k = 1:numel(sets)
    v = sets(k).values;
    same(k) = strcmp(v.brg_type, inS.brg_type) && close([v.n_rpm, v.Fr0_N, v.Fa0_N], ...
        numbers(inS, {'n_rpm', 'Fr0_N', 'Fa0_N'})) && close(duty(v), duty(inS));
end
if any(same)
    list = keys(same & ~box);
end
end

function x = numbers(s, names)
x = nan(1, numel(names));
for k = 1:numel(names)
    if isfield(s, names{k}) && isnumeric(s.(names{k})) && isscalar(s.(names{k}))
        x(k) = s.(names{k});
    end
end
end

function x = duty(s)
% The load spectrum as numbers, [] where the inputs hold none.
x = [];
names = {'share_pct', 'Fr_N', 'Fa_N'};
if isfield(s, 'load_spectrum') && istable(s.load_spectrum) ...
        && all(ismember(names, s.load_spectrum.Properties.VariableNames))
    x = s.load_spectrum{:, names};
end
end

function tf = close(a, b)
% Equal to six digits, as a page may round what it shows.
tf = isequal(size(a), size(b)) && ~isempty(a) && all(abs(a(:) - b(:)) <= 1e-6 * max(1, abs(b(:))));
end

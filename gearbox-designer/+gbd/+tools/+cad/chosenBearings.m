function [B, lost, T, D] = chosenBearings(res, in)
%CHOSENBEARINGS The catalogue bearings chosen for a design.
%   [B, lost, T, D] = gbd.tools.cad.chosenBearings(res, in): res a gbd.run result or [], in the inputs of the tool
%   'cad.parts' ([] before any), whose table bearings holds the choice.
%     B      the bearings chosen for the loads of this design, as gbd.cad.partPlan takes them
%     lost   {name_tr, name_en} of each position whose bearing was chosen for another load and no longer counts
%     T      the table itself, whole or empty: position, designation, d, D, B, catalog_ref, duty
%     D      the main bearings of the design in the order of gbd.calc.bearing.designSets: position, duty (the load as
%            text), name_tr, name_en

T = tableOf(in);
B = struct('position', {}, 'designation', {}, 'd', {}, 'D', {}, 'B', {}, 'catalog_ref', {});
lost = cell(0, 2);
D = struct('position', {}, 'duty', {}, 'name_tr', {}, 'name_en', {});
if ~isstruct(res) || ~isfield(res, 'ok') || ~isequal(res.ok, true) || nargout < 4 && height(T) == 0
    return
end
D = gbd.calc.shared.remember('bearing_duties', {res.arch, res.R.best, res.R.in}, @() dutiesOf(res));
use = false(height(T), 1);
for k = 1:height(T)
    d = D(strcmp({D.position}, T.position{k}));
    use(k) = ~isempty(d) && strcmp(d(1).duty, T.duty{k});
    if ~isempty(d) && ~use(k)
        lost(end + 1, :) = {d(1).name_tr, d(1).name_en}; %#ok<AGROW>
    end
end
if any(use)
    B = reshape(table2struct(T(use, 1:6)), 1, []);
end
end

function T = tableOf(in)
names = {'position', 'designation', 'd', 'D', 'B', 'catalog_ref', 'duty'};
T = table('Size', [0 7], 'VariableNames', names, ...
    'VariableTypes', {'cell', 'cell', 'double', 'double', 'double', 'cell', 'cell'});
if isstruct(in) && isfield(in, 'bearings') && istable(in.bearings) ...
        && all(ismember(names, in.bearings.Properties.VariableNames)) ...
        && isnumeric(in.bearings.d) && isnumeric(in.bearings.D) && isnumeric(in.bearings.B)
    T = in.bearings(:, names);
    for n = names([1 2 6 7])
        T.(n{1}) = cellstr(T.(n{1}));
    end
end
end

function D = dutiesOf(res)
D = struct('position', {}, 'duty', {}, 'name_tr', {}, 'name_en', {});
sets = gbd.calc.bearing.designSets(res);
if isempty(sets)
    return
end
B = gbd.arch.parts(res).bearings;
positions = regexprep({B.key}, {'^inp_', '_QJ$'}, {'pinion_', '_qj'});
for k = 1:numel(sets)
    v = sets(k).values;
    duty = strtrim(sprintf('%.6g ', v.d_mm, v.n_rpm, v.Fr0_N, v.Fa0_N, v.load_spectrum.share_pct, ...
        v.load_spectrum.Fr_N, v.load_spectrum.Fa_N));
    D(k) = struct('position', positions{k}, 'duty', duty, 'name_tr', sets(k).label_tr, ...
        'name_en', sets(k).label_en);
end
end

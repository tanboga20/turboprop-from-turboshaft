function G = readParts(in)
%READPARTS The parts of the special cases page, from its six tables.
%   G = gbd.calc.special.readParts(in) reads the table inputs of gbd.calc.special.spec in the
%   struct in. All loads are those of the take-off at the rated speed:
%     teeth      a row per gear of each mesh: SH and SF, its static safety factors against
%                pitting and tooth breakage; Z_st and Y_st, the static life factors in them;
%                cyc_min, the load cycles of a tooth flank in a minute; dTt_K and dTtmax_K,
%                how much hotter than the oil at the inlet the teeth are, best estimate and worst;
%                dT_K, the flash temperature between them (gbd.therm.flash), 0 leaves scuffing
%                out; stage, the row of its carrier in the table carriers, 0 for none
%     shafting   shafts: d_o, d_i, the torque T, M_T and F_T, bending moment and axial force that
%                follow the torque, M_0 and F_0, those that do not; Re and Rm of the steel
%     carriers   planet carriers, as gbd.calc.special.carrierStress takes them
%     rotors     what turns: r_o, the largest radius, and the speed n; Re
%     rollers    rolling bearings: C0, the static load rating; P_T, the static load that follows the
%                torque, P_0, the one that does not, F_c, the centrifugal force on a planet, across
%                the other two; n, the speed of one ring against the other; stage as in teeth
%     joints     flanges: n bolts or dowels of the area A_s on the circle D_t, that carry the
%                torque T and the axial force F_A on one of them; Re and Rm of their steel
%   G has a field per table, a struct array with its columns and name {tr, en}, the rows that are
%   filled in; and faults, a gbd.calc.warn for each table with a row that cannot be used.

RULES = struct( ...
    'teeth', @(r) all([r.SH r.SF r.Z_st r.Y_st r.cyc_min] > 0) && all([r.dTt_K r.dT_K] >= 0) && r.dTtmax_K >= r.dTt_K && r.stage >= 0 && r.stage == round(r.stage), ...
    'shafting', @(r) r.d_o > 0 && r.d_i >= 0 && r.d_i < r.d_o && r.Re > 0 && r.Rm >= r.Re ...
        && isfinite(sum([r.T r.M_T r.M_0 r.F_T r.F_0])), ...
    'carriers', @(r) r.N >= 2 && r.N == round(r.N) && all([r.a r.T r.Kg r.d_pin r.L r.b r.t r.R_o r.m r.n r.Re] > 0) ...
        && r.d_bore >= 0 && r.d_bore < r.d_pin && r.L >= r.b && r.R_i >= 0 && r.R_o - r.R_i > r.d_pin && r.Rm >= r.Re ...
        && r.post_w >= 0 && r.post_t >= 0, ...
    'rotors', @(r) all([r.r_o r.n r.Re] > 0), ...
    'rollers', @(r) r.C0 > 0 && all([r.P_T r.P_0 r.F_c r.n r.stage] >= 0) && r.P_T + r.P_0 + r.F_c > 0 && r.stage == round(r.stage), ...
    'joints', @(r) all([r.n r.A_s r.D_t r.Re] > 0) && r.T >= 0 && r.F_A >= 0 && r.Rm >= r.Re);
G = struct('faults', gbd.calc.warn());
for name = fieldnames(RULES).'
    columns = pageTable(name{1});
    none = cell2struct(cell(numel(columns) + 1, 0), [columns, {'name'}], 1).';
    G.(name{1}) = none;
    T = [];
    if isfield(in, name{1})
        T = in.(name{1});
    end
    if ~istable(T) || ~all(ismember(columns, T.Properties.VariableNames)) || ~iscell(T.part) ...
            || ~all(varfun(@isnumeric, T(:, columns(2:end)), 'OutputFormat', 'uniform'))
        fault('special_table', name{1}, {});
        continue
    end
    T = T(:, columns);
    filled = find(~cellfun(@isempty, T.part) | any(~isnan(T{:, 2:end}), 2)).';
    list = table2struct(T);
    ok = true;
    for k = filled
        if ~(all(isfinite(T{k, 2:end})) && RULES.(name{1})(list(k)))
            fault('special_row', name{1}, {k});
            ok = false;
            break
        end
    end
    if ok && ~isempty(filled)
        list = reshape(list(filled), 1, []);
        for k = 1:numel(list)
            list(k).name = nameOf(list(k).part, k);
        end
        G.(name{1}) = list;
    end
end
n = numel(G.carriers);                      % the stages the rows name must be there
for name = {'teeth', 'rollers'}
    if ~isempty(G.(name{1})) && ~any(strcmp({G.faults.field}, 'carriers')) && any([G.(name{1}).stage] > n)
        fault('special_stage', name{1}, {find([G.(name{1}).stage] > n, 1)});
        G.(name{1}) = G.(name{1})([]);
    end
end

    function fault(code, field, args)
        label = {gbd.ui.str(['special_in_' field], 'tr'), gbd.ui.str(['special_in_' field], 'en')};
        G.faults(end + 1) = gbd.calc.warn(code, field, 'warning', gbd.calc.shared.say([code '_msg'], label, args{:}), ...
            gbd.calc.shared.say([code '_action'], label));
    end
end

function t = nameOf(part, k)
% The name of a part: that of the dictionary, or what the user typed.
t = {part, part};
if isempty(part)
    t = gbd.calc.shared.say('special_unnamed', k);
elseif isfield(gbd.ui.str('tr'), ['special_part_' part])
    t = {gbd.ui.str(['special_part_' part], 'tr'), gbd.ui.str(['special_part_' part], 'en')};
end
end

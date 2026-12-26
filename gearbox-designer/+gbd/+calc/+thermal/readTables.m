function M = readTables(in)
%READTABLES The gearbox in the six tables of the temperature page, checked and ready to solve.
%   M = gbd.calc.thermal.readTables(in) reads the table inputs of gbd.calc.thermal.spec in
%   the struct in:
%     nodes      a row per place with one temperature: part and spot (words), C_JK (heat
%                capacity), the heat made there at the maximum continuous power and the oil
%                temperature Tref_C, by its cause: teeth that slide; load on a bearing, that part
%                which follows the torque and the rest (propeller, centrifugal force), which
%                stand across each other, so that together they make the root of the sum of their
%                squares; drag of the oil in a bearing, windage, film of a plain bearing; and the
%                place in the section (gbd.therm.places), blank for none. The parts feed, sump and air are
%                needed; engine is the flange of the engine
%     links      rows of nodes that give heat to each other: i, j (row numbers), way (how),
%                R_KW (conduction in the metal), A_mm2 (the surface that takes part, 0 for
%                conduction alone)
%     oilways    oil from one node past another (0 for none) to a third: c_WK (flow times
%                specific heat), A_mm2 (wetted surface), share (all of it, or the part that
%                gets into a bearing or passes it)
%     pairs      gear pairs: kind (external in the housing, sun or ring in a carrier), nodes of
%                the bodies g1, g2, of the teeth t1, t2 and of what holds the axes f1, f2 (the
%                mean of the two counts), teeth, sizes, torque and speed of gear 1 at the
%                maximum continuous power, load factor K and tolerances
%     bearings   type (roller, ball: four-point; planet: rollers on the pin and in the planet;
%                film: plain), nodes of inner ring, rollers, outer ring, shaft and housing,
%                diameters (raceways and rollers blank for the rule of gbd.therm.play), bore of
%                the shaft, outside of the boss, speed of the shaft with the inner ring at full
%                speed (blank: its rotation is not counted), [least, most] interference of the two rings at
%                20 °C, [smallest, largest] clearance (blank for that of the class) and the highest
%                temperature its steel stands (blank for that of the page), the wall of the liner round
%                the bearing, 0 for none, and its [least, most] interference in the housing at 20 °C
%                (blank for the values of the page)
%     shafts     L_mm between the free and the fixed bearing, the nodes of shaft and housing at
%                the two
%   A row without any entry is not used. Row numbers are those the page shows. M has the
%   fields
%     faults     gbd.calc.warn list, a warning per table at fault
%     ok         true when the network can be solved: no fault in nodes, links and oilways
%     label      {tr, en} per node; group: 'gear', 'ring', 'shaft', 'bearing', 'case', 'oil',
%                'air' or 'engine'; place (rows [y r0 r1 z0 z1]), part, spot
%     N          the network as gbd.therm.assemble leaves it, without heat and temperatures
%     Q          the heats, a column per cause as in the table
%     engine     the node of the engine flange, [] for none
%     pairs, bearings, shafts   struct arrays with the columns as fields and name {tr, en}

M = struct('faults', gbd.calc.warn(), 'ok', false, 'label', {{}}, 'group', {{}}, 'place', [], 'part', {{}}, ...
    'spot', {{}}, 'N', [], 'Q', [], 'engine', [], 'pairs', [], 'bearings', [], 'shafts', []);
for name = {'pairs', 'bearings', 'shafts'}
    M.(name{1}) = cell2struct(cell(numel(pageTable(name{1})) + 1, 0), [pageTable(name{1}), {'name'}], 1).';
end

% ---- the nodes
[T, rows] = used('nodes');
if isempty(rows)
    return
end
if height(T) > rows(end)                    % row numbers stay those of the page
    T = T(1:rows(end), :);
end
bad = find(~all(T{:, 3:9} >= 0, 2) ...
    | ~isfinite(sum(T{:, 3:9}, 2)) | cellfun(@isempty, T.part), 1);
if ~isempty(bad)
    fault('row', 'nodes', bad);
end
missing = setdiff({'feed', 'sump', 'air'}, T.part);
if isempty(bad) && ~isempty(missing)
    fault('node_missing', 'nodes', word('part', missing{1}));
end
n = height(T);
M.part = T.part;
M.spot = T.spot;
M.Q = T{:, 4:9};
M.place = T{:, 10:14};
M.label = cell(n, 2);
M.group = cell(n, 1);
id = cell(n, 1);
for k = 1:n
    t = word('part', M.part{k});
    id{k} = M.part{k};
    if ~any(strcmp(M.spot{k}, {'whole', ''}))
        t = strcat(t, {': '}, word('spot', M.spot{k}));
        id{k} = [id{k} '.' M.spot{k}];
    end
    M.label(k, :) = t;
    M.group{k} = groupOf(M.part{k}, M.spot{k});
end
M.engine = find(strcmp(T.part, 'engine'), 1);
[~, first] = unique(id, 'stable');
for k = setdiff(1:n, first)                 % alike rows are told apart by their number
    id{k} = sprintf('%s_%d', id{k}, k);
    M.label(k, :) = strcat(M.label(k, :), sprintf(' (%d)', k));
end
node = @(x) isfinite(x) & x >= 1 & x <= n & x == round(x);

% ---- the links and the oil
[L, rows] = used('links');
if ~isempty(rows)
    L = L(rows, :);
    bad = ~node(L.i) | ~node(L.j) | L.i == L.j | ~(L.R_KW >= 0) | ~(L.A_mm2 >= 0) | cellfun(@isempty, L.way) ...
        | strcmp(L.way, 'conduction') & ~(L.R_KW > 0);
    if any(bad)
        fault('row', 'links', rows(find(bad, 1)));
    end
end
[S, wet] = used('oilways');
if ~isempty(wet)
    S = S(wet, :);
    bad = ~node(S.from) | ~node(S.to) | S.from == S.to | ~(S.past == 0 | node(S.past)) | ~(S.c_WK > 0) ...
        | ~(S.A_mm2 >= 0) | cellfun(@isempty, S.share);
    if any(bad)
        fault('row', 'oilways', wet(find(bad, 1)));
    end
end
if isempty(M.faults)
    N = gbd.therm.network();
    N.id = id;
    N.C = T.C_JK;
    N.Q = zeros(n, 1);
    N.T = nan(n, 1);
    coef = L.way;
    coef(strcmp(coef, 'conduction')) = {''};
    A = L.A_mm2;
    A(cellfun(@isempty, coef)) = Inf;
    kind = repmat({'link'}, height(L), 1);
    N.link = struct('from', L.i, 'to', L.j, 'G', zeros(height(L), 1), 'kind', {kind}, 'coef', {coef}, 'R', L.R_KW, 'A', A);
    zero = zeros(height(S), 1);
    N.stream = struct('id', {arrayfun(@(k) sprintf('oil %d', k), wet(:), 'UniformOutput', false)}, 'from', S.from, ...
        'to', S.to, 'part', S.past, 'mcp', zero, 'hA', zero, 'share', zero, 'A', S.A_mm2, 'c', S.c_WK, 'split', {S.share});
    M.N = N;
    M.ok = true;
end

% ---- what the temperatures act on
rules = struct( ...
    'pairs', @(r) all(node([r.g1 r.g2 r.t1 r.t2 r.f1 r.f2])) && all([r.z1 r.z2 r.mn_mm r.b_mm r.alphan_deg r.K r.T1_Nm r.n1_rpm] > 0) ...
        && isfinite(sum([r.beta_deg r.x1 r.x2])) && ~isempty(r.kind) && (~strcmp(r.kind, 'ring') || r.z2 > r.z1), ...
    'bearings', @(r) all(node([r.ni r.nw r.no r.ns r.nh])) && r.d_mm > 0 && r.D_mm >= r.d_mm && ~isempty(r.type) && ~(r.n_rpm < 0) && ~(r.Tmax_C <= 0) ...
        && (any(strcmp(r.type, {'planet', 'film'})) || (r.boss_mm > r.D_mm && r.bore_mm >= 0 && r.bore_mm < r.d_mm)) ...
        && ~(r.wall_mm < 0) && ~(r.Llo_um > r.Lhi_um), ...
    'shafts', @(r) r.L_mm > 0 && all(node([r.s1 r.s2 r.h1 r.h2])));
named = struct('pairs', 'pair', 'bearings', 'part', 'shafts', 'part');
for name = {'pairs', 'bearings', 'shafts'}
    [T, rows] = used(name{1});
    list = table2struct(plain(T));
    ok = true;
    for k = rows
        if ~rules.(name{1})(list(k))
            fault('row', name{1}, k);
            ok = false;
            break
        end
    end
    if ok && ~isempty(rows)
        list = reshape(list(rows), 1, []);
        for k = 1:numel(list)
            list(k).name = word(named.(name{1}), list(k).(named.(name{1})));
        end
        M.(name{1}) = list;
    end
end

    function [T, rows] = used(which)
        % The table input which and the rows with an entry; none and a fault when it cannot
        % be read.
        T = [];
        if isfield(in, which)
            T = in.(which);
        end
        rows = zeros(1, 0);
        names = pageTable(which);
        text = {'part', 'spot', 'way', 'share', 'pair', 'kind', 'type'};
        if istable(T) && strcmp(which, 'bearings')
            for c = setdiff({'wall_mm', 'Llo_um', 'Lhi_um'}, T.Properties.VariableNames)
                T.(c{1}) = nan(height(T), 1);        % a table saved before a liner had columns of its own
            end
        end
        fits = istable(T) && all(ismember(names, T.Properties.VariableNames)) && all(cellfun(@(c) ...
            iscellstr(T.(c)) == ismember(c, text) && isnumeric(T.(c)) ~= ismember(c, text), names)); %#ok<ISCLSTR>
        if fits
            T = T(:, names);
            filled = false(height(T), 1);
            for c = names
                if ismember(c, text)
                    filled = filled | ~cellfun(@isempty, T.(c{1}));
                else
                    filled = filled | ~isnan(T.(c{1}));
                end
            end
            rows = reshape(find(filled), 1, []);
        end
        if isempty(rows)
            fault('empty', which);
            T = pageTable(which, cell(0, numel(names)));
        end
    end

    function fault(code, which, varargin)
        % A warning on a table; varargin the row or the word its text names.
        code = ['thermal_fault_' code];
        called = {gbd.ui.str(['thermal_in_' which], 'tr'), gbd.ui.str(['thermal_in_' which], 'en')};
        M.faults(end + 1) = gbd.calc.warn(code, which, 'warning', gbd.calc.shared.say([code '_msg'], called, varargin{:}), ...
            gbd.calc.shared.say([code '_action'], called, varargin{:}));
    end
end

function t = plain(t)
% The table without the properties of a page input.
t = cell2table(table2cell(t), 'VariableNames', t.Properties.VariableNames);
end

function t = word(kind, value)
% The words of a cell in both languages; the value itself for one the dictionary lacks.
t = {value, value};
key = ['thermal_' kind '_' value];
if isfield(gbd.ui.str('tr'), key)
    t = gbd.calc.shared.say(key);
elseif isempty(value)
    t = {'—', '—'};
else                                        % a part the page has no word for: its name in the plan
    stem = regexprep(value, '\d$', '');
    if isfield(gbd.ui.str('tr'), ['cad_part_' stem])
        t = strcat(gbd.calc.shared.say(['cad_part_' stem]), value(numel(stem) + 1:end));
    end
    t = strrep(t, '_', ' ');
end
end

function g = groupOf(part, spot)
% What limits the temperature of a node.
if any(strcmp(part, {'air', 'engine'}))
    g = part;
elseif any(strcmp(part, {'feed', 'mist', 'sump'})) || startsWith(part, {'thrown', 'planet_film'}) || strcmp(spot, 'oil')
    g = 'oil';
elseif startsWith(part, 'case_') || strcmp(spot, 'boss')
    g = 'case';
elseif startsWith(part, {'brg_', 'planet_rollers'})
    g = 'bearing';
elseif startsWith(part, 'ring')
    g = 'ring';
elseif any(strcmp(spot, {'teeth', 'body'}))
    g = 'gear';
else
    g = 'shaft';
end
end

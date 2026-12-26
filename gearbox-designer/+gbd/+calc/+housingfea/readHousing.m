function r = readHousing(in)
%READHOUSING The housing, its seats, masses and meshes in the tables of the page, checked.
%   r = gbd.calc.housingfea.readHousing(in) reads the inputs outline, walls, seats, masses,
%   meshes, L_mm, joint_mm, plate_mm, wall_mm, nose_d_mm, nose_mm and back_mm of
%   gbd.calc.housingfea.spec. A row without any entry is not used. The table walls and the
%   measures of the plate and the noses may stay empty. r has the fields
%     H        outline, L, nose_d, nose, back, joint, plate, wall, thick, walls, seats, masses and
%              meshes as in gbd.calc.housingfea.designHousing; [] while there is a fault, but
%              one in the table meshes leaves only the meshes out
%     parts    the parts of the CAD housing (gbd.calc.housingfea.castParts)
%     seatRow  the row of the page of each seat
%     pair     per seat: the numbers of the two outer roller seats of its shaft, [0 0] for
%              a ring seat, a hole or a relief
%     faults   gbd.calc.warn list on the tables: a table without rows, a cell that is empty
%              or outside its range, a seat or circle off the plane of the axes without its
%              mirror image, a shaft that a mass or a mesh names and that has not two roller
%              seats, a nose without its diameter, a housing the CAD part cannot build, a
%              seat that reaches beyond the inside of the shell or into another one
%     notes    gbd.calc.warn list, a note when the parting plane had to give way to a wall
%   Assumption of the app: the ranges only catch slips of the keyboard.

r = struct('H', [], 'parts', [], 'seatRow', [], 'pair', [], 'faults', gbd.calc.warn(), 'notes', gbd.calc.warn());
label = @(id) {gbd.ui.str(['housingfea_in_' id], 'tr'), gbd.ui.str(['housingfea_in_' id], 'en')};
LEN = [-3000 3000];
FORCE = [-1e7 1e7];
LATER = struct('seats', {{'ring_mm', [0 100]; 'liner_mm', [0 100]; 'play_um', [0 1000]; 'spread_um', [0 1000]}}, 'meshes', {{'helix_um', [-1000 1000]; 'crown_um', [0 1000]; 'KHb_made', [0 5]}});

[outline, rows] = read('outline', {}, {'x_mm', LEN; 'y_mm', LEN; 'D_mm', [20 3000]});
if ~isempty(outline)
    mirrored('outline', rows, table2array(outline));
end
walls = read('walls', {}, {'z_mm', [in.wall_mm / 2, in.L_mm - in.wall_mm / 2]});
[seats, seatRow] = read('seats', {'part', 'role'}, {'x_mm', LEN; 'y_mm', LEN; 'D_mm', [5 2900]; 'B_mm', [1 1000]; ...
    'z0_mm', [-1000 4000]; 'Fx_N', FORCE; 'Fy_N', FORCE; 'Fz_N', FORCE; 'Mz_Nm', FORCE});
masses = read('masses', {'part'}, {'m_kg', [0 1e5]; 'z_mm', [-5000 8000]; 'Id_kgm2', [0 1e5]});
meshes = read('meshes', {'a', 'b'}, {'b_mm', [1 1000]; 'w_Nmm', [0.01 1e5]; 'c_gb', [0.1 200]; ...
    'KHb', [1.001 5]});
if blocked()
    return
end
if any(strcmp({r.faults.field}, 'meshes'))       % only what the meshes make of the result waits
    meshes = meshes([], :);
end

% ---- which seats belong together
part = seats.part;
role = seats.role;
geometry = [seats.x_mm, seats.y_mm, seats.D_mm, seats.B_mm, seats.z0_mm];
mirrored('seats', seatRow, geometry);
n = numel(part);
pair = zeros(n, 2);
turning = strcmp(role, 'roller');
if ~any(turning)
    fault('housingfea_no_roller', 'seats', {}, {label('seats')});
end
for k = 1:n
    own = find(turning & strcmp(part, part{k}));
    if numel(own) > 1 && any(strcmp(role{k}, {'roller', 'qj'}))
        [~, order] = sort(geometry(own, 5));
        pair(k, :) = own(order([1 end]));
    end
end
known = @(name) any(strcmp(part, name) & (pair(:, 1) > 0 | strcmp(role, 'ring')));
sun = @(t, name) strcmp(t, 'meshes') && strcmp(name, 'sun');    % one without bearings, held by its planets
for t = {'masses', {'part'}; 'meshes', {'a', 'b'}}.'
    T = masses;
    if strcmp(t{1}, 'meshes')
        T = meshes;
    end
    for name = t{2}
        for k = 1:height(T)
            if ~known(T.(name{1}){k}) && ~sun(t{1}, T.(name{1}){k})
                fault('housingfea_no_shaft', t{1}, {word(T.(name{1}){k})}, {word(T.(name{1}){k}), label('seats')});
            end
        end
    end
end
for k = 1:height(meshes)
    % the planets of a carrier stand all round: their meshes with the sun and the ring have none
    planets = any(ismember(meshes.b(strcmp(meshes.a, meshes.a{k})), part(strcmp(role, 'ring'))));
    if ~planets && ~isfinite(meshes.dir_deg(k))
        fault('housingfea_no_direction', 'meshes', {word(meshes.a{k}), word(meshes.b{k})}, {columnOf('dir_deg')});
    end
end
[plate, nose_d, nose, back] = deal(orZero('plate_mm'), orZero('nose_d_mm'), orZero('nose_mm'), orZero('back_mm'));
if nose + back > 0 && nose_d == 0
    fault('housingfea_nose', 'nose_d_mm', {}, {label('nose_d_mm'), label('nose_mm'), label('back_mm')});
end
thick = struct('shell', in.wall_mm, 'rear', in.wall_rear_mm, 'front', in.wall_front_mm, 'nose', in.wall_nose_mm, ...
    'tip', in.wall_tip_mm, 'hub', in.wall_hub_mm);
if plate > 0
    thick.plate = plate;
end
thick = gbd.cad.plan.thickness(thick);
least = thick.rear + 10;
last = in.L_mm + nose - thick.front - 10 - plate;
if ~(in.joint_mm > least && in.joint_mm < last)
    fault('housingfea_joint', 'joint_mm', {in.joint_mm}, {label('joint_mm'), least, last});
end
if blocked()
    return
elseif any(strcmp({r.faults.field}, 'meshes'))
    meshes = meshes([], :);
end

% ---- the housing of the CAD
H = struct('outline', table2array(outline), 'L', in.L_mm, 'nose_d', nose_d, 'nose', nose, 'back', back, ...
    'joint', in.joint_mm, 'plate', plate, 'wall', in.wall_mm, 'thick', thick, 'walls', reshape(sort(walls.z_mm), 1, []), 'ribs', [], ...
    'bolt', struct('thread', char(in.joint_thread), 'class', '8.8'));
if orZero('rib_n') > 0 && (nose > 0 || back > 0)
    H.ribs = struct('n', in.rib_n, 't', orZero('rib_t_mm'), 'L', orZero('rib_L_mm'));
end
H.seats = struct('part', part, 'role', role, 'x', num2cell(geometry(:, 1)), 'y', num2cell(geometry(:, 2)), ...
    'D', num2cell(geometry(:, 3)), 'B', num2cell(geometry(:, 4)), 'z0', num2cell(geometry(:, 5)), ...
    'F', num2cell([seats.Fx_N, seats.Fy_N, seats.Fz_N, seats.Mz_Nm], 2), ...
    'steel', num2cell([seats.ring_mm, seats.liner_mm], 2), 'play', num2cell(seats.play_um), ...
    'spread', num2cell(seats.spread_um)).';
H.masses = struct('part', masses.part, 'm', num2cell(masses.m_kg), 'z', num2cell(masses.z_mm), ...
    'Id', num2cell(masses.Id_kgm2)).';
H.meshes = struct('a', meshes.a, 'b', meshes.b, 'width', num2cell(meshes.b_mm), 'dir', num2cell(meshes.dir_deg), ...
    'w', num2cell(meshes.w_Nmm), 'c', num2cell(meshes.c_gb), 'KHb', num2cell(meshes.KHb), 'KHb_made', num2cell(meshes.KHb_made), ...
    'SH', num2cell(meshes.SH), 'SF', num2cell(meshes.SF), ...
    'f', num2cell(meshes.fm_Hz), 'helix', num2cell(meshes.helix_um), ...
    'crown', num2cell(meshes.crown_um)).';
% a wall lies in one half: where it crosses the parting plane, this moves to its nearer face
ring = strcmp(role, 'ring');
middle = [H.walls, reshape(geometry(ring, 5) + geometry(ring, 4) / 2, 1, [])];
for k = 1:numel(middle)
    z = middle(k);
    half = [thick.rear, thick.front];
    half = half(1 + (z > H.joint)) / 2;
    if k > numel(H.walls)
        half = thick.shell / 2;                     % the wall of a ring gear
    end
    if plate == 0 && abs(H.joint - z) < half - 1e-9
        H.joint = z + half * (1 - 2 * (H.joint < z));
        r.notes = gbd.calc.warn('housingfea_joint_moved', 'joint_mm', 'info', ...
            gbd.calc.shared.say('housingfea_joint_moved_msg', in.joint_mm, H.joint), ...
            gbd.calc.shared.say('housingfea_joint_moved_action', label('joint_mm'), H.joint));
    end
end
try
    parts = gbd.calc.housingfea.castParts(H);
catch err
    if ~startsWith(err.identifier, 'gbd:cad')
        rethrow(err);
    end
    fault('housingfea_no_part', 'outline', {err.message}, {label('outline'), label('walls'), label('wall_mm')});
    return
end
for p = parts
    for f = p.findings
        w = gbd.calc.warn('housingfea_part', 'seats', 'warning', {f.msg_tr, f.msg_en}, ...
            gbd.calc.shared.say('housingfea_cadpart_action', label('seats'), label('outline')));
        r.faults(end + 1) = w;
    end
end
if ~isempty(H.ribs)                                  % where the mesh gets nodes for the stress of the ribs
    away = gbd.calc.housingfea.ribRead(H);
    for k = 1:numel(parts)
        for j = find(arrayfun(@(q) isfield(q.args, 'angle'), reshape(parts(k).features, 1, [])))
            parts(k).features(j).args.read = away;
        end
    end
end
r.H = H;
r.parts = parts;
r.seatRow = seatRow;
r.pair = pair;

    function v = orZero(id)
        % An input that may stay empty, 0 then.
        v = 0;
        if isfield(in, id) && ~isempty(in.(id))
            v = in.(id);
        end
    end

    function tf = blocked()
        tf = any(~strcmp({r.faults.field}, 'meshes'));
    end

    function fault(code, field, msg, action)
        r.faults(end + 1) = gbd.calc.warn(code, field, 'warning', gbd.calc.shared.say([code '_msg'], msg{:}), ...
            gbd.calc.shared.say([code '_action'], action{:}));
    end

    function [T, rows] = read(id, texts, numbers)
        % The used rows of the table id; a fault when there is none and for the first cell of
        % each row that has no value or one outside its range. A blank force, moment,
        % inertia, ring or correction is 0.
        T = [];
        if isfield(in, id)
            T = in.(id);
        end
        rows = zeros(1, 0);
        if istable(T) && isfield(LATER, id)                % a table saved before it had these columns: 0
            for q = setdiff(LATER.(id)(:, 1).', T.Properties.VariableNames)
                T.(q{1}) = NaN(height(T), 1);
            end
            numbers = [numbers; LATER.(id)];
        end
        names = [texts, numbers(:, 1).'];
        if strcmp(id, 'meshes')
            names = [names, {'dir_deg', 'SH', 'SF', 'fm_Hz'}];     % they may stay empty
            if istable(T)                                  % a table saved before it had these columns
                for q = setdiff({'SH', 'SF'}, T.Properties.VariableNames)
                    T.(q{1}) = NaN(height(T), 1);
                end
            end
        end
        ok = istable(T) && all(ismember(names, T.Properties.VariableNames)) ...
            && all(cellfun(@(f) iscell(T.(f)), texts)) && all(cellfun(@(f) isnumeric(T.(f)), names(numel(texts) + 1:end)));
        if ok
            filled = false(height(T), 1);
            for f = names
                if iscell(T.(f{1}))
                    filled = filled | ~cellfun(@isempty, T.(f{1}));
                else
                    filled = filled | ~isnan(T.(f{1}));
                end
            end
            rows = reshape(find(filled), 1, []);
        end
        if isempty(rows)
            if ~(ok && strcmp(id, 'walls'))                % a housing may have no other inner wall
                fault('housingfea_empty', id, {label(id)}, {label(id)});
            end
            T = cell2table(cell(0, numel(names)), 'VariableNames', names);
            for f = names(numel(texts) + 1:end)
                T.(f{1}) = zeros(0, 1);
            end
            return
        end
        T = T(rows, names);
        for q = 1:numel(rows)
            for f = texts
                if ~isWord(f{1}, T.(f{1}){q})
                    fault('housingfea_word', id, {label(id), rows(q), columnOf(f{1})}, {rows(q), columnOf(f{1})});
                end
            end
            for c = numbers.'
                x = T.(c{1})(q);
                if isnan(x) && any(strcmp(c{1}, {'Fx_N', 'Fy_N', 'Fz_N', 'Mz_Nm', 'Id_kgm2', 'ring_mm', 'liner_mm', 'play_um', 'spread_um', ...
                        'helix_um', 'crown_um', 'KHb_made'}))
                    T.(c{1})(q) = 0;
                elseif ~(isfinite(x) && x >= c{2}(1) && x <= c{2}(2))
                    fault('housingfea_cell', id, {label(id), rows(q), columnOf(c{1})}, ...
                        {rows(q), columnOf(c{1}), c{2}(1), c{2}(2)});
                    break
                end
            end
        end
    end

    function mirrored(id, rows, x)
        % Whatever lies off the plane x = 0 needs its mirror image.
        for q = 1:size(x, 1)
            if abs(x(q, 1)) > 1e-3 && ~any(all(abs(x .* [-1, ones(1, size(x, 2) - 1)] - x(q, :)) < 1e-3, 2))
                fault('housingfea_mirror', id, {label(id), rows(q)}, {rows(q), columnOf('x_mm')});
            end
        end
    end
end

function tf = isWord(column, value)
key = ['housingfea_part_' value];
if strcmp(column, 'role')
    key = ['housingfea_role_' value];
end
tf = ~isempty(value) && isfield(gbd.ui.str('tr'), key);
end

function t = word(value)
t = {gbd.ui.str(['housingfea_part_' value], 'tr'), gbd.ui.str(['housingfea_part_' value], 'en')};
end

function t = columnOf(name)
t = {gbd.ui.str(['housingfea_col_' name], 'tr'), gbd.ui.str(['housingfea_col_' name], 'en')};
end

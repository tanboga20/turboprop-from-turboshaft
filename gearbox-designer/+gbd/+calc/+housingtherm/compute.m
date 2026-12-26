function out = compute(in)
%COMPUTE What the temperature field of the housing does to its bearing seats and gear axes.
%   out = gbd.calc.housingtherm.compute(in) follows the calculator contract
%   (gbd.calc.validateOut) for the inputs in of gbd.calc.housingtherm.spec.
%
%   gbd.calc.housingfea.readHousing builds the housing from the tables;
%   gbd.calc.housingtherm.warmHousing gives its temperature field and its free expansion with
%   elements of the size h and of 1.4 h, up to 13 % shorter where a mesh does not fit the housing.
%   Without h_mm the page takes large elements first. If a check then comes near its limit, it
%   solves again with the size of the stiffness page, and only that result counts.
%   No toolbox is needed; with housingtherm_second 'pde'
%   the coarser mesh is also solved with the matrices of the Partial Differential Equation
%   Toolbox.
%   Of each seat: its temperature, the growth of its bore beside alpha D dT, and how far the
%   bore gets out of round. Of each pair of shafts that mesh: the change of the centre distance
%   midway between the rollers of the first shaft, beside alpha a dT with the mean temperature
%   of the four seats, and the tilt of the axes against each other, as misalignment over the face
%   width and as a share of what the sizing allows, K_Hβ - 1 (ISO 6336-1 Method C, as
%   gbd.calc.housingfea.compute takes it from f). A shaft follows its two outer roller seats.
%   Checks: mesh_convergence (what the seats, the centre distances and the tilt do beyond an even
%   growth, in the two meshes at most CONVERGED % of the largest apart), heat_balance (0.1 %),
%   tilt (the share of the allowance at most 100 %), stress (von Mises where it can be read, at
%   most sigma_MPa), second_method (the largest displacements of the two methods at most 0.1 %
%   apart; only with it). The headline is the share of the allowance, the largest over the meshes.
%   Every text comes from data/strings/housingtherm.csv, the words of the checks from
%   storyhousingtherm.csv.
%   out.solution, there when the housing was solved, is a function that gives the housing H and the solution A of
%   the finer mesh (warmHousing).

SHAPE = {'outline', 'L_mm', 'nose_mm', 'back_mm', 'nose_d_mm', 'joint_mm', 'plate_mm', 'wall_mm', 'wall_rear_mm', ...
    'wall_front_mm', 'wall_nose_mm', 'wall_tip_mm', 'wall_hub_mm', 'joint_thread', 'rib_n', 'rib_t_mm', 'rib_L_mm', 'walls'};
CONVERGED = 8;                              % % (assumption of the app, as for the stiffness of the housing)
% A check that uses more than this share of its limit is solved again with smaller elements. On
% seven housings the large elements gave the tilt up to 10 points of its limit too low and the
% stress up to a quarter too low (assumption of the app, from these comparisons)
NEAR = 0.7;
BALANCED = 0.1;                             % %
S = gbd.calc.housingtherm.spec();
label = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
end
[warnings, bad] = gbd.calc.shared.checkInputs(in, S, {S.inputs(~strcmp({S.inputs.type}, 'table')).id});
r = struct('H', [], 'pair', [], 'parts', []);
Q = [];
if ~any(ismember(SHAPE, bad))
    [r, Q, faults] = housingOf(in, label, [SHAPE, {'meshes'}]);
    warnings = [warnings, faults, r.notes];
    bad = [bad, setdiff(unique({faults.field}), bad)];
end
unknown = any(strcmp(bad, 'housingtherm_second'));
second = unknown || strcmp(char(in.housingtherm_second), 'pde');
H = r.H;
[A, B, P] = deal([]);
MODEL = [SHAPE, {'seats', 'Tin_C', 'hin', 'Tair_C', 'hout', 'k_WmK', ...
    'alpha_1K', 'E_MPa', 'nu', 'T0_C', 'h_mm'}];
why = reasonOf(intersect(MODEL, bad, 'stable'), label);
noTool = {};
if isempty(why) && ~isempty(H)
    sizes = in.h_mm;
    if isempty(sizes)
        sizes = elementSizes(H);
    end
    limits = [CONVERGED, BALANCED, 100, NaN];
    if ~any(strcmp(bad, 'sigma_MPa'))
        limits(4) = in.sigma_MPa;
    end
    opt = struct('h', sizes(1), 'k', in.k_WmK, 'alpha', in.alpha_1K, 'E', in.E_MPa, 'nu', in.nu, 'T0', in.T0_C, 'Tin', in.Tin_C, ...
        'hin', in.hin, 'Tout', in.Tair_C, 'hout', in.hout, 'Q', Q, 'pde', false);
    try
        for k = 1:numel(sizes)
            h = sizes(k);
            try
                opt.h = h;
                gbd.calc.shared.pace(2 * k - 1, 2 * k);
                A = solved(H, r.parts, opt);
                opt.h = 1.4 * h;
                gbd.calc.shared.pace(2 * k, 2 * k);
                B = solved(H, r.parts, opt);
            catch err
                if k == numel(sizes) || ~startsWith(err.identifier, 'gbd:calc:housing')
                    rethrow(err);
                end
                continue                        % no mesh of large elements fits: the small ones may
            end
            v = readOf(H, r, A, B, in);
            if ~v.same && ~any([v.change, v.balance, v.share, v.stress] > NEAR * limits)
                break
            end
        end
    catch err
        if ~startsWith(err.identifier, 'gbd:calc:housing')
            rethrow(err);
        end
        A = [];
        why = say('housingtherm_reason_mesh');
        warnings(end + 1) = gbd.calc.warn('housingtherm_mesh', 'h_mm', 'warning', say('housingtherm_mesh_msg'), ...
            say('housingtherm_mesh_action', label.h_mm, label.seats, label.outline));
    end
    if second && ~unknown && ~isempty(A)
        t = gbd.calc.shared.toolbox('pde');
        if t.ok
            opt.pde = true;
            P = solved(H, r.parts, opt);
        else
            noTool = {t.reason_tr, t.reason_en};
        end
    end
elseif isempty(why)
    why = say('housingtherm_reason_inputs', names(unique(bad, 'stable'), label));
end

% ---------------------------------------------------------------- results
rows = gbd.calc.row();
figures = {};
data = [];
[change, balance, share, stress, worstPair, spread] = deal(NaN);
same = false;
FEM = 'gbd.calc.housingtherm.warmHousing';
if ~isempty(A)
    s = H.seats;
    at = find(~ismember({s.role}, {'pass', 'relief'}));
    rows(end + 1) = rowOf('Tmean', {}, 'T_{m}', A.Tmean, '°C', FEM);
    rows(end + 1) = rowOf('Tmax', {}, 'T_{max}', max(A.T), '°C', FEM);
    rows(end + 1) = rowOf('Tmin', {}, 'T_{min}', min(A.T), '°C', FEM);
    rows(end + 1) = rowOf('Qair', {}, 'Q_{air}', A.Qair, 'W', FEM);
    for k = at
        name = seatName(s(k), r.seatRow(k));
        own = 1000 * in.alpha_1K * s(k).D * (A.seatT(k) - in.T0_C);
        rows = [rows, rowOf(sprintf('T%d', k), {name}, sprintf('T_{%d}', k), A.seatT(k), '°C', FEM), ...
            rowOf(sprintf('grow%d', k), {name, about(own)}, sprintf('\\Delta D_{%d}', k), 1000 * A.grow(k), 'µm', FEM), ...
            rowOf(sprintf('oval%d', k), {name}, sprintf('o_{%d}', k), 1000 * A.oval(k), 'µm', FEM)]; %#ok<AGROW>
    end
    [change, balance, share, stress] = deal(v.change, v.balance, v.share, v.stress);
    [worstPair, same, mA] = deal(v.worstPair, v.same, v.pairs);
    for k = 1:numel(mA)
        e = mA(k);
        rows = [rows, rowOf(sprintf('a%d', k), {e.name, about(1000 * e.simple)}, sprintf('\\Delta a_{%d}', k), 1000 * e.da, 'µm', FEM), ...
            rowOf(sprintf('f%d', k), {e.name}, sprintf('f_{%d}', k), e.f, 'µm', FEM), ...
            rowOf(sprintf('share%d', k), {e.name}, sprintf('p_{%d}', k), e.share, '%', 'ISO 6336-1:2019, Method C')]; %#ok<AGROW>
    end
    spread = max(A.T) - min(A.T);
    rows(end + 1) = rowOf('stress', {}, '\sigma_{v}', stress, 'MPa', FEM);
    figures = {@(ax, lang) drawField(ax, lang, A), @(ax, lang) drawSeats(ax, lang, H, A, in, r.seatRow)};
    data = @() dataOf(A);
end

% ---------------------------------------------------------------- checks and warnings
checks = gbd.calc.check();
whyMesh = why;
if same
    whyMesh = say('housingtherm_reason_same_mesh', label.h_mm);
end
add('mesh_convergence', change, CONVERGED, '%', whyMesh);
add('heat_balance', balance, BALANCED, '%', why);
whyTilt = why;
if isempty(whyTilt) && isnan(share)
    whyTilt = say('housingtherm_reason_no_pair');
    if any(strcmp(bad, 'meshes'))
        whyTilt = reasonOf({'meshes'}, label);
    end
end
add('tilt', share, 100, '%', whyTilt);
limit = NaN;
whyStress = why;
if any(strcmp(bad, 'sigma_MPa'))
    whyStress = reasonOf({'sigma_MPa'}, label);
else
    limit = in.sigma_MPa;
end
add('stress', stress, limit, 'MPa', whyStress);
if second
    apart = NaN;
    if ~isempty(P)
        apart = 100 * max(abs(P.u - B.u)) / max(abs(B.u));
        rows(end + 1) = rowOf('second', {}, 'd_{2}', apart, '%', 'Partial Differential Equation Toolbox');
    end
    whySecond = [why, noTool];
    if isempty(whySecond) && unknown
        whySecond = reasonOf({'housingtherm_second'}, label);
    end
    add('second_method', apart, 0.1, '%', whySecond);
end
state = struct();
for c = checks
    state.(c.id) = c.state;
end
if strcmp(state.mesh_convergence, 'finding')
    warn('mesh_convergence', 'h_mm', {about(change), CONVERGED}, {label.h_mm, about(h / 1.4, 'down')});
end
if same
    warn('same_mesh', 'h_mm', {}, {label.h_mm});
end
if strcmp(state.heat_balance, 'finding')
    warn('heat_balance', 'k_WmK', {about(balance)}, {label.hin, label.hout});
end
if strcmp(state.tilt, 'finding')
    e = mA(worstPair);
    warn('tilt', 'seats', {e.name, about(e.f), about(share)}, {about(spread), about(spread * e.allowed / e.f, 'down')});
end
if strcmp(state.stress, 'finding')
    warn('stress', 'seats', {about(stress), limit}, {about(spread), about(spread * limit / stress, 'down')});
end
if second && strcmp(state.second_method, 'finding')
    warn('second_method', 'housingtherm_second', {about(apart)}, {label.h_mm});
elseif ~isempty(noTool)
    warnings(end + 1) = gbd.calc.warn('housingtherm_no_toolbox', 'housingtherm_second', 'warning', noTool, ...
        say('housingtherm_no_toolbox_action', label.housingtherm_second));
end

if isempty(A)
    t = say('housingtherm_summary_none', why);
else
    [~, k] = max(A.seatT);
    t = say('housingtherm_summary', about(A.Tmean), about(spread), seatName(s(k), r.seatRow(k)), about(A.seatT(k)));
    if ~isempty(mA)
        e = mA(worstPair);
        t = strcat(t, {' '}, say('housingtherm_summary_pair', e.name, about(1000 * e.da), about(e.f)));
    end
end
out = struct('headline', gbd.calc.shared.headline(say('housingtherm_headline'), share, '%', checks, {'max', 100}), ...
    'summary_tr', t{1}, 'summary_en', t{2}, 'rows', rows, 'checks', checks, 'warnings', warnings, 'figures', {figures}, ...
    'zero_load', false);
if ~isempty(data)
    out.data = data;
    out.solution = @() struct('H', H, 'A', A);
end

    function add(id, value, limit, unit, reason)
        % A check whose reason says in words what its state means, as the report does.
        c = gbd.calc.shared.limitCheck(id, say(['housingtherm_check_' id]), value, limit, unit, 'max', reason);
        if ~strcmp(c.state, 'not_evaluated')
            text = say(['storyhousingtherm_' id '_' c.state]);
            [c.reason_tr, c.reason_en] = text{:};
        end
        checks(end + 1) = c;
    end

    function warn(id, field, msg, action)
        code = ['housingtherm_' id];
        warnings(end + 1) = gbd.calc.warn(code, field, 'warning', say([code '_msg'], msg{:}), say([code '_action'], action{:}));
    end
end

% ---------------------------------------------------------------- the housing

function [r, Q, faults] = housingOf(in, label, ids)
% The housing of the tables through the reader of the stiffness page, whose loads and masses
% this page does not have, and the heat into each of its seats. ids are the inputs both share.
F = gbd.calc.defaults(gbd.calc.housingfea.spec());
for id = ids
    F.(id{1}) = in.(id{1});
end
Q = [];
own = {'part', 'role', 'x_mm', 'y_mm', 'D_mm', 'B_mm', 'z0_mm'};
T = [];
if istable(in.seats) && all(ismember([own, {'Q_W'}], in.seats.Properties.VariableNames))
    T = in.seats(:, own);
    for name = {'Fx_N', 'Fy_N', 'Fz_N', 'Mz_Nm'}
        T.(name{1}) = nan(height(T), 1);
    end
end
F.seats = T;
part = 'prop';
if ~isempty(T) && iscellstr(T.part)
    turning = T.part(strcmp(T.role, 'roller') | strcmp(T.role, 'ring'));
    if ~isempty(turning)
        part = turning{end};
    end
end
F.masses = cell2table({part, 1, 0, 0}, 'VariableNames', {'part', 'm_kg', 'z_mm', 'Id_kgm2'});
r = gbd.calc.housingfea.readHousing(F);
faults = r.faults(~strcmp({r.faults.field}, 'masses'));
if ~isempty(T)
    filled = ~cellfun(@isempty, in.seats.part) | ~isnan(in.seats.x_mm);
    lost = find(filled & ~isfinite(in.seats.Q_W) & ~ismember(in.seats.role, {'pass', 'relief'}), 1);
    if ~isempty(lost)
        faults(end + 1) = gbd.calc.warn('housingtherm_heat', 'seats', 'warning', say('housingtherm_heat_msg', lost), ...
            say('housingtherm_heat_action', label.seats, lost));
    elseif ~isempty(r.H)
        Q = in.seats.Q_W(r.seatRow).';
        Q(isnan(Q)) = 0;                        % a hole without a bearing
    end
end
end

function A = solved(H, parts, opt)
% The solution of one mesh; the last six are kept, a changed limit needs no new one. With one
% length of its elements, opt.h, a mesh may get a flat element or leave a narrow seat without a
% face. Then lengths of 0.93 and 0.87 times opt.h are tried, as gbd.calc.housingfea.solvedWith does
% for the stiffness. The error of the last one passes on.
persistent kept
if isempty(kept)
    kept = struct('key', {}, 'A', {});
end
key = jsonencode({rmfield(H, {'meshes', 'masses'}), opt});
k = find(strcmp({kept.key}, key), 1);
if isempty(k)
    A = [];
    h = opt.h;
    for shorter = [1 0.93 0.87]
        try
            opt.h = shorter * h;
            A = gbd.calc.housingtherm.warmHousing(H, parts, opt);
            break
        catch err
            if ~startsWith(err.identifier, 'gbd:calc:housing') || strcmp(err.identifier, 'gbd:calc:housingfea:loose')
                rethrow(err);
            end
        end
    end
    if isempty(A)
        rethrow(err);
    end
    kept = [struct('key', key, 'A', A), kept(1:min(5, end))];
else
    A = kept(k).A;
end
end

function v = readOf(H, r, A, B, in)
% What the checks read from the solutions A and B of the two meshes: how far they are apart, the
% heat balance, the tilt of the worst pair of shafts and the highest stress of A.
v = struct('change', NaN, 'balance', round(100 * max(abs([A.balance, B.balance])), 6), 'share', NaN, 'stress', NaN, ...
    'worstPair', NaN, 'same', false, 'pairs', meshesOf(H, r.pair, A, in));
s = H.seats;
at = find(~ismember({s.role}, {'pass', 'relief'}));
[mA, mB] = deal(v.pairs, meshesOf(H, r.pair, B, in));
% what the housing does beyond growing evenly: the part the elements have to find
beyond = @(R, m) [R.grow(at) - in.alpha_1K * [s(at).D] * (R.Tmean - in.T0_C), ...
    [m.da] - in.alpha_1K * [m.a] * (R.Tmean - in.T0_C), [m.f] / 1000];
fine = beyond(A, mA);
if isequal(size(A.mesh.X), size(B.mesh.X)) && max(abs(A.mesh.X - B.mesh.X), [], 'all') < 1e-6
    % the walls and seats alone set the elements: the two meshes are one, their comparison says nothing
    v.same = true;
else
    v.change = 100 * max(abs(fine - beyond(B, mB))) / max([abs(fine), 0.01 * max(abs(A.grow(at)))]);
end
if ~isempty(mA)
    [v.share, v.worstPair] = max([mA.share]);
end
[near, zone] = gbd.calc.housingfea.reach(H, A.mesh);      % each zone at its own thickness
on = gbd.calc.housingfea.readable(A.mesh, false(1, size(A.mesh.X, 2)), s, near, H);
[~, more] = gbd.calc.housingfea.ribRead(H);       % the stress read at a rib is raised, as on the stiffness page
raised = 1 + (more - 1) * strcmp(gbd.calc.housingfea.zoneNames(), 'rib');
v.stress = max([0; reshape(A.stress(on), [], 1) .* reshape(raised(zone(on)), [], 1)]);
end

function h = elementSizes(H)
% The sizes of the elements [mm] in the order the page tries them, the large one first. The small
% one is that of the stiffness page: two elements to the reach of the bending at an edge of the
% shell, or what the area of the walls asks for if that is more. The large one is 2.2 times that
% (assumption of the app). On six housings, those of the T700 and the CT7-9 among them, it moves
% the diameter of a seat by up to 1.6 µm, a centre distance by up to 0.7 µm and the temperature of
% a seat by up to 0.1 K, in a third to a half of the time. With two ring gears in the housing any
% larger elements move a ring gear seat by 3 to 5 µm, so there only the small size is taken.
larger = [2.2, 1];
if nnz(strcmp({H.seats.role}, 'ring')) > 1
    larger = 1;
end
p = gbd.calc.housingfea.outlinePoints(H.outline);
walls = 2 + (H.plate > 0) + numel(H.walls) + nnz(strcmp({H.seats.role}, 'ring'));
section = polyarea(p(:, 1), p(:, 2));
area = sum(vecnorm(diff(p).')) * H.L + walls * section;
for len = [H.nose, H.back]                       % a nose with its end wall
    area = area + (len > 0) * pi * H.nose_d * (len + H.nose_d / 4);
end
h = round(2 * larger * max(sqrt(area / 3200), 0.45 * sqrt(sqrt(section / pi) * H.wall))) / 2;
end

function M = meshesOf(H, pair, A, in)
% What the warm housing does to each pair of shafts that mesh. A ring gear is left out: the
% planets centre themselves between it and the sun.
M = struct('name', {}, 'a', {}, 'da', {}, 'simple', {}, 'f', {}, 'share', {}, 'allowed', {});
s = H.seats;
for e = H.meshes
    [ka, kb] = deal(pairOf(e.a), pairOf(e.b));
    if ka(1) == 0 || kb(1) == 0 || ~isfinite(e.dir)
        continue
    end
    z = mean([s(ka).z0] + [s(ka).B] / 2);
    c = [s(kb(1)).x - s(ka(1)).x; s(kb(1)).y - s(ka(1)).y];
    [da, slopeA] = axisAt(ka, z);
    [db, slopeB] = axisAt(kb, z);
    d = abs((slopeA - slopeB).' * [cosd(e.dir); sind(e.dir)]);
    f = 1000 * d * e.width;
    q = f * e.c / (2 * e.w);
    K = 1 + q;
    if q >= 1
        K = sqrt(4 * q);
    end
    most = e.KHb - 1;                               % the q and f that use up the allowance
    if most >= 1
        most = e.KHb^2 / 4;
    end
    M(end + 1) = struct('name', {strcat(partName(e.a), {' – '}, partName(e.b))}, 'a', norm(c), 'da', (db - da).' * c / norm(c), ...
        'simple', in.alpha_1K * norm(c) * (mean(A.seatT([ka, kb])) - in.T0_C), 'f', f, ...
        'share', 100 * (K - 1) / (e.KHb - 1), 'allowed', most * 2 * e.w / e.c); %#ok<AGROW>
end

    function k = pairOf(name)
        k = [0 0];
        i = find(strcmp({s.part}, name) & pair(:, 1).' > 0, 1);
        if ~isempty(i)
            k = pair(i, :);
        end
    end

    function [d, slope] = axisAt(k, z)
        % The displacement and the slope of an axis through two seats, in x and y.
        zk = [s(k).z0] + [s(k).B] / 2;
        slope = (A.q(1:2, k(2)) - A.q(1:2, k(1))) / diff(zk);
        d = A.q(1:2, k(1)) + slope * (z - zk(1));
    end
end

% ---------------------------------------------------------------- texts

function r = rowOf(id, args, symbol, value, unit, source)
key = regexprep(id, '\d+$', '');
name = say(['housingtherm_row_' key], args{1:min(1, end)});
r = gbd.calc.row(id, name, symbol, value, unit, say(['housingtherm_m_' key], args{2:end}), source);
end

function t = seatName(s, row)
% The name of a seat, with its row of the table.
t = say('housingtherm_seat', partName(s.part), {gbd.ui.str(['housingfea_role_' s.role], 'tr'), ...
    gbd.ui.str(['housingfea_role_' s.role], 'en')}, row);
end

function t = partName(value)
t = {gbd.ui.str(['housingfea_part_' value], 'tr'), gbd.ui.str(['housingfea_part_' value], 'en')};
end

function why = reasonOf(ids, label)
% The reason of a check whose inputs ids are at fault, {} for none.
why = {};
if ~isempty(ids)
    why = say('housingtherm_reason_inputs', names(ids, label));
end
end

function t = names(ids, label)
t = {strjoin(cellfun(@(id) label.(id){1}, ids, 'UniformOutput', false), ', '), ...
    strjoin(cellfun(@(id) label.(id){2}, ids, 'UniformOutput', false), ', ')};
end

function t = about(x, way)
% x to three significant digits in both languages, rounded the way given.
if nargin < 2
    way = 'nearest';
end
t = {gbd.ui.fmt(x, 'tr', 'Significant', 3, 'Round', way), gbd.ui.fmt(x, 'en', 'Significant', 3, 'Round', way)};
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end

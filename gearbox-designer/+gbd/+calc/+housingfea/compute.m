function out = compute(in, coarser)
%COMPUTE A gearbox housing by finite elements: how stiff it holds the bearings, what its
%   deformation does to the gear meshes, its stress and its natural frequencies.
%   out = gbd.calc.housingfea.compute(in) follows the calculator contract
%   (gbd.calc.validateOut) for the inputs in of gbd.calc.housingfea.spec.
%   out = gbd.calc.housingfea.compute(in, coarser) takes the second mesh coarser times as
%   coarse in place of 1.4 times.
%
%   The tables are read by gbd.calc.housingfea.readHousing, which builds the CAD housing;
%   gbd.calc.housingfea.housingFea solves it with elements of the size h and, for both kinds of
%   support, of 1.4 h. No toolbox is needed. Unit loads give the compliance of all seats, so
%   the loads of the table only combine what is solved. The radial force of a roller bearing
%   presses on the loaded half of its seat, falling off as the cosine
%   (gbd.calc.housingfea.bearingPressure); thrust and ring torque act evenly on theirs.
%     seat stiffness   1/the largest compliance of the seat in its radial plane, beside it the
%                      estimate of thin tube and annular plate (handStiffness); along the axis
%                      for a four-point bearing
%     mesh misalignment f   slope of a shaft: the difference of the displacements of its two
%                      outer roller seats over their distance; of a ring gear: the rotation of
%                      its seat. The difference of the two slopes along the direction of the
%                      tooth force (planets in a ring: its size, some planet meets it) times
%                      the face width
%     K_Hβ,g           by ISO 6336-1 Method C from f alone, q = |f| c_γβ/(2 F_m/b):
%                      1 + q for q < 1, else sqrt(4 q). f and F_m grow alike with K_A K_v, so
%                      that the line load F_t K_γ/b of the seats' loads is taken
%     stress           von Mises, read at least a wall thickness away from inner corners, seats
%                      and the support (gbd.calc.housingfea.readable), the larger of the two
%                      meshes, S = R_p0.2/(C_f σ_v)
%     natural frequencies   the housing with the masses its bearings carry
%   Checks: mesh_convergence (seat stiffnesses and frequencies of the two meshes at most 8 %
%   apart: the error falls with the square of h, so that what is left in the fine mesh is
%   about as large as this difference), mesh_tilt (the share of the sizing's allowance K_Hβ - 1 that the housing uses, at
%   most 100 %), yield (S at least S_min), resonance (the distance of the six lowest natural
%   frequencies from one and two blade passings, the propeller's and the shafts' turns, at
%   least margin_pct). The note housingfea_support says how far the results move with the
%   other support. The headline is the largest misalignment [µm]. Every text comes from
%   data/strings/housingfea.csv.

CONVERGED = 8;              % % between the two meshes (assumption of the app)
MODES = 6;
if nargin < 2
    coarser = 1.4;
end
S = gbd.calc.housingfea.spec();
label = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
end

% ---------------------------------------------------------------- inputs
isTable = strcmp({S.inputs.type}, 'table');
[warnings, bad] = gbd.calc.shared.checkInputs(in, S, {S.inputs(~isTable).id});
SIZES = {'L_mm', 'nose_mm', 'back_mm', 'nose_d_mm', 'joint_mm', 'plate_mm', 'wall_mm'};
MODEL = [{'outline'}, SIZES, {'walls', 'seats', 'masses', 'E_MPa', 'nu', 'rho_kgm3', 'housingfea_support', 'h_mm'}];
r = struct('H', [], 'pair', []);
if ~any(ismember(SIZES, bad))
    r = gbd.calc.housingfea.readHousing(in);
    warnings = [warnings, r.faults, r.notes];
    bad = [bad, setdiff(unique({r.faults.field}), bad)];
end
H = r.H;
why = @(ids) inputReason(bad, ids, label);

number = @(id) numberOr(in, id, bad);

% ---------------------------------------------------------------- the finite elements
R = [];
whyFea = why(MODEL);
if isempty(whyFea) && isempty(H)
    whyFea = say('housingfea_reason_geometry');
end
h = NaN;
if isempty(whyFea)
    [h, least] = elementSize(H);
    if ~isempty(in.h_mm)
        if in.h_mm < least
            warnings(end + 1) = gbd.calc.warn('housingfea_fine', 'h_mm', 'info', ...
                say('housingfea_fine_msg', in.h_mm, above(least)), say('housingfea_fine_action', label.h_mm, above(least)));
        end
        h = max(in.h_mm, least);
    end
    [R, stopped] = solved(r, in, h, coarser, MODES);
    if isempty(R)
        whyFea = say('housingfea_reason_mesh');
        warnings(end + 1) = warnOf('housingfea_mesh', 'h_mm', {stopped}, {label.h_mm, label.seats, label.outline});
    end
end

% ---------------------------------------------------------------- what the loads do
rows = gbd.calc.row();
[change, share, safety, margin, worstTilt] = deal(NaN);
figures = {};
zeroLoad = false;
own = 'gbd.calc.housingfea.housingFea';
support = say(['choice_housingfea_support_' char(textOr(in.housingfea_support, 'rim'))]);
if ~isempty(R)
    seats = H.seats(R.at);
    names = arrayfun(@(k) seatName(H.seats(k), r.seatRow(k)), R.at, 'UniformOutput', false);
    Q = zeros(6, numel(seats));
    F = vertcat(seats.F).';
    Q([1 2 3 6], :) = F .* [1; 1; 1; 1000];
    zeroLoad = ~any(Q(:));
    A = respond(R.fine, Q, H, R.at, r.pair);
    B = respond(R.coarse, Q, H, R.at, r.pair);
    C = respond(R.other, Q, H, R.at, r.pair);
    rollers = find(strcmp({seats.role}, 'roller'));

    change = 100 * max(abs([A.k ./ B.k, A.f ./ B.f] - 1));   % a ring seat has no k: NaN
    hand = gbd.calc.housingfea.handStiffness(H, in.E_MPa, in.nu);
    for k = 1:numel(seats)
        if strcmp(seats(k).role, 'roller')
            rows = [rows, ...
                rowOf(sprintf('k%d', k), 'k', names{k}, sprintf('k_{%d}', k), A.k(k) / 1000, 'N/µm', own), ...
                rowOf(sprintf('hand%d', k), 'hand', names{k}, sprintf('k_{h%d}', k), min(hand(R.at(k), :)) / 1000, ...
                'N/µm', 'gbd.calc.housingfea.handStiffness')]; %#ok<AGROW>
        elseif strcmp(seats(k).role, 'qj')
            rows(end + 1) = rowOf(sprintf('k%d', k), 'kz', names{k}, sprintf('k_{z%d}', k), A.k(k) / 1000, ...
                'N/µm', own); %#ok<AGROW>
        end
    end
    for k = 1:numel(seats)
        rows = [rows, ...
            rowOf(sprintf('u%d', k), 'u', names{k}, sprintf('\\delta_{%d}', k), 1000 * A.u(k), 'µm', own), ...
            rowOf(sprintf('t%d', k), 'tilt', names{k}, sprintf('\\vartheta_{%d}', k), 1000 * A.tilt(k), ...
            'mrad', own)]; %#ok<AGROW>
    end

    % the meshes
    K = [];
    for k = 1:numel(H.meshes)
        e = H.meshes(k);
        q = abs(A.f_um(k)) * e.c / (2 * e.w);
        K(k) = 1 + q; %#ok<AGROW>
        if q >= 1
            K(k) = sqrt(4 * q); %#ok<AGROW>
        end
        pairName = say('housingfea_pair', part(e.a), part(e.b));
        rows = [rows, rowOf(sprintf('f%d', k), 'f', pairName, sprintf('f_{%d}', k), A.f_um(k), 'µm', own), ...
            rowOf(sprintf('KHb%d', k), 'KHb', pairName, sprintf('K_{H\\beta,g%d}', k), K(k), '–', ...
            'ISO 6336-1:2019, 7.5')]; %#ok<AGROW>
    end
    if ~isempty(K)
        [worstTilt, worst] = max(abs(A.f_um));
        [share, worstK] = max(100 * (K - 1) ./ ([H.meshes.KHb] - 1));
        rows(end + 1) = rowOf('share', 'share', {'', ''}, '(K_{H\beta,g} - 1)/(K_{H\beta} - 1)', share, '%', ...
            'ISO 6336-1:2019, 7.5');
    end

    % the stress
    sigma = max(A.sigma, B.sigma);
    if isempty(why({'Rp_MPa', 'Cf', 'Smin'}))
        safety = in.Rp_MPa / (in.Cf * sigma);
    end
    rows = [rows, rowOf('sigma', 'sigma', {'', ''}, '\sigma_{v}', sigma, 'MPa', own), ...
        rowOf('sigma_change', 'sigma_change', {'', ''}, '\Delta\sigma_{v}', 100 * (A.sigma / B.sigma - 1), '%', own), ...
        rowOf('u_max', 'u_max', {'', ''}, '\delta_{max}', A.u_max, 'mm', own)];
    if isfinite(safety)
        rows(end + 1) = rowOf('S', 'S', {'', ''}, 'S', safety, '–', own);
    end

    % the natural frequencies
    for k = 1:numel(A.f)
        rows(end + 1) = gbd.calc.row(sprintf('mode%d', k), say('housingfea_row_mode', k), sprintf('f_{n%d}', k), ...
            A.f(k), 'Hz', modeText(A, k), own); %#ok<AGROW>
    end
    x = excitations(in, bad);
    if isempty(why({'nprop_rpm', 'blades', 'nin_rpm', 'nmid_rpm', 'margin_pct'}))
        D = 100 * abs(A.f(:) ./ [x.f] - 1);
        margin = min(D(:));
        [mode, exc] = find(D == margin, 1);
    end
    for k = 1:numel(x)
        rows(end + 1) = gbd.calc.row(sprintf('exc%d', k), x(k).name, sprintf('f_{x%d}', k), x(k).f, 'Hz', ...
            say('housingfea_m_exc'), 'f = n/60'); %#ok<AGROW>
    end
    for k = find(isfinite([H.meshes.f]))
        rows(end + 1) = rowOf(sprintf('fm%d', k), 'fm', say('housingfea_pair', part(H.meshes(k).a), part(H.meshes(k).b)), ...
            sprintf('f_{m%d}', k), H.meshes(k).f, 'Hz', 'f = z n/60'); %#ok<AGROW>
    end
    rows = [rows, rowOf('mass', 'mass', {'', ''}, 'm', R.fine.mass, 'kg', 'gbd.cad.part.housing'), ...
        rowOf('h', 'h', {'', ''}, 'h', h, 'mm', own), ...
        rowOf('nodes', 'nodes', {'', ''}, 'n', R.fine.nodes, '–', own), ...
        rowOf('change', 'change', {'', ''}, '\Delta_{mesh}', change, '%', own), ...
        rowOf('balance', 'balance', {'', ''}, '\Delta_{F}', 100 * R.fine.case.balance, '%', own)];
    figures = {@(ax, lang) drawHousing(ax, lang, R.fine.mesh, A, 'load'), ...
        @(ax, lang) drawFrequencies(ax, lang, A.f, x, number('margin_pct'), [H.meshes.f]), ...
        @(ax, lang) drawHousing(ax, lang, R.fine.mesh, A, 'mode')};
end

% ---------------------------------------------------------------- checks and warnings
limit = @gbd.calc.shared.limitCheck;
SPEEDS = {'nprop_rpm', 'blades', 'nin_rpm', 'nmid_rpm', 'margin_pct'};
checks = [limit('mesh_convergence', say('housingfea_check_mesh_convergence'), change, CONVERGED, '%', 'max', whyFea), ...
    limit('mesh_tilt', say('housingfea_check_mesh_tilt'), share, 100, '%', 'max', ...
    orElse(whyFea, why({'meshes'}))), ...
    limit('yield', say('housingfea_check_yield'), safety, number('Smin'), '–', 'min', ...
    orElse(whyFea, why({'Rp_MPa', 'Cf', 'Smin'})), zeroLoad), ...
    limit('resonance', say('housingfea_check_resonance'), margin, number('margin_pct'), '%', 'min', ...
    orElse(whyFea, why(SPEEDS)))];
if ~isempty(R)
    if strcmp(checks(1).state, 'finding')
        warnings(end + 1) = warnOf('housingfea_convergence', 'h_mm', {h, coarser * h, short(change), CONVERGED}, ...
            {label.h_mm, below(max(h / 1.4, least))});
    end
    if strcmp(checks(2).state, 'finding')
        e = H.meshes(worstK);
        warnings(end + 1) = warnOf('housingfea_tilt', 'wall_mm', {part(e.a), part(e.b), short(abs(A.f_um(worstK))), ...
            digits3(K(worstK)), e.KHb}, {label.wall_mm, short(abs(A.f_um(worstK)))});
    end
    if strcmp(checks(3).state, 'finding')
        warnings(end + 1) = warnOf('housingfea_yield', 'wall_mm', {short(sigma), digits3(safety), in.Smin}, ...
            {label.wall_mm, above(in.wall_mm * sqrt(in.Smin / safety))});
    end
    if strcmp(checks(4).state, 'finding')
        warnings(end + 1) = warnOf('housingfea_resonance', 'wall_mm', {mode, short(A.f(mode)), x(exc).name, ...
            short(x(exc).f), short(margin), in.margin_pct}, {label.wall_mm, support});
    end
    if A.u_max > in.wall_mm / 2
        warnings(end + 1) = warnOf('housingfea_large', 'wall_mm', {short(A.u_max), in.wall_mm}, {label.wall_mm});
    end
    other = say(['choice_housingfea_support_' R.otherSupport]);
    range = @(a, b) say('housingfea_from_to', short(a), short(b));
    [~, softest] = min(A.k(rollers));
    softest = rollers(softest);
    t = say('housingfea_support_msg', support, other, range(B.f(1), C.f(1)), ...
        range(B.k(softest) / 1000, C.k(softest) / 1000), names{softest});
    if ~isempty(H.meshes)
        t = strcat(t, {' '}, say('housingfea_support_tilt', range(max(abs(B.f_um)), max(abs(C.f_um)))));
    end
    warnings(end + 1) = gbd.calc.warn('housingfea_support_note', 'housingfea_support', 'info', t, ...
        say('housingfea_support_action', label.housingfea_support));
end

% ---------------------------------------------------------------- headline and summary
out.headline = gbd.calc.shared.headline(say('housingfea_headline'), worstTilt, 'µm', checks);
if isempty(R)
    t = say('housingfea_summary_none', whyFea);
else
    t = say('housingfea_summary', short(A.f(1)), short(sigma));
    if isfinite(worstTilt)
        e = H.meshes(worst);
        t = strcat(say('housingfea_summary_tilt', short(worstTilt), part(e.a), part(e.b)), {' '}, t);
    end
end
out.summary_tr = t{1};
out.summary_en = t{2};
out.rows = rows;
out.checks = checks;
out.warnings = warnings;
out.figures = figures;
if ~isempty(R)
    out.data = @() ownData(R.fine.mesh, A, names);
end
out.zero_load = zeroLoad;
end

% ---------------------------------------------------------------- the finite elements

function [R, stopped] = solved(r, in, h, coarser, modes)
% The results: fine (elements h) and coarse (coarser h) with the support asked for, other
% (coarse, the other support), at (the seats of the table that are bearings or ring seats).
% [] when a mesh cannot be made or solved, stopped then the reason. The last three
% housings are kept: a new load, speed or strength needs no new solution.
persistent kept
H = r.H;
at = find(~ismember({H.seats.role}, {'pass', 'relief'}));
supports = {'rim', 'pads'};
if strcmp(in.housingfea_support, 'pads')
    supports = supports([2 1]);
end
seats = H.seats(at);
F = vertcat(seats.F).';
is = @(role) strcmp({seats.role}, role);
asked = [is('roller'); is('roller'); is('qj'); false(2, numel(at)); is('ring')];
asked([1 2 3 6], :) = asked([1 2 3 6], :) | F ~= 0;
key = {rmfield(H, {'seats', 'meshes'}), rmfield(H.seats, 'F'), in.E_MPa, in.nu, in.rho_kgm3, supports, h, coarser, asked};
stopped = {'', ''};
for k = 1:numel(kept)
    if isequal(kept(k).key, key)
        R = kept(k).R;
        kept = kept([k, 1:k - 1, k + 1:end]);
        return
    end
end
opt = struct('E', in.E_MPa, 'nu', in.nu, 'rho', in.rho_kgm3 * 1e-12, 'z', 0, 'outline', H.outline, ...
    'wall', H.wall, 'supports', {supports}, 'rigid', carried(H, at, r.pair), 'modes', modes, ...
    'asked', asked, 'pressed', is('roller'), 'h', coarser * h);
try
    coarse = gbd.calc.housingfea.housingFea(r.parts, seats, opt);
    [opt.h, opt.supports] = deal(h, supports(1));
    fine = gbd.calc.housingfea.housingFea(r.parts, seats, opt);
catch err
    R = [];
    stopped = {err.message, err.message};
    return
end
R = struct('fine', fine, 'coarse', coarse, 'other', coarse, 'at', at, 'otherSupport', supports{2});
R.coarse.case = coarse.case(1);
R.other.case = coarse.case(2);
for name = {'fine', 'coarse'}
    q = R.(name{1});
    q.on = gbd.calc.housingfea.readable(q.mesh, q.case.held, seats, H.wall);
    q.mass = sum([r.parts.mass_kg]) * in.rho_kgm3 / (gbd.cad.material('a357').rho * 1e9);
    R.(name{1}) = q;
end
R.other.on = R.coarse.on;
kept = [struct('key', {key}, 'R', R), kept];
kept = kept(1:min(end, 3));
end

function rigid = carried(H, at, pair)
% The masses of the table as gbd.calc.housingfea.housingFea takes them: on a shaft a mass moves
% across the axis with the straight line through its two outer roller seats, along it with
% its four-point bearing (or not at all); a mass on a ring seat moves with that seat.
rigid = struct('m', {}, 'g', {});
S = numel(at);
column = zeros(1, numel(H.seats));
column(at) = 1:S;
for e = H.masses
    own = find(strcmp({H.seats.part}, e.part));
    ring = own(strcmp({H.seats(own).role}, 'ring'));
    m = e.m / 1000;                                          % t
    if ~isempty(ring)
        for d = 1:3
            add(m, 6 * (column(ring(1)) - 1) + d, 1);
        end
        continue
    end
    two = pair(own(find(pair(own, 1), 1)), :);
    mid = [H.seats(two).z0] + [H.seats(two).B] / 2;
    s = (e.z - mid(1)) / diff(mid);
    for d = 1:2
        i = 6 * (column(two) - 1) + d;
        add(m, i, [1 - s, s]);
        add(e.Id * 1000, i, [-1 1] / diff(mid));             % kg m² = 1000 t mm²
    end
    qj = own(strcmp({H.seats(own).role}, 'qj'));
    if ~isempty(qj)
        add(m, 6 * (column(qj(1)) - 1) + 3, 1);
    end
end

    function add(m, i, g)
        if m > 0
            v = zeros(6 * S, 1);
            v(i) = g;
            rigid(end + 1) = struct('m', m, 'g', v);
        end
    end
end

function A = respond(R, Q, H, at, pair)
% The results of one model R under the loads Q (6xS): per seat k, the radial stiffness
% (axial for a four-point bearing) [N/mm], u, the displacement in the same direction [mm], and
% tilt [rad]; per mesh f_um; the displacements U of the half and of its mirror image, the
% largest of them, the stress of both, its largest value sigma that can be read and the half
% worst that has it; the modes.
c = R.case;
C = c.C;
C(isnan(C)) = 0;
S = size(Q, 2);
a = zeros(9, S);                                 % a roller presses on one half of its seat
for i = find(strcmp({H.seats(at).role}, 'roller'))
    a(:, i) = gbd.calc.housingfea.bearingPressure(Q(1, i), Q(2, i));
    Q(1:2, i) = 0;
end
q = reshape(C * Q(:) + c.Cp * a(:), 6, []);
[A.k, A.u, A.tilt] = deal(NaN(1, S));
for i = 1:S
    ii = 6 * (i - 1) + (1:2);
    A.u(i) = hypot(q(1, i), q(2, i));
    switch H.seats(at(i)).role
        case 'roller'
            A.k(i) = 1 / max(eig((C(ii, ii) + C(ii, ii).') / 2));
        case 'qj'
            A.k(i) = 1 / C(ii(1) + 2, ii(1) + 2);
            A.u(i) = abs(q(3, i));
    end
    A.tilt(i) = hypot(q(4, i), q(5, i));
end
column = zeros(1, numel(H.seats));
column(at) = 1:S;
A.f_um = zeros(1, 0);
for e = H.meshes
    d = slope(e.a) - slope(e.b);
    f = norm(d);
    if isfinite(e.dir) && ~isRing(e.b)
        f = d * [cosd(e.dir); sind(e.dir)];
    end
    A.f_um(end + 1) = 1000 * e.width * f;
end
part = cell(1, 2);
for i = 1:2
    part{i} = double(c.U{i}) * (c.map{i} * Q(:)) + double(c.Up{i}) * (c.mapp{i} * a(:));
end
A.U = {part{1} + part{2}, part{1} - part{2}};       % the second as the half x >= 0 sees it
A.u_max = max(cellfun(@(u) max(vecnorm(reshape(u, [], 3).')), A.U));
sigma = [0 0];
for i = 1:2
    s = gbd.calc.housingfea.stresses(R.mesh, A.U{i}, R.E, R.nu);
    A.stress{i} = s(:, 7);
    sigma(i) = max(s(R.on, 7));
end
[A.sigma, A.worst] = max(sigma);
[A.f, A.share, A.side] = deal(c.f, c.share, c.side);
A.shape = c.shape(:, 1);

    function d = slope(name)
        own = find(strcmp({H.seats.part}, name));
        if isRing(name)
            j = column(own(strcmp({H.seats(own).role}, 'ring')));
            d = [q(5, j(1)), -q(4, j(1))];
        else
            two = pair(own(find(pair(own, 1), 1)), :);
            mid = [H.seats(two).z0] + [H.seats(two).B] / 2;
            d = (q(1:2, column(two(2))) - q(1:2, column(two(1)))).' / diff(mid);
        end
    end

    function tf = isRing(name)
        tf = any(strcmp({H.seats.part}, name) & strcmp({H.seats.role}, 'ring'));
    end
end

function [h, least] = elementSize(H)
% The element size the tool takes for the housing H and the least it accepts [mm]
% (assumptions of the app: elements shorter than half the reach of the edge bending, longer
% where the half would get more than about 45 000 nodes and take over a minute; the least
% takes some minutes).
p = gbd.calc.housingfea.outlinePoints(H.outline);
walls = 2 + (H.plate > 0) + numel(H.walls) + nnz(strcmp({H.seats.role}, 'ring'));
section = polyarea(p(:, 1), p(:, 2));
area = sum(vecnorm(diff(p).')) * H.L + walls * section;
for len = [H.nose, H.back]                       % a nose with its end wall
    area = area + (len > 0) * pi * H.nose_d * (len + H.nose_d / 4);
end
bend = sqrt(sqrt(section / pi) * H.wall);        % how far the bending at an edge of the shell reaches
h = round(2 * max(sqrt(area / 3200), 0.45 * bend)) / 2;
least = h / 1.5;
end

function x = excitations(in, bad)
% What may excite the housing: the turns of propeller and shafts, blade passing and twice it.
x = struct('name', {}, 'f', {});
ok = @(id) ~any(strcmp(bad, id)) && ~isempty(in.(id));
if ok('nprop_rpm')
    x(end + 1) = struct('name', {say('housingfea_exc_prop')}, 'f', in.nprop_rpm / 60);
    if ok('blades')
        x(end + 1) = struct('name', {say('housingfea_exc_blade')}, 'f', in.blades * in.nprop_rpm / 60);
        x(end + 1) = struct('name', {say('housingfea_exc_blade2')}, 'f', 2 * in.blades * in.nprop_rpm / 60);
    end
end
if ok('nin_rpm')
    x(end + 1) = struct('name', {say('housingfea_exc_input')}, 'f', in.nin_rpm / 60);
end
if ok('nmid_rpm')
    x(end + 1) = struct('name', {say('housingfea_exc_mid')}, 'f', in.nmid_rpm / 60);
end
end

% ---------------------------------------------------------------- texts and values

function r = rowOf(id, key, name, symbol, value, unit, source)
% A result row: label housingfea_row_<key> with the name of its seat or mesh, method
% housingfea_m_<key>.
r = gbd.calc.row(id, say(['housingfea_row_' key], name), symbol, value, unit, say(['housingfea_m_' key]), source);
end

function t = modeText(A, k)
% Which way the masses move in mode k, by the share of the moving mass.
[s, d] = max(A.share(:, k));
side = say(sprintf('housingfea_side_%d', A.side(k)));
if s < 0.1
    t = say('housingfea_m_mode_local', side);
else
    axis = {'x', 'y', 'z'};
    t = say('housingfea_m_mode', axis{d}, short(100 * s), side);
end
end

function t = seatName(s, row)
t = say('housingfea_seat', row, part(s.part), {gbd.ui.str(['housingfea_role_' s.role], 'tr'), ...
    gbd.ui.str(['housingfea_role_' s.role], 'en')});
end

function t = part(value)
t = {gbd.ui.str(['housingfea_part_' value], 'tr'), gbd.ui.str(['housingfea_part_' value], 'en')};
end

function w = warnOf(code, field, msgArgs, actionArgs)
w = gbd.calc.warn(code, field, 'warning', say([code '_msg'], msgArgs{:}), say([code '_action'], actionArgs{:}));
end

function why = inputReason(bad, ids, label)
% The reason {tr, en} of a result that needs the inputs ids, naming those at fault; {} when
% none is.
hit = ids(ismember(ids, bad));
why = {};
if isempty(hit)
    return
end
of = @(j) strjoin(cellfun(@(id) label.(id){j}, hit, 'UniformOutput', false), ', ');
why = say('housingfea_reason_inputs', {of(1), of(2)});
end

function a = orElse(a, b)
% The first reason, else the second one.
if isempty(a)
    a = b;
end
end

function x = numberOr(in, id, bad)
x = NaN;
if ~any(strcmp(bad, id))
    x = in.(id);
end
end

function t = textOr(x, default)
t = default;
if (ischar(x) || isstring(x)) && any(strcmp(x, {'rim', 'pads'}))
    t = x;
end
end

function t = below(x)
t = {gbd.ui.fmt(x, 'tr', 'Significant', 3, 'Round', 'down'), gbd.ui.fmt(x, 'en', 'Significant', 3, 'Round', 'down')};
end

function t = above(x)
t = {gbd.ui.fmt(x, 'tr', 'Significant', 3, 'Round', 'up'), gbd.ui.fmt(x, 'en', 'Significant', 3, 'Round', 'up')};
end

function t = short(x)
% A result in words, in both languages: two significant digits, three from 100 on.
n = 2 + (abs(x) >= 100) + (abs(x) >= 1000);
t = {gbd.ui.fmt(x, 'tr', 'Significant', n), gbd.ui.fmt(x, 'en', 'Significant', n)};
end

function t = digits3(x)
t = {gbd.ui.fmt(x, 'tr', 'Significant', 3), gbd.ui.fmt(x, 'en', 'Significant', 3)};
end

function t = say(key, varargin)
% A dictionary text in both languages ({tr, en}), filled (gbd.calc.shared.say).
t = gbd.calc.shared.say(key, varargin{:});
end

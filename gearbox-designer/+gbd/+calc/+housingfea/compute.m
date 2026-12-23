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
%                      A mesh of the propeller shaft whose carrier or gear sits on crowned
%                      splines (cpl_type) has the tilt that the friction of the loaded splines
%                      passes on (gbd.calc.housingfea.tiltThrough); the misalignment it would have
%                      on a rigid shaft stands beside it
%     crown            the parabolic crown of the teeth that helps most against that tilt, and
%                      the K_Hβ with it; the planets have one crown for the sun and the ring
%                      (gbd.calc.housingfea.correction). SHr and SFr are the safety factors
%                      against pitting and tooth root breakage that are left with it. A mesh of
%                      two shafts can have a helix correction instead, which leaves the whole
%                      safety for the load it is made for: its SHr and SFr are without any
%                      correction
%     K_Hβ,g           by ISO 6336-1 Method C from f alone, q = |f| c_γβ/(2 F_m/b):
%                      1 + q for q < 1, else sqrt(4 q). f and F_m grow alike with K_A K_v, so
%                      that the line load F_t K_γ/b of the seats' loads is taken
%     stress           von Mises, read at least a wall thickness away from inner corners, seats
%                      and the support (gbd.calc.housingfea.readable), the larger of the two
%                      meshes, S = R_p0.2/(C_f σ_v)
%     natural frequencies   the housing with the masses its bearings carry
%   Checks: mesh_convergence (seat stiffnesses, frequencies and the largest tilt of the two meshes at most 8 %
%   apart: the error falls with the square of h, so that what is left in the fine mesh is
%   about as large as this difference), mesh_tilt (the share of the sizing's allowance K_Hβ - 1 that the housing uses, at
%   most 100 %), coupling_tilt (with crowned splines: the largest angle one of them has to take,
%   at most cpl_angle_mrad), yield (S at least S_min), resonance (the distance of the six
%   lowest natural frequencies from one and two blade passings, the propeller's and the shafts'
%   turns, at least margin_pct), and with safety factors in the table meshes teeth (the least of
%   what is left of them with the correction, over what is asked for, at least 1). The note housingfea_support says how far the results move with the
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
SIZES = {'joint_thread', 'L_mm', 'nose_mm', 'back_mm', 'nose_d_mm', 'joint_mm', 'plate_mm', ...
    'wall_mm', 'rib_n', 'rib_t_mm', 'rib_L_mm'};
MODEL = [{'outline'}, SIZES, {'walls', 'seats', 'masses', 'E_MPa', 'nu', 'rho_kgm3', 'housingfea_support', 'h_mm'}];
JOINT = {'cpl_type', 'cpl_T_Nm', 'cpl_n', 'cpl_z1_mm', 'cpl_z2_mm', 'cpl_mu'};
if ~any(strcmp(bad, 'cpl_type')) && ~strcmp(in.cpl_type, 'none')
    need = JOINT(2:5);                              % a gear needs neither the planets nor two places
    if strcmp(in.cpl_type, 'gear')
        need = JOINT(2);
    end
    for id = need(cellfun(@(id) isempty(in.(id)), need))
        bad{end + 1} = id{1}; %#ok<AGROW>
        warnings(end + 1) = warnOf('housingfea_joint_missing', id{1}, {label.(id{1})}, {label.(id{1}), label.cpl_type}); %#ok<AGROW>
    end
    if all(ismember({'cpl_z1_mm', 'cpl_z2_mm'}, need)) && ~any(ismember({'cpl_z1_mm', 'cpl_z2_mm'}, bad)) ...
            && in.cpl_z2_mm <= in.cpl_z1_mm
        bad{end + 1} = 'cpl_z2_mm';
        warnings(end + 1) = warnOf('housingfea_joint_order', 'cpl_z2_mm', {in.cpl_z1_mm, in.cpl_z2_mm}, {label.cpl_z2_mm});
    end
end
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
[change, share, safety, margin, worstTilt, joint, teeth] = deal(NaN);
whyJoint = {};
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
    J = [];
    whyJoint = why(JOINT);
    if isempty(whyJoint) && ~strcmp(in.cpl_type, 'none')
        J = struct('type', in.cpl_type, 'T', in.cpl_T_Nm, 'mu', in.cpl_mu, 'n', in.cpl_n, 'z1', in.cpl_z1_mm, 'z2', in.cpl_z2_mm);
        if strcmp(J.type, 'gear')
            J.n = 1;
        end
    end
    A = respond(R.fine, Q, H, R.at, r.pair, J);
    B = respond(R.coarse, Q, H, R.at, r.pair, J);
    C = respond(R.other, Q, H, R.at, r.pair, J);
    rollers = find(strcmp({seats.role}, 'roller'));

    [~, far] = max(abs(A.f_rigid));                          % the tilt of the worst mesh as well
    change = 100 * max(abs([A.k ./ B.k, A.f ./ B.f, A.f_rigid(far) ./ B.f_rigid(far)] - 1));   % a ring seat has no k: NaN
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
    T = corrections(H, A.f_um, number('SH_min'), number('SF_min'));
    judged = 1:numel(H.meshes);
    if ~isempty(whyJoint)
        judged = [];                                % their tilt hangs on the joint
    end
    for k = judged
        e = H.meshes(k);
        q = abs(A.f_um(k)) * e.c / (2 * e.w);
        K(k) = 1 + q; %#ok<AGROW>
        if q >= 1
            K(k) = sqrt(4 * q); %#ok<AGROW>
        end
        mates = matesOf(e);
        pairName = say('housingfea_pair', mates{:});
        rows = [rows, rowOf(sprintf('f%d', k), 'f', pairName, sprintf('f_{%d}', k), A.f_um(k), 'µm', own), ...
            rowOf(sprintf('KHb%d', k), 'KHb', pairName, sprintf('K_{H\\beta,g%d}', k), K(k), '–', ...
            'ISO 6336-1:2019, 7.5')]; %#ok<AGROW>
        rows = [rows, rowOf(sprintf('crown%d', k), 'crown', pairName, sprintf('C_{\\beta,%d}', k), T(k).crown, 'µm', ...
            'gbd.calc.housingfea.correction'), rowOf(sprintf('KHc%d', k), 'KHc', pairName, ...
            sprintf('K_{H\\beta,c%d}', k), T(k).K, '–', 'gbd.calc.housingfea.crownedLoad')]; %#ok<AGROW>
        if isfinite(T(k).SH)
            kept = 'kept';
            if T(k).planets
                kept = 'crowned';
            end
            rows = [rows, rowOf(sprintf('SHr%d', k), ['SH_' kept], pairName, sprintf('S_{H,r%d}', k), T(k).SH, '–', ...
                'gbd.calc.housingfea.correction'), rowOf(sprintf('SFr%d', k), ['SF_' kept], pairName, ...
                sprintf('S_{F,r%d}', k), T(k).SF, '–', 'gbd.calc.housingfea.correction')]; %#ok<AGROW>
        end
        if A.floats(k)
            rows(end + 1) = rowOf(sprintf('fr%d', k), 'fr', pairName, sprintf('f_{r%d}', k), A.f_rigid(k), 'µm', own); %#ok<AGROW>
        end
    end
    if ~isempty(K)
        [worstTilt, worst] = max(abs(A.f_um));
        [share, worstK] = max(100 * (K - 1) ./ ([H.meshes.KHb] - 1));
        teeth = min([T.score]);                           % NaN without any safety factor
        rows(end + 1) = rowOf('share', 'share', {'', ''}, '(K_{H\beta,g} - 1)/(K_{H\beta} - 1)', share, '%', ...
            'ISO 6336-1:2019, 7.5');
    end

    if ~isempty(A.float)
        joint = 1000 * A.float.joint;
        rows = [rows, rowOf('joint', 'joint', {'', ''}, '\vartheta_{s}', joint, 'mrad', own), ...
            rowOf('Mfr', 'Mfr', {'', ''}, 'M_{\mu}', A.float.M, 'N·m', 'gbd.calc.housingfea.tiltThrough')];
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
        rows(end + 1) = rowOf(sprintf('fm%d', k), 'fm', say('housingfea_pair', matesOf(H.meshes(k), 1), matesOf(H.meshes(k), 2)), ...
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
    orElse(whyFea, orElse(why({'meshes'}), whyJoint))), ...
    limit('yield', say('housingfea_check_yield'), safety, number('Smin'), '–', 'min', ...
    orElse(whyFea, why({'Rp_MPa', 'Cf', 'Smin'})), zeroLoad), ...
    limit('resonance', say('housingfea_check_resonance'), margin, number('margin_pct'), '%', 'min', ...
    orElse(whyFea, why(SPEEDS)))];
if ~strcmp(in.cpl_type, 'none') || ~isempty(why({'cpl_angle_mrad'}))
    checks = [checks(1:2), limit('coupling_tilt', say('housingfea_check_coupling_tilt'), joint, number('cpl_angle_mrad'), ...
        'mrad', 'max', orElse(whyFea, why([JOINT, {'cpl_angle_mrad'}]))), checks(3:end)];
end
if isfinite(teeth) || ~isempty(why({'SH_min', 'SF_min'}))
    checks = [checks(1:2), limit('teeth', say('housingfea_check_teeth'), teeth, 1, '–', 'min', ...
        orElse(whyFea, why({'SH_min', 'SF_min'}))), checks(3:end)];
end
found = @(id) strcmp(checks(strcmp({checks.id}, id)).state, 'finding');
if ~isempty(R)
    if strcmp(checks(1).state, 'finding')
        warnings(end + 1) = warnOf('housingfea_convergence', 'h_mm', {h, coarser * h, short(change), CONVERGED}, ...
            {label.h_mm, below(max(h / 1.4, least))});
    end
    if found('mesh_tilt')
        over = 100 * (K - 1) ./ ([H.meshes.KHb] - 1);
        for k = find(over > 100)
            % sun and ring share the crown of the planets: one warning, on the worse of the two
            if ~T(k).planets || k == T(k).worst || over(T(k).worst) <= 100 && find(over > 100 & [T.planets], 1) == k
                warnings(end + 1) = tiltWarning(H, A, k, K(k), T(k), in, label); %#ok<AGROW>
            end
        end
    end
    if ~strcmp(in.cpl_type, 'none') && found('coupling_tilt')
        warnings(end + 1) = warnOf('housingfea_coupling_tilt', ribField(H), {digits3(joint), in.cpl_angle_mrad}, {});
    end
    if found('yield')
        warnings(end + 1) = warnOf('housingfea_yield', ribField(H), {short(sigma), digits3(safety), in.Smin}, ...
            {label.wall_mm, above(in.wall_mm * sqrt(in.Smin / safety))});
    end
    if found('resonance')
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
        t = strcat(say('housingfea_summary_tilt', short(worstTilt), matesOf(e, 1), matesOf(e, 2)), {' '}, t);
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
    gbd.calc.shared.pace(1, 2);
    coarse = gbd.calc.housingfea.housingFea(r.parts, seats, opt);
    [opt.h, opt.supports] = deal(h, supports(1));
    gbd.calc.shared.pace(2, 2);
    fine = gbd.calc.housingfea.housingFea(r.parts, seats, opt);
catch err
    if strcmp(err.identifier, 'gbd:stopped')
        rethrow(err);
    end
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

function T = corrections(H, f, SH_min, SF_min)
% Per mesh what a correction of its teeth does (gbd.calc.housingfea.correction): planets,
% whether it is one of the planets of a carrier, whose teeth have one crown for all of them;
% worst, the number of the worst mesh of that crown; crown, K with it, the safety factors SH and
% SF that are left with it (for a mesh of two shafts without it, which a helix correction then
% makes good) and their score; for the group width and tilt.
T = struct('planets', {}, 'worst', {}, 'crown', {}, 'K', {}, 'SH', {}, 'SF', {}, 'score', {}, 'width', {}, 'tilt', {});
M = rmfield(H.meshes, setdiff(fieldnames(H.meshes), {'w', 'c', 'KHb', 'SH', 'SF'}));
for k = 1:numel(M)
    M(k).f = f(k);
end
planets = ~isfinite([H.meshes.dir]);
for k = 1:numel(M)
    group = k;
    if planets(k)
        group = find(planets & strcmp({H.meshes.a}, H.meshes(k).a));
    end
    r = gbd.calc.housingfea.correction(M(group), SH_min, SF_min);
    own = group == k;
    need = r.score;
    if all(isnan(need))
        need = -r.K;
    end
    [~, worst] = min(need);
    if planets(k)
        [SH, SF, score] = deal(r.SH(own), r.SF(own), r.score(own));
    else
        [SH, SF, score] = deal(r.SH0, r.SF0, min(M(k).SH / SH_min, M(k).SF / SF_min));
    end
    T(k) = struct('planets', planets(k), 'worst', group(worst), 'crown', r.crown, 'K', r.K(own), 'SH', SH, ...
        'SF', SF, 'score', score, 'width', r.width, 'tilt', r.tilt);
end
end

function w = tiltWarning(H, A, k, K, T, in, label)
% The warning of a mesh whose tilt uses more than the sizing allows for: what the tilt does,
% whether the teeth still carry, then what helps, the usual cure first.
e = H.meshes(k);
um = @(x) short(abs(x));
msg = say('housingfea_tilt_msg', matesOf(e, 1), matesOf(e, 2), um(A.f_um(k)), digits3(K), e.KHb);
add = @(t, varargin) strcat(t, {' '}, say(varargin{:}));
if A.floats(k)
    ratio = abs(A.f_um(k)) / abs(A.f_rigid(k));
    if ratio > 1.1
        msg = add(msg, 'housingfea_tilt_offset', um(A.f_rigid(k)));
    elseif A.float.stuck || ratio > 0.9
        msg = add(msg, 'housingfea_tilt_stuck', um(A.f_rigid(k)));
    else
        msg = add(msg, 'housingfea_tilt_friction', um(A.f_rigid(k)));
    end
end
SAFETY = {digits3(T.SH), in.SH_min, digits3(T.SF), in.SF_min};
enough = false;
if T.planets
    action = say('housingfea_tilt_action_ring', um(T.crown), digits3(T.K));
    if isfinite(T.score)
        enough = T.score >= 1;
        words = {'housingfea_tilt_crown_fails', 'housingfea_tilt_crown_carries'};
        msg = add(msg, words{1 + enough}, um(T.crown), SAFETY{:});
    end
else
    action = say('housingfea_tilt_action_pair', um(A.f_um(k)), um(T.crown), digits3(T.K));
    if isfinite(T.score)
        enough = T.score >= 1;                       % with the whole safety of the sizing
        words = {'housingfea_tilt_bare_fails', 'housingfea_tilt_bare_carries'};
        msg = add(msg, words{1 + (min(T.SH / in.SH_min, T.SF / in.SF_min) >= 1)}, SAFETY{:});
    end
end
if enough && T.planets
    action = add(action, 'housingfea_tilt_enough');
elseif enough
    action = add(action, 'housingfea_tilt_enough_helix');
else
    align = false;
    if isfinite(T.score) && T.planets
        % the smallest change that is enough: wider teeth or less tilt. Where the tilt would have
        % to fall to less than half, no stiffer housing does it: the planets have to align
        % themselves
        if T.width - 1 <= 1 / T.tilt - 1
            action = add(action, 'housingfea_tilt_width', ceil(T.width * e.width), short(e.width));
        elseif T.tilt > 0
            action = add(action, 'housingfea_tilt_less', um(T.tilt * A.f_um(k)));
            align = T.tilt < 0.5;
        end
    end
    if align
        action = add(action, 'housingfea_tilt_align');
    else
        if isempty(H.ribs) && (H.nose > 0 || H.back > 0)
            action = add(action, 'housingfea_tilt_ribs', label.rib_n);
        else
            action = add(action, 'housingfea_tilt_more_ribs', label.rib_L_mm, label.wall_mm);
        end
        action = add(action, 'housingfea_tilt_span');
    end
end
w = gbd.calc.warn('housingfea_tilt', ribField(H), 'warning', msg, action);
end

function n = matesOf(e, k)
% The names {tr, en} of the two gears of a mesh, or of its first or second one: the shafts they
% sit on, but the planets of a carrier and their sun.
n = {part(e.a), part(e.b)};
if ~isfinite(e.dir)
    n{1} = say('housingfea_mesh_planets');
    if ~startsWith(e.b, 'ring')
        n{2} = say('housingfea_mesh_sun');
    end
end
if nargin > 1
    n = n{k};
end
end

function f = ribField(H)
% The field that makes the housing stiffer: the ribs of a nose, else the wall.
f = 'wall_mm';
if H.nose > 0 || H.back > 0
    f = 'rib_L_mm';
    if isempty(H.ribs)
        f = 'rib_n';
    end
end
end

function A = respond(R, Q, H, at, pair, J)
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
[A.f_rigid, A.floats, A.float] = deal(A.f_um, false(size(A.f_um)), []);
if ~isempty(J)
    onSplines();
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

    function onSplines()
        % The meshes of the carrier or gear on crowned splines with the tilt it really has.
        on = strcmp({H.meshes.a}, 'prop') | strcmp({H.meshes.b}, 'prop');
        if strcmp(J.type, 'coupling')
            on = strcmp({H.meshes.a}, 'prop') & ~isfinite([H.meshes.dir]);
            on = on & any(on & cellfun(@isRing, {H.meshes.b}));
        end
        if ~any(on)
            return
        end
        s = slope('prop');
        G = struct('w', {}, 'c', {}, 'width', {}, 'n', {}, 'dir', {}, 'slope', {});
        [x, back] = deal(struct('T', J.T, 'mu', J.mu, 'shaft', s, 'arm', NaN, 'reach', 0, 'side', [0 0]), [0 0]);
        if strcmp(J.type, 'coupling')
            e = H.meshes(find(on & cellfun(@isRing, {H.meshes.b}), 1));
            ring = find(strcmp({H.seats.part}, e.b) & strcmp({H.seats.role}, 'ring'), 1);
            z = H.seats(ring).z0 + H.seats(ring).B / 2;
            back = slope(e.b);
            own = find(strcmp({H.seats.part}, 'prop'));
            first = pair(own(find(pair(own, 1), 1)), 1);
            at0 = H.seats(first).z0 + H.seats(first).B / 2;
            shaft = q(1:2, column(first)).' + s * (J.z2 - at0);
            [x.shaft, x.arm, x.reach] = deal(s - back, J.z2 - J.z1, J.z1 - z);
            x.side = shaft - q(1:2, column(ring)).' - back * (J.z2 - z);
            on = on & (strcmp({H.meshes.b}, e.b) | ~cellfun(@isRing, {H.meshes.b}));
        end
        for k = find(on)
            e = H.meshes(k);
            other = e.a;
            if strcmp(e.a, 'prop')
                other = e.b;
            end
            G(end + 1) = struct('w', e.w, 'c', e.c, 'width', e.width, 'n', J.n, 'dir', e.dir, 'slope', slope(other) - back); %#ok<AGROW>
        end
        A.float = gbd.calc.housingfea.tiltThrough(x, G);
        n = 0;
        for k = find(on)
            n = n + 1;
            e = H.meshes(k);
            d = A.float.tilt - G(n).slope;
            f = norm(d);
            if isfinite(e.dir)
                f = d * [cosd(e.dir); sind(e.dir)] * (1 - 2 * strcmp(e.b, 'prop'));
            end
            A.f_um(k) = 1000 * e.width * f;
        end
        A.floats = on;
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

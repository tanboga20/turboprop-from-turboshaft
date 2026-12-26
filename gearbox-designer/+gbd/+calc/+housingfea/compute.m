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
%                      that the line load F_t K_γ/b of the seats' loads is taken. A crown does not
%                      grow: with it the load is K_A K_v times as large (KAv), and what the
%                      teeth lose of f by running in is counted (gbd.calc.housingfea.runIn)
%     stress           von Mises, read at least a wall thickness away from inner corners, seats
%                      and the support (gbd.calc.housingfea.readable), the larger of the two
%                      meshes, S = R_p0.2/(C_f σ_v). Where the foot of a nose has a gap between two
%                      ribs without a node that is read (gbd.calc.housingfea.footRead), S and
%                      its check are not evaluated, unless what is read is too much already
%     natural frequencies   the housing with the masses its bearings carry
%   Checks: mesh_convergence (seat stiffnesses, frequencies and the largest tilt of the two meshes at most 8 %
%   apart: the error falls with the square of h, so that what is left in the fine mesh is
%   about as large as this difference), mesh_tilt (the K_Hβ the teeth run with, over the one that uses up what
%   their rating has in hand, at most 100 %: for planets the one with the crown of the design, or with the best
%   one while the design has none, and with the coupling and the mount of the page), coupling_tilt (with crowned splines: the largest angle one of them has to take,
%   at most cpl_angle_mrad), yield (S at least S_min), resonance (the distance of the
%   lowest natural frequencies from one and two blade passings, the propeller's and the shafts'
%   turns, at least margin_pct. Nearer than that it is not evaluated: the support is taken as rigid, which gives
%   the highest frequencies, and whether the housing stands its vibration is judged by the full check and not by
%   the frequency), and with safety factors in the table meshes teeth (the least of
%   what is left of them with the correction, over what is asked for, at least 1). The note housingfea_support says how far the results move with the
%   other support. The headline is the largest misalignment [µm]. Every text comes from
%   data/strings/housingfea.csv.

CONVERGED = 8;              % % between the two meshes (assumption of the app)
SLOPE = 0.4;                % mrad, a note above it: acceptable in normal gear operation (NASA CR-168114, Vol. II, p. 96)
[MODES, SHOWN] = deal(12, 6);  % natural frequencies that are looked for, and at least shown
if nargin < 2
    coarser = gbd.calc.housingfea.meshPair();
    coarser = coarser(2);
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
    'wall_mm', 'wall_rear_mm', 'wall_front_mm', 'wall_nose_mm', 'wall_tip_mm', 'wall_hub_mm', ...
    'rib_n', 'rib_t_mm', 'rib_L_mm'};
MODEL = [{'outline'}, SIZES, {'walls', 'seats', 'masses', 'E_MPa', 'nu', 'rho_kgm3', 'housingfea_support', 'h_mm'}];
JOINT = {'cpl_type', 'cpl_T_Nm', 'cpl_n', 'cpl_z1_mm', 'cpl_z2_mm', 'cpl_mu', 'cpl_k'};
MOUNT = {'pl_mount', 'pl_k1', 'pl_k2', 'pl_M_Nm'};
if ~any(strcmp(bad, 'cpl_type')) && ~strcmp(in.cpl_type, 'none')
    need = JOINT(2:5);                              % a gear needs neither the planets nor two places
    if strcmp(in.cpl_type, 'gear')
        need = JOINT(2);
    elseif strcmp(in.cpl_type, 'diaphragm')
        need = JOINT([2:5, 7]);
    end
    if ~any(strcmp(bad, 'pl_mount')) && ~strcmp(in.cpl_type, 'gear') && ~strcmp(in.pl_mount, 'rigid')
        need = [need, MOUNT(2:4)];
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
STRENGTH = {'Rp_MPa', 'Rm_MPa', 'Sa_MPa', 'Cf', 'Smin'};
SAFE = {'SH_min', 'SF_min', 'KAv', 'crown_um', 'rest_um'};
if ~isempty(H)
    H.over = max([number('KAv'), 1]);               % without a value the check of the teeth is left out
    H.rest = max([number('rest_um'), 0]);
end

% ---------------------------------------------------------------- the finite elements
R = [];
whyFea = why(MODEL);
if isempty(whyFea) && isempty(H)
    whyFea = say('housingfea_reason_geometry');
end
h = NaN;
if isempty(whyFea)
    [h, least] = gbd.calc.housingfea.elementSize(H);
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
[change, share, margin, worstTilt, joint, teeth, teethWorst] = deal(NaN);
W = [];
left = [NaN NaN NaN];                             % against yielding, breaking and fatigue
LEFT = {'S', 'S_B', 'S_D'};
ZONES = gbd.calc.housingfea.zoneNames();
[whyJoint, whyStress] = deal({});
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
    whyJoint = why([JOINT, MOUNT]);
    if isempty(whyJoint) && ~strcmp(in.cpl_type, 'none')
        J = gbd.calc.housingfea.jointOf(in);
    end
    A = gbd.calc.housingfea.respond(R.fine, Q, H, R.at, r.pair, J);
    B = gbd.calc.housingfea.respond(R.coarse, Q, H, R.at, r.pair, J);
    C = gbd.calc.housingfea.respond(R.other, Q, H, R.at, r.pair, J);
    still = A.f_um;                                 % without the gaps of the bearings
    if any([H.seats.play] > 0)
        tight = H;
        [tight.seats.play] = deal(0);
        still = gbd.calc.housingfea.respond(R.fine, Q, tight, R.at, r.pair, J, false).f_um;
    end
    W = gbd.calc.housingfea.worstGaps(A, Q, H, R.at, r.pair);
    x = gbd.calc.housingfea.excitations(in, bad);
    last = [find(A.f > 1.2 * max([0, x.f]), 1), numel(A.f)];       % those above it meet no excitation
    last = 1:max(last(1), min(SHOWN, numel(A.f)));
    [A.f, A.share, A.side, B.f, C.f] = deal(A.f(last), A.share(:, last), A.side(last), B.f(last), C.f(last));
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
    T = gbd.calc.housingfea.corrections(H, A, number('SH_min'), number('SF_min'), number('crown_um'), W);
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
            sprintf('K_{H\\beta,c%d}', k), T(k).K, '–', 'gbd.calc.housingfea.crownedLoad'), ...
            rowOf(sprintf('KHt%d', k), 'KHt', pairName, sprintf('K_{H\\beta,r%d}', k), T(k).real, '–', ...
            'gbd.calc.housingfea.correction'), rowOf(sprintf('KHa%d', k), 'KHa', pairName, ...
            sprintf('K_{H\\beta,a%d}', k), T(k).allowed, '–', 'ISO 6336-2:2019; ISO 6336-3:2019'), ...
            rowOf(sprintf('slope%d', k), 'slope', pairName, sprintf('\\vartheta_{g%d}', k), T(k).slope, 'mrad', ...
            'NASA CR-168114 (Vol. II)')]; %#ok<AGROW>
        if isfinite(T(k).SH)
            kept = 'kept';
            if T(k).planets
                kept = 'crowned';
            end
            rows = [rows, rowOf(sprintf('SHr%d', k), ['SH_' kept], pairName, sprintf('S_{H,r%d}', k), T(k).SH, '–', ...
                'gbd.calc.housingfea.correction'), rowOf(sprintf('SFr%d', k), ['SF_' kept], pairName, ...
                sprintf('S_{F,r%d}', k), T(k).SF, '–', 'gbd.calc.housingfea.correction')]; %#ok<AGROW>
        end
        if isfinite(T(k).SH_w)
            rows = [rows, rowOf(sprintf('fw%d', k), 'fw', pairName, sprintf('f_{w%d}', k), max(abs(W.f_um(:, k))), 'µm', ...
                'gbd.calc.housingfea.worstGaps'), rowOf(sprintf('SHw%d', k), 'SH_worst', pairName, sprintf('S_{H,w%d}', k), ...
                T(k).SH_w, '–', 'gbd.calc.housingfea.correction'), rowOf(sprintf('SFw%d', k), 'SF_worst', pairName, ...
                sprintf('S_{F,w%d}', k), T(k).SF_w, '–', 'gbd.calc.housingfea.correction')]; %#ok<AGROW>
        end
        if any([H.seats.play] > 0)
            rows(end + 1) = rowOf(sprintf('fl%d', k), 'fl', pairName, sprintf('f_{l%d}', k), A.f_um(k) - still(k), 'µm', ...
                'gbd.therm.lying'); %#ok<AGROW>
        end
        if A.floats(k)
            rows(end + 1) = rowOf(sprintf('fr%d', k), 'fr', pairName, sprintf('f_{r%d}', k), A.f_rigid(k), 'µm', own); %#ok<AGROW>
        end
    end
    if ~isempty(K)
        [worstTilt, worst] = max(abs(A.f_um));
        used = 100 * [T.real] ./ [T.allowed];
        share = max(used);
        teeth = min([T.score]);                           % NaN without any safety factor
        teethWorst = min([T.SH_w, T.SF_w]);
        rows(end + 1) = rowOf('share', 'share', {'', ''}, 'K_{H\beta,r}/K_{H\beta,a}', share, '%', ...
            'ISO 6336-1:2019, 7.5');
    end

    if ~isempty(A.float)
        joint = 1000 * A.float.joint;
        rows = [rows, rowOf('joint', 'joint', {'', ''}, '\vartheta_{s}', joint, 'mrad', own), ...
            rowOf('Mfr', 'Mfr', {'', ''}, 'M_{\mu}', A.float.M, 'N·m', 'gbd.calc.housingfea.tiltThrough')];
    end

    % the stress, and what the material has left where the casting comes out thin
    sigma = max(A.sigma, B.sigma);
    if isempty(why(STRENGTH))
        s = gbd.calc.housingfea.strengthOf(H, [A.peak; B.peak], in);
        rows = [rows, rowOf('sigma_thin', 'sigma_thin', {'', ''}, '\sigma_{v,min}', s.sigma, 'MPa', own)];
        for k = find(isfinite(s.yield))
            rows(end + 1) = gbd.calc.row(sprintf('zone%d', k), say(['housingfea_row_zone_' ZONES{k}]), sprintf('\\sigma_{%d}', k), ...
                s.thin(k), 'MPa', say('housingfea_m_zone'), own); %#ok<AGROW>
        end
        left = [min(s.yield), min(s.rupture), min(s.fatigue)];
    end
    rows = [rows, rowOf('sigma', 'sigma', {'', ''}, '\sigma_{v}', sigma, 'MPa', own), ...
        rowOf('sigma_change', 'sigma_change', {'', ''}, '\Delta\sigma_{v}', 100 * (A.sigma / B.sigma - 1), '%', own), ...
        rowOf('u_max', 'u_max', {'', ''}, '\delta_{max}', A.u_max, 'mm', own)];
    foot = gbd.calc.housingfea.footRead(R.fine.mesh, R.fine.on, H);
    if foot.unread > 0 && ~any(left < number('Smin'))      % what is read is too much already, or nobody knows
        left(:) = NaN;
        whyStress = say('housingfea_reason_unread', foot.unread, foot.places);
        warnings(end + 1) = warnOf('housingfea_unread', 'rib_n', {foot.unread, foot.places}, {label.h_mm, label.rib_n});
    end
    for k = find(isfinite(left))
        rows(end + 1) = rowOf(LEFT{k}, LEFT{k}, {'', ''}, LEFT{k}, left(k), '–', 'gbd.calc.housingfea.strengthOf'); %#ok<AGROW>
    end

    % the natural frequencies
    for k = 1:numel(A.f)
        rows(end + 1) = gbd.calc.row(sprintf('mode%d', k), say('housingfea_row_mode', k), sprintf('f_{n%d}', k), ...
            A.f(k), 'Hz', modeText(A, k), own); %#ok<AGROW>
    end
    if isempty(why({'nprop_rpm', 'blades', 'nin_rpm', 'nmid_rpm', 'margin_pct'}))
        [margin, mode, exc] = gbd.calc.housingfea.resonance(A.f, [x.f]);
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
    limit('yield', say('housingfea_check_yield'), left(1), number('Smin'), '–', 'min', ...
    orElse(whyFea, orElse(why(STRENGTH), whyStress)), zeroLoad), ...
    limit('rupture', say('housingfea_check_rupture'), left(2), number('Smin'), '–', 'min', ...
    orElse(whyFea, orElse(why(STRENGTH), whyStress)), zeroLoad), ...
    limit('resonance', say('housingfea_check_resonance'), margin, number('margin_pct'), '%', 'min', ...
    orElse(whyFea, why(SPEEDS)))];
near = {};
if strcmp(checks(end).state, 'finding')
    near = say('housingfea_resonance_msg', mode, short(A.f(mode)), x(exc).name, short(x(exc).f), short(margin), in.margin_pct, support);
    checks(end) = gbd.calc.check('resonance', say('housingfea_check_resonance'), 'not_evaluated', margin, in.margin_pct, '%', near);
end
if ~strcmp(in.cpl_type, 'none') || ~isempty(why({'cpl_angle_mrad'}))
    checks = [checks(1:2), limit('coupling_tilt', say('housingfea_check_coupling_tilt'), joint, number('cpl_angle_mrad'), ...
        'mrad', 'max', orElse(whyFea, why([JOINT, {'cpl_angle_mrad'}]))), checks(3:end)];
end
if ~isempty(in.Sa_MPa) || ~isempty(why({'Sa_MPa'}))
    at = find(strcmp({checks.id}, 'rupture'));
    checks = [checks(1:at), limit('fatigue', say('housingfea_check_fatigue'), left(3), number('Smin'), '–', 'min', ...
        orElse(whyFea, orElse(why(STRENGTH), whyStress)), zeroLoad), checks(at + 1:end)];
end
if isfinite(teeth) || ~isempty(why(SAFE))
    checks = [checks(1:2), limit('teeth', say('housingfea_check_teeth'), teeth, 1, '–', 'min', ...
        orElse(whyFea, why(SAFE))), checks(3:end)];
    if ~isempty(W)
        checks = [checks(1:3), limit('teeth_worst', say('housingfea_check_teeth_worst'), teethWorst, ...
            gbd.audit.limit('teeth_tilted', 'W'), '–', 'min', orElse(whyFea, why(SAFE))), checks(4:end)];
    end
end
found = @(id) strcmp(checks(strcmp({checks.id}, id)).state, 'finding');
if ~isempty(R)
    if strcmp(checks(1).state, 'finding')
        warnings(end + 1) = warnOf('housingfea_convergence', 'h_mm', {h, coarser * h, short(change), CONVERGED}, ...
            {label.h_mm, below(max(h / 1.4, least))});
    end
    for k = 1:numel(K)
        % sun and ring share the crown of the planets: one warning, on the worse of the two. Where the teeth hold
        % only with a crown that the design does not have yet, it is a note that asks for this crown
        first = ~T(k).planets || k == T(k).worst;
        needed = T(k).planets && T(k).bare < 1 && isnan(number('crown_um'));
        if first && (used(k) > 100 || needed)
            warnings(end + 1) = tiltWarning(H, A, k, K(k), T(k), in, label); %#ok<AGROW>
        end
    end
    if ~isempty(K) && max([T.slope]) > SLOPE
        [steepest, k] = max([T.slope]);
        t = say('housingfea_slope_msg', matesOf(H.meshes(k), 1), matesOf(H.meshes(k), 2), digits3(steepest), SLOPE);
        warnings(end + 1) = gbd.calc.warn('housingfea_slope', 'meshes', 'info', t, say('housingfea_slope_action'));
    end
    if ~strcmp(in.cpl_type, 'none') && found('coupling_tilt')
        warnings(end + 1) = warnOf('housingfea_coupling_tilt', ribField(H), {digits3(joint), in.cpl_angle_mrad}, {});
    end
    weak = {'yield', 'rupture', 'fatigue'};
    weak = weak(cellfun(@(id) any(strcmp({checks.id}, id)) && found(id), weak));
    if ~isempty(weak)                                % one word on the strength, on what is worst
        k = find(ismember({'yield', 'rupture', 'fatigue'}, weak));
        [lowest, first] = min(left(k));
        [~, zone] = max(s.thin);
        z = say(['housingfea_zone_' ZONES{zone}]);
        [field, t] = thickerZone(H, ZONES{zone}, in.Smin / lowest, S.inputs);
        warnings(end + 1) = warnOf(['housingfea_' weak{first}], field, {short(s.sigma), z, digits3(left(k(first))), in.Smin}, ...
            {label.(field), t});
    end
    if ~isempty(near)
        warnings(end + 1) = gbd.calc.warn('housingfea_resonance', 'housingfea_support', 'info', near, say('housingfea_resonance_action'));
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
    out.tilt = A.X;
    out.tilt_worst = struct('f_um', [], 'X', [], 'f', []);
    if ~isempty(W)
        out.tilt_worst = W;
    end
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
[seats, at, opt] = gbd.calc.housingfea.modelOf(r, in, modes);
supports = {'rim', 'pads'};
if strcmp(in.housingfea_support, 'pads')
    supports = supports([2 1]);
end
key = {rmfield(H, {'seats', 'meshes'}), rmfield(H.seats, {'F', 'steel'}), in.E_MPa, in.nu, in.rho_kgm3, supports, h, coarser, opt.asked};
stopped = {'', ''};
for k = 1:numel(kept)
    if isequal(kept(k).key, key)
        R = kept(k).R;
        kept = kept([k, 1:k - 1, k + 1:end]);
        return
    end
end
[opt.h, opt.supports] = deal(coarser * h, supports);
try
    gbd.calc.shared.pace(1, 2);
    coarse = gbd.calc.housingfea.solvedWith(r.parts, seats, opt);
    [opt.h, opt.supports] = deal(h, supports(1));
    gbd.calc.shared.pace(2, 2);
    fine = gbd.calc.housingfea.solvedWith(r.parts, seats, opt);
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
    [near, q.zone] = gbd.calc.housingfea.reach(H, q.mesh);
    q.on = gbd.calc.housingfea.readable(q.mesh, q.case.held, seats, near, H);
    q.mass = sum([r.parts.mass_kg]) * in.rho_kgm3 / (gbd.cad.material(r.parts(1).material).rho * 1e9);
    R.(name{1}) = q;
end
[R.other.on, R.other.zone] = deal(R.coarse.on, R.coarse.zone);
kept = [struct('key', {key}, 'R', R), kept];
kept = kept(1:min(end, 3));
end

function w = tiltWarning(H, A, k, K, T, in, label)
% The warning of a mesh whose teeth do not bear their load distribution: what the tilt does, what it leaves of
% the safety, then what helps, the usual cure first. A note where the crown it asks for is enough.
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
        msg = add(msg, 'housingfea_tilt_bare_fails', SAFETY{:});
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
        % to fall to less than half, no stiffer housing does it: the coupling and the pins have to
        % keep the planets upright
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
kind = {'warning', 'info'};
w = gbd.calc.warn('housingfea_tilt', ribField(H), kind{1 + (enough && T.planets)}, msg, action);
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

function [field, t] = thickerZone(H, zone, missing, inputs)
% The input that makes a zone thicker, and the thickness [mm] to enter where its stress is missing times too
% large: it falls with 1/t under a pull and faster under bending, so t grows in the same measure. In steps of
% 0.5 mm, as the housing is sized. The flange has no input, it stands on the shell.
zones = gbd.calc.housingfea.zoneNames();
fields = {'wall_mm', 'wall_rear_mm', 'wall_front_mm', 'wall_nose_mm', 'wall_tip_mm', 'wall_hub_mm', 'plate_mm', 'wall_mm', 'rib_t_mm'};
k = find(strcmp(zones, zone));
field = fields{k};
t = gbd.calc.housingfea.zoneWalls(H);
t(strcmp(zones, 'flange')) = H.thick.shell;
t = min(ceil(2 * t(k) * missing) / 2, inputs(strcmp({inputs.id}, field)).hi);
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
if ~any(strcmp(bad, id)) && ~isempty(in.(id))        % a field that may stay empty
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

% TEST_STEP35  Compares the step 3.5 results with calc/tests/step35_test_cases.csv.
%   Run from the repo root after run_step35 (it writes calc/results/step35/step35.mat):
%     addpath('calc/structures');  test_step35
%   Expected values come from an independent Python implementation
%   (calc/reference/step35_reference.py) of the closed forms: propeller bearing
%   reactions, the Lame shrink fits of the seat liners and the planet pins,
%   VDI 2230 for the flange and the mount ring, the mass closure lines and
%   the NU1024 liner fix.
%   The finite element models are checked by their mass against the CATIA
%   volumes (step 3.1 roll-up), by the mesh convergence of the case and by
%   the load balance of the case model (TC123): the seat faces cover the whole
%   bores, the applied loads have the resultant and the moment about the
%   flange face that the propeller loads ask for, and the stresses of each
%   solution carry them through the case wall at z 80 mm (bending moment
%   and axial force of the section against the applied loads, 3%). A row
%   whose expected value is 0 passes when the value is within its
%   tolerance (absolute); a missing value counts as a failure.

T = readtable('calc/tests/step35_test_cases.csv', 'TextType', 'string');
X = load(fullfile('calc', 'results', 'step35', 'step35.mat'));
S = X.S;
L = S.L;
res = struct();
res.TC85 = struct('R_in', L.R_in, 'R_out', L.R_out, 'W1_out', L.W1(2), 'P1_in', L.P1(1), 'T_ring_lim', L.T_ring_lim);
Ln = S.liners.T;
for k = [1 4]
    b = char(Ln.bearing(k));
    res.TC86.(['d20_' b]) = Ln.d20_um(k);
    res.TC86.(['p_cold_' b]) = Ln.p__40C_MPa(k);
    res.TC86.(['p_hot_' b]) = Ln.p_149C_MPa(k);
    res.TC86.(['vm_cold_' b]) = Ln.sig_vm_cold(k);
    res.TC86.(['n_cold_' b]) = Ln.n_cold(k);
end
B = S.bolts;
for f = {'F_Mzul', 'M_A', 'F_Mmin', 'delta_S', 'delta_P', 'Phi_n', 'F_Z', 'dF_cold', 'dF_hot', 'F_A', 'F_Q', 'F_KRmin', ...
         'S_F', 'S_D', 'S_p', 'S_G', 'S_strip', 'F_dowel', 'S_dowel', 'S_dowel_bearing'}
    res.TC87.(f{1}) = B.(f{1});
end
for sz = {'M8', 'M10'}
    Bm = S.mount.(sz{1});
    res.TC88.(['F_A_' sz{1}]) = Bm.F_A;
    res.TC88.(['F_Mmin_' sz{1}]) = Bm.F_Mmin;
    res.TC88.(['F_KRmin_' sz{1}]) = Bm.F_KRmin;
    res.TC88.(['S_G_' sz{1}]) = Bm.S_G;
end
C = S.carrier;
res.TC89 = struct('p', C.press.p, 'hoop', C.press.sig_hoop, 'n_y', C.press.n_y);
Mc = S.mass;
res.TC90 = struct('a', Mc.lines.kg(1), 'b', Mc.lines.kg(2), 'c', Mc.lines.kg(3), 'd', Mc.lines.kg(4), 'e', Mc.lines.kg(5), ...
                  'f', Mc.lines.kg(6), 'pkg_A', Mc.pkg.total_kg(1), 'pkg_B', Mc.pkg.total_kg(2));
res.TC91 = struct('m_case', S.case.m, 'm_carrier', C.m, 'm_fscase', S.fscase_mount.m);
X = S.liner_fix;
res.TC92 = struct('r_boss', X.r_boss, 'dm_kg', X.dm_kg, 'T_hold', X.T_hold, 'n_now', X.n_now);
X = S.liner_fix_lim;
res.TC92.r_boss_lim = X.r_boss;  res.TC92.dm_kg_lim = X.dm_kg;  res.TC92.T_hold_lim = X.T_hold;  res.TC92.n_now_lim = X.n_now;

% TC123: load balance of the case model
K = S.case;
res.TC123 = struct('cover_in', K.cover(1), 'cover_out', K.cover(2), 'cover_ring', K.cover(3));
bl = K.balance;
pick = @(nm) bl(strcmp({bl.name}, nm));
% the solution itself: the bending moment the case wall carries at z 80 mm against the moment of the applied
% loads about that section (all loads act beyond it), and the axial force there against the thrust
cases = {'stiffness, inner seat', 'stiff_in'; 'stiffness, outer seat', 'stiff_out'; 'limit', 'limit'; '1P moment', '1P'};
for c = 1:size(cases, 1)
    b = pick(cases{c, 1});
    if isempty(b), continue, end
    res.TC123.(['section_Mx_' cases{c, 2}]) = b.M_section(1) / b.M_cut(1);
end
for c = {'limit', 'limit'; 'fatigue mean', 'mean'}'
    b = pick(c{1});
    if isempty(b), continue, end
    res.TC123.(['section_Fz_' c{2}]) = b.F_section(3) / b.F_applied(3);
end
b = pick('stiffness, inner seat');  res.TC123.Fy_stiff_in = b.F_applied(2);
b = pick('stiffness, outer seat');  res.TC123.Fy_stiff_out = b.F_applied(2);
b = pick('limit');  res.TC123.Fy_limit = b.F_applied(2);  res.TC123.Fz_limit = b.F_applied(3);  res.TC123.Mx_limit = b.M_applied(1);
b = pick('fatigue mean');  res.TC123.Mx_mean = b.M_applied(1);
b = pick('1P moment');  res.TC123.Fy_1P = b.F_applied(2);  res.TC123.Mx_1P = b.M_applied(1);
b = pick('ring torque MCT');  res.TC123.Mz_ring = b.M_applied(3);

% TC124: the planetary meshes rated with the 3-D pin tilt in f_sh (drawn helix correction; re-designed one)
res.TC124 = struct('Kgam_p99', C.khb(1).Kgam);
mesh = {'sp', 'pr'};
for j = 1:2
    for f = {'KHb', 'S_H1', 'S_H2', 'S_F1', 'S_F2'}
        res.TC124.([f{1} '_' mesh{j}]) = C.khb(j).(f{1})(2);
        res.TC124.([f{1} '_' mesh{j} '_redesign']) = C.khb_redesign(j).(f{1})(2);
    end
end

% TC125: load balance of the first-stage case (flange support, limit case): the bores of each shaft receive the
% gear forces (resultant, and the moment of the axial force at the pitch point about the mesh centre)
sh = {'pinion', 'gear'};
for j = 1:2
    b = S.fscase_flange.balance(j);
    res.TC125.(['F_err_' sh{j}]) = norm(b.F_applied - b.F_intended) / norm(b.F_intended);
    res.TC125.(['M_' sh{j}]) = b.M_applied / b.M_intended;
end

nfail = 0;
nmiss = 0;
for i = 1:height(T)
    tc = char(T.tc(i));
    q = matlab.lang.makeValidName(char(T.quantity(i)));
    if ~isfield(res, tc) || ~isfield(res.(tc), q) || isempty(res.(tc).(q))
        fprintf('MISSING %s %s\n', tc, q);
        nmiss = nmiss + 1;
        nfail = nfail + 1;
        continue
    end
    v = res.(tc).(q);
    e = T.expected(i);
    if e == 0
        ok = abs(v) <= T.tol(i);                     % expected 0: absolute tolerance
    else
        ok = abs(v / e - 1) <= T.tol(i);
    end
    verdict = 'PASS';
    if ~ok
        nfail = nfail + 1;
        verdict = 'FAIL';
    end
    fprintf('%-5s %-22s %14.6g %14.6g (tol %.1f%%)  %s\n', tc, q, v, e, 100 * T.tol(i), verdict);
end
fprintf('%d values, %d failures, %d missing\n', height(T), nfail, nmiss);

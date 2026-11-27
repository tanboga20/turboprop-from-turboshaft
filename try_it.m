%% Try it yourself: size the reduction gearbox for your own engine
% Change the numbers in "Your choices", then run this file from the
% repository root (Run button, or type  try_it  in the Command Window).
%
% What happens: the preliminary sizing tool of the study (step 1.3,
% calc/rgb_sizing) scans every valid tooth-count combination of the chosen
% layout (an offset helical first stage, then a planetary stage), sizes the
% gears with a simplified ISO 6336 rating, checks the shafts, bearings and
% critical speeds, and picks the lightest design for each planet count.
% A run takes about a minute.
%
% This is the Phase 1 sizing level: masses come from main dimensions, not
% from the CATIA model. With the original inputs it finds 5,733 valid
% designs; the lightest has five planets (78.7 kg). At the PDR the study took
% the four-planet 31/110 | 45/37/119 set instead (hunting teeth in both
% planet meshes and a 38 mm carrier post gap instead of 18 mm, for less than
% a kilogram), and the later phases detailed it to the final 109.95 kg with
% housings, accessory drives and the oil system (docs/notes/phase01.md).

setup();
in = rgb_inputs();                 % the study's inputs; every value is explained there

%% Your choices
in.P      = 895e3;     % W     shaft power (895 kW = 1,200 shp). Try 1,000e3 or 1,200e3.
in.n_PT   = 22000;     % rpm   power turbine speed (input).       Try 20,000 or 30,000.
in.n_prop = 1700;      % rpm   propeller speed (output).          Try 2,000 (smaller propeller).
in.N_list = [3 4 5];   %       planet counts to compare (3 to 5). Try 3 only: [3]
in.f.sHlim1 = 1500;    % MPa   contact fatigue limit, first-stage gears (carburized steel).
in.f.sHlim2 = 1500;    % MPa   same, planetary gears.              Try 1,300 (through-hardened)
in.L10_req = 12000;    % h     required bearing life.             Try 20,000
in.m_max   = 100;      % kg    mass limit used to mark a design as too heavy

% Scenarios to try, one at a time:
%   1. A stronger engine:            in.P = 1100e3;
%   2. A faster propeller:           in.n_prop = 2000;
%   3. Only three planets:           in.N_list = 3;
%   4. A cheaper gear steel:         in.f.sHlim1 = 1300; in.f.sHlim2 = 1300;

%% Derived values (do not edit)
in.i_target = in.n_PT / in.n_prop;
in.T_PT     = in.P / (in.n_PT * 2 * pi / 60);
in.T_prop   = in.P / (in.n_prop * 2 * pi / 60);
in.M_gyro   = in.Ip_prop * (in.n_prop * 2 * pi / 60) * hypot(2.5, 1.0);
in.Kgam     = interp1([3 4 5], [1.00 1.15 1.19], in.N_list);   % planet load sharing (AGMA 6123, level 3)

fprintf('\nYour gearbox: %.0f kW (%.0f shp), %g -> %g rpm, ratio %.2f, propeller torque %.0f N m\n', ...
        in.P / 1e3, in.P / 745.7, in.n_PT, in.n_prop, in.i_target, in.T_prop);

%% Run
out_dir = fullfile('calc', 'results', 'try_it');
try
    R = run_rgb_sizing(out_dir, in);
catch err
    fprintf(['\nNo valid design for these inputs (%s).\nThe search ranges in rgb_inputs.m ' ...
             '(in.u1_range, in.zs_range, in.zp_range, in.modules) may need widening for this ratio.\n'], ...
            err.message);
    return
end

%% Result
fprintf('\n%-8s %-22s %-8s %-8s %-8s %-8s %-10s %-9s\n', 'planets', 'teeth z1/z2 | zs/zp/zr', ...
        'ratio', 'S_H min', 'S_F min', 'module', 'mass [kg]', 'limit');
for j = 1:numel(in.N_list)
    L = R.best_N{j};
    if isempty(L)
        fprintf('%-8d no valid design: the gears, shafts or bearings cannot meet the rules\n', in.N_list(j));
        continue
    end
    t = L.t;  s1 = L.s1;  s2 = L.s2;
    SH = min([s1.r.S_H, s2.S_H_sp, s2.S_H_ring]);
    SF = min([s1.r.S_F1, s1.r.S_F2, s2.S_F_sun, s2.S_F_planet_sp, s2.S_F_planet_pr, s2.S_F_ring]);
    ok = 'OK';
    if L.mass.total > in.m_max, ok = 'too heavy'; end
    fprintf('%-8d %-22s %-8.3f %-8.2f %-8.2f %-8s %-10.1f %-9s\n', t.N, ...
            sprintf('%d/%d | %d/%d/%d', t.z1, t.z2, t.zs, t.zp, t.zr), t.i, SH, SF, ...
            sprintf('%g/%g', s1.mn, s2.m), L.mass.total, ok);
end
fprintf(['\nS_H and S_F are the pitting and tooth-root safety factors (ISO 6336); the rules ask ' ...
         'for at least %.1f and %.1f.\nFull tables: %s\n'], in.SH_min, in.SF_min, ...
        fullfile(out_dir, 'selected.txt'));

f = fullfile(out_dir, 'mass_vs_u1.png');
if exist(f, 'file') && usejava('desktop')
    figure('Name', 'Mass of the lightest design for each first-stage ratio');
    imshow(imread(f));
end

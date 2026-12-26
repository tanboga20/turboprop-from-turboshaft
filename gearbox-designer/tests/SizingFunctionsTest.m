classdef SizingFunctionsTest < matlab.unittest.TestCase
%SIZINGFUNCTIONSTEST The sizing functions of sizing/, which the app calls by their names.
%   The folder holds the functions for gears, bearings, shafts, layout and mass, and the
%   rules and factors that hold for every gearbox (rgb_inputs). A value of an engine, a
%   propeller, an aircraft or a layout is NaN there: the app writes that of the chosen
%   engine. testIndependentValues compares them with 109 values that a separate Python
%   program worked out from the same relations (fixtures/sizing_values.csv: case, quantity,
%   expected value, unit). While legacy/ is there, the functions are compared with the ones they come from:
%   the same code, and in rgb_inputs the same rules.

    properties (Constant)
        % what belongs to an engine, a propeller, an aircraft or a layout
        ENGINE = {'P', 'n_PT', 'n_prop', 'i_target', 'T_PT', 'T_prop', 'K_over', 'overspeed', 'mission', ...
            'L10_req', 'm_prop', 'Ip_prop', 'thrust', 'M_gyro', 'n_cont_max', 'shaft_d0_prop', 'span1_extra', ...
            'prop_span', 'prop_overhang', 'M_1P', 'thrust_spectrum', 'm_accessory', 'm_max'}
    end

    methods (Test)
        function testIndependentValues(tc)
            % 0.1 percent, a count exactly
            T = readtable(fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'sizing_values.csv'), ...
                'TextType', 'string');
            tc.verifyEqual(height(T), 109);
            y = values(exampleInputs());
            for k = 1:height(T)
                what = T.id(k) + " " + T.quantity(k);
                got = double(y.(T.id(k)).(T.quantity(k)));
                exact = T.unit(k) == "count" || ismember(T.quantity(k), ["Z", "assembly_ok"]);
                tc.verifyEqual(got, T.expected(k), 'RelTol', 1e-3 * ~exact, char(what));
            end
        end

        function testNoValueOfAnEngine(tc)
            in = rgb_inputs();
            for f = tc.ENGINE
                tc.verifyTrue(all(isnan(in.(f{1})(:))), f{1});
            end
            full = exampleInputs();
            tc.verifyEqual(fieldnames(full), fieldnames(in));
            for f = reshape(fieldnames(in), 1, [])
                if ismember(f{1}, tc.ENGINE)
                    tc.verifyFalse(any(isnan(full.(f{1})(:))), f{1});
                else
                    tc.verifyFalse(isnumeric(in.(f{1})) && any(isnan(in.(f{1})(:))), f{1});
                    tc.verifyTrue(isequaln(full.(f{1}), in.(f{1})), f{1});
                end
            end
        end

        function testTheAppWritesEveryValueOfTheEngine(tc)
            % nothing of an engine is left NaN in the inputs of a design, and the two masses the
            % app does not use are not there
            for id = reshape(cellstr(gbd.lib.engines().id), 1, [])
                [reg, missing] = gbd.accept.inputsOf(id{1});
                if ~isempty(missing)
                    continue                % no design can start: gbd.accept says what is missing
                end
                in = gbd.arch.baseInputs(reg.toStruct());
                tc.verifyFalse(any(isfield(in, {'m_accessory', 'm_max'})), id{1});
                for f = setdiff(tc.ENGINE, {'m_accessory', 'm_max'})
                    tc.verifyFalse(any(isnan(in.(f{1})(:))), [id{1} ' ' f{1}]);
                end
            end
        end

        function testCodeEqualsTheOldFolder(tc)
            needLegacy(tc);
            [new, old] = folders();
            files = setdiff({dir(fullfile(new, '*.m')).name}, {'rgb_inputs.m'});
            tc.verifyNumElements(files, 12);
            for f = files
                tc.verifyEqual(codeOf(fullfile(new, f{1})), codeOf(fullfile(old, f{1})), f{1});
            end
        end

        function testOnlyTheEngineIsMissing(tc)
            needLegacy(tc);
            old = legacyCall('rgb_inputs');
            in = rgb_inputs();
            tc.verifyEqual(fieldnames(in), fieldnames(old));
            for f = setdiff(fieldnames(in), tc.ENGINE).'
                tc.verifyTrue(isequal(in.(f{1}), old.(f{1})), f{1});
            end
            tc.verifyTrue(isequal(exampleInputs(), old), 'the example');
        end
    end
end

% What the functions give for the cases of the fixture; in: the inputs of the example.
function y = values(in)
join = @(g, r) cell2struct([struct2cell(g); struct2cell(r)], [fieldnames(g); fieldnames(r)], 1);
% three gear pairs with factors of their own: spur, helical with its static check, internal
f = struct('KA', 1.1, 'Kv', 1.1, 'KHb', 1.15, 'KHa', 1.0, 'Kgam', 1.0, 'ZNT', 0.85, 'YNT', 0.85, ...
    'ZLvR', 0.95, 'ZE', 189.8, 'sHlim1', 1500, 'sFlim1', 500, 'sHlim2', 1500, 'sFlim2', 500, 'YM1', 1, 'YM2', 1);
g = gear_geometry(30, 90, 3, 0, 70, false, 20);
y.case1 = join(g, iso6336_lite(g, 400, 10000, f));
g = gear_geometry(31, 94, 2.5, 15, 60, false, 20);
y.case2 = join(g, iso6336_lite(g, 388.5, 22000, f));
fs = setfield(setfield(f, 'ZNT', 1.6), 'YNT', 2.5); %#ok<SFLD>
r = iso6336_lite(g, 1.375 * 388.5, 22000, fs);
[y.case2.S_H_static, y.case2.S_F1_static] = deal(r.S_H, r.S_F1);
g = gear_geometry(32, 92, 3, 0, 60, true, 20);
fr = setfield(setfield(f, 'sHlim2', 1250), 'sFlim2', 420); %#ok<SFLD>
r = iso6336_lite(g, 200, 5000, fr);
y.case3 = join(g, r);
[y.case3.S_H_ring, y.case3.sigma_F2_ring, y.case3.S_F2_ring] = deal(r.S_H2, r.sigma_F2, r.S_F2);

% the rules of the tooth numbers with five and four planets, and the sets of the full search
for c = {'case4a', 'case4b'; 5, 4}
    y.(c{1}) = tooth_set_check(31, 94, 28, 32, c{2}, in);
    y.(c{1}).gap_at_m3 = 3 * y.(c{1}).gap;
end
S = tooth_sets(in);
y.case4c = struct('n_sets_N3', sum([S.N] == 3), 'n_sets_N4', sum([S.N] == 4), 'n_sets_N5', sum([S.N] == 5));

% a planetary stage 30/36/102 with its planet bearing
ip = in;
ip.Kgam(ip.N_list == 4) = 1.10;
ip.f.KA = 1.1;
s = planet_stage(30, 36, 102, 4, 2.5, 60, 1200, 7000, ip);
y.case5 = s;
for q = {'D_or', 'D_w', 'Z', 'L_w', 'L10_100', 'L10_mission', 's0'}
    y.case5.(q{1}) = s.brg.(q{1});
end
for q = {'C', 'C0', 'F_gear', 'F_c'}
    y.case5.(q{1}) = s.brg.(q{1}) / 1e3;                             % kN
end

% a hollow shaft, the bearings, two critical speeds and four masses
y.case6 = shaft_check(80, 48, 5000, 2000, 20e3, 6875, 7500, 20e3, in);
F = [in.mission(:, 1), 10e3 * in.mission(:, 2), zeros(3, 1)];      % [time share, F_r, F_a]
r = bearing_req('roller', F, 7000, 0, 0, in);
[y.case7.P_eq_roller, y.case7.C_req_roller] = deal(r.P_eq / 1e3, r.C_req / 1e3);
r = bearing_req('ball', F, 7000, 0, 0, in);
y.case7.P_eq_ball = r.P_eq / 1e3;
r = bearing_req('QJ', [1, 8e3, 18e3], 1700, 0, 0, in);
y.case7.P_QJ_Fr8_Fa18 = r.P / 1e3;
r = bearing_req('QJ', [1, 8e3, 3e3], 1700, 0, 0, in);
y.case7.P_QJ_Fr8_Fa3 = r.P / 1e3;
r = bearing_req('QJ', [in.thrust_spectrum(:, 1), zeros(3, 1), in.thrust_spectrum(:, 2)], 1700, 0, 0, in);
[y.case7.P_eq_QJ_thrust, y.case7.C_req_QJ_1700rpm] = deal(r.P_eq / 1e3, r.C_req / 1e3);
y.case8.n_cr_overhung = critical_speed('overhung', 80, 48, 300, 76.4, 250, in);
y.case8.n_cr_simply_supported = critical_speed('simply_supported', 40, 24, 100, 1.0, [], in);
y.case9 = struct('m_ring', rgb_mass('ring', in, 240, 2.5, 60), ...
    'm_carrier', rgb_mass('carrier', in, 75, 82.5, 45, 4, 60), 'm_housing', rgb_mass('housing', in, 150, 270, 420), 'm_bearing_bore60', rgb_mass('bearing', in, 60, 1));
end

function [new, old] = folders()
root = fileparts(fileparts(mfilename('fullpath')));
new = fullfile(root, 'sizing');
old = fullfile(root, 'legacy', 'rgb_sizing');
end

% The lines of a file without comments and without the blanks at their ends. A % inside
% single quotes is no comment.
function L = codeOf(file)
L = regexp(strrep(fileread(file), sprintf('\r'), ''), '\n', 'split').';
for k = 1:numel(L)
    quoted = mod(cumsum(L{k} == ''''), 2) == 1;
    at = find(L{k} == '%' & ~quoted, 1);
    if ~isempty(at)
        L{k} = L{k}(1:at - 1);
    end
    L{k} = deblank(L{k});
end
L = L(~cellfun(@isempty, L));
end

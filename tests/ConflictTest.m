classdef ConflictTest < matlab.unittest.TestCase
%CONFLICTTEST Live ranges, conflicts and complete steps of gbd.params.Registry.
%   The first nine tests cover the main conflicts and derived limits: the propeller
%   speed against the tip Mach limit, the cruise speed alone above it, a driver change
%   that flags a later input, the maximum continuous power, the coaxial layout, the
%   propeller speed share in cruise, the design torque and the static tip limit. The
%   others cover optional inputs,
%   values outside their static ranges, whole numbers, the source of a cleared input,
%   the M1 ratio limits, an empty range and the conflict struct itself, whose messages
%   write numbers in the format of their language (gbd.ui.fmt) and round the bounds
%   of the advice inward, and the order of the steps: a rule bounds an input only by
%   inputs of the same or an earlier step.

    methods (Test)
        function testPropSpeedAboveTipLimit(tc)
            reg = studyRegistry(); reg.set('n_prop_rpm', 1750);
            c = reg.conflicts(); c = c(strcmp({c.id}, 'n_prop_rpm'));
            tc.verifyNotEmpty(c); tc.verifyTrue(any(strcmp(c.with, 'M_tip_max')));
            tc.verifyEqual(c.hi, 1703.51, 'AbsTol', 0.01);
        end

        function testPropSpeedInsideLimit(tc)
            reg = studyRegistry(); tc.verifyEmpty(reg.conflicts());
        end

        function testCruiseSpeedAloneExceedsMach(tc)        % a message, not NaN or a complex root
            reg = studyRegistry(); reg.set('V_cruise_kmh', 1100);
            c = reg.conflicts(); tc.verifyTrue(any(strcmp({c.id}, 'V_cruise_kmh')));
            tc.verifyTrue(isnan(reg.value('n_prop_max_rpm')) && isreal(reg.value('n_prop_max_rpm')));
        end

        function testUpstreamChangeFlagsDownstream(tc)       % a later input flagged, its step incomplete
            reg = studyRegistry(); r0 = reg.revision(); reg.set('D_prop_m', 3.0);
            tc.verifyGreaterThan(reg.revision(), r0);
            tc.verifyEqual(reg.value('n_prop_max_rpm'), 1516.12, 'AbsTol', 0.05);
            tc.verifyTrue(any(strcmp({reg.conflicts().id}, 'n_prop_rpm')));
            tc.verifyFalse(reg.stepComplete(2));
        end

        function testMaxContinuousAboveTakeoff(tc)
            reg = studyRegistry(); reg.set('P_MC_kW', 900);
            tc.verifyTrue(any(strcmp({reg.conflicts().id}, 'P_MC_kW')));
        end

        function testCoaxialNotYetAvailable(tc)
            reg = studyRegistry(); reg.set('axis_layout', 'coaxial');
            tc.verifyTrue(any(strcmp({reg.conflicts().id}, 'axis_layout')));
        end

        function testCruisePercentRaisesLimit(tc)
            reg = studyRegistry(); reg.set('n_cruise_pct', 95);
            tc.verifyEqual(reg.value('n_prop_max_rpm'), 1793.17, 'AbsTol', 0.05);
        end

        function testDesignTorqueUsesLimit(tc)
            reg = studyRegistry(); tc.verifyEqual(reg.value('T_design_Nm'), 388.483, 'AbsTol', 1e-3);
            reg.set('T_lim_Nm', 450); tc.verifyEqual(reg.value('T_design_Nm'), 450, 'AbsTol', 1e-12);
            tc.verifyError(@() reg.set('T_design_Nm', 500), 'gbd:params:derived');
        end

        function testStaticTipLimit(tc)
            reg = studyRegistry(); reg.set('M_tip_static_max', 0.65);   % n_prop 1700 → statik uç Mach 0,6984
            c = reg.conflicts(); c = c(strcmp({c.id}, 'n_prop_rpm'));
            tc.verifyNotEmpty(c); tc.verifyEqual(c.hi, 1582.19, 'AbsTol', 0.05);
        end

        function testCruiseSpeedAloneExceedsMachInsideStaticRange(tc)   % a message, not NaN
            % 700 km/h is inside the static range of V_cruise_kmh, but M_tip_max a is
            % only 683.5 km/h: no propeller speed meets the limit.
            reg = studyRegistry();
            reg.set('M_tip_max', 0.6);
            reg.set('V_cruise_kmh', 700);
            C = reg.conflicts();
            tc.verifyEqual({C.id}, {'V_cruise_kmh'});
            tc.verifyEqual(sort(C.with), sort({'M_tip_max', 'h_cruise_m'}));
            tc.verifyEqual(C.hi, 3.6 * 0.6 * gbd.phys.isa(6000), 'RelTol', 1e-12);
            tc.verifySubstring(C.msg_tr, 'M_tip_max');
            tc.verifySubstring(C.msg_en, 'M_tip_max');
            % the bound itself is not allowed (V < 3.6 M_tip_max a), but shown rounded
            % down it is, so the advice includes it and excludes nothing
            shown = sprintf('%.2f', floor(C.hi * 100) / 100);       % 683.4846 -> 683.48 km/h
            tc.verifySubstring(C.msg_en, sprintf('Enter %s km/h or less (allowed range 50 – %s km/h)', shown, shown));
            tc.verifyFalse(contains(C.msg_en, 'excluded'));
            tc.verifyFalse(contains(C.msg_tr, 'hariç'));
            for id = {'n_prop_max_rpm', 'i_min'}
                x = reg.value(id{1});
                tc.verifyTrue(isscalar(x) && isreal(x) && isnan(x), id{1});
            end
            [lo, hi] = gbd.params.rangeOf(reg, 'n_prop_rpm');   % upper bound unknown
            tc.verifyEqual(lo, 22000 / 37.156, 'RelTol', 1e-12);
            tc.verifyTrue(isnan(hi));
            tc.verifyFalse(reg.stepComplete(1));
            tc.verifyFalse(reg.stepComplete(2));
        end

        function testAltitudeOutsideIsaIsFlaggedNotThrown(tc)
            reg = studyRegistry();
            reg.set('h_cruise_m', 12000);              % outside the ISA troposphere
            tc.verifyEqual(reg.value('h_cruise_m'), 12000);
            for id = {'a_cruise_ms', 'n_prop_max_rpm', 'i_min', 'M_tip_cruise'}
                x = reg.value(id{1});
                tc.verifyTrue(isscalar(x) && isreal(x) && isnan(x), id{1});
            end
            tc.verifyEqual(reg.value('M_tip_static'), 0.6984, 'AbsTol', 1e-4);   % needs only a(0)
            C = reg.conflicts();
            tc.verifyEqual({C.id}, {'h_cruise_m'});
            tc.verifyEqual([C.lo C.hi], [0 11000]);
            tc.verifyEqual(C.unit, 'm');
            tc.verifySubstring(C.msg_tr, '0 – 11.000 m');     % each in the number format of its language
            tc.verifySubstring(C.msg_en, '0 – 11,000 m');
            tc.verifyFalse(reg.stepComplete(1));
            tc.verifyFalse(reg.stepComplete(2));       % the tip limit of n_prop_rpm is unknown
            reg.set('h_cruise_m', -100);
            C = reg.conflicts();
            tc.verifyEqual({C.id}, {'h_cruise_m'});
            reg.set('h_cruise_m', 6000);
            tc.verifyEmpty(reg.conflicts());
            tc.verifyEqual(reg.value('n_prop_max_rpm'), 1703.51, 'AbsTol', 0.01);
        end

        function testStaticRangeIsFlaggedNotThrown(tc)
            reg = studyRegistry();
            reg.set('P_TO_kW', 20000);                 % above the static 12000 kW
            tc.verifyEqual(reg.value('P_TO_kW'), 20000);
            C = reg.conflicts();
            tc.verifyEqual({C.id}, {'P_TO_kW'});       % P_MC_kW <= P_TO_kW waits for a valid P_TO_kW
            tc.verifyEqual([C.lo C.hi], [50 12000]);
            tc.verifyEqual(C.unit, 'kW');
            for id = {'T_TO_Nm', 'T_design_Nm', 'T_prop_Nm'}   % computed from it
                tc.verifyTrue(isnan(reg.value(id{1})), id{1});
            end
            tc.verifyEqual(reg.value('T_MC_Nm'), 388.483, 'AbsTol', 1e-3);   % does not need it
            reg.set('P_TO_kW', 895);
            tc.verifyEmpty(reg.conflicts());
            tc.verifyEqual(reg.value('T_design_Nm'), 388.483, 'AbsTol', 1e-3);
        end

        function testWholeNumbers(tc)
            reg = studyRegistry();
            reg.set('prop_blades', 4.5);
            C = reg.conflicts();
            tc.verifyEqual({C.id}, {'prop_blades'});
            tc.verifyEqual([C.lo C.hi], [2 8]);
            tc.verifySubstring(C.msg_tr, 'tam sayı');
            tc.verifySubstring(C.msg_en, 'whole number');
            tc.verifyFalse(reg.stepComplete(2));
            reg.set('prop_blades', 5);
            reg.set('planet_counts', [3 4.5]);
            C = reg.conflicts();
            tc.verifyEqual({C.id}, {'planet_counts'});
            tc.verifySubstring(C.msg_en, 'whole number');
            reg.set('planet_counts', [3 6]);           % K_gamma is tabulated for 3-5 planets
            C = reg.conflicts();
            tc.verifyEqual({C.id}, {'planet_counts'});
            tc.verifyEqual([C.lo C.hi], [3 5]);
            reg.set('planet_counts', [4 5]);
            tc.verifyEmpty(reg.conflicts());
            tc.verifyTrue(reg.stepComplete(2));
        end

        function testOptionalInputs(tc)
            % T_lim_Nm and M_tip_static_max may be left out: NaN or [] means not given.
            reg = gbd.params.Registry();
            for id = {'T_lim_Nm', 'M_tip_static_max'}
                tc.verifyTrue(isnan(reg.value(id{1})), id{1});
                tc.verifyEqual(reg.source(id{1}), '', id{1});
            end
            reg = studyRegistry();                     % the study gives neither
            tc.verifyTrue(reg.stepComplete(1));
            tc.verifyTrue(reg.stepComplete(3));
            reg.set('T_lim_Nm', 450, "kütüphane: deneme");
            tc.verifyEqual(reg.source('T_lim_Nm'), 'kütüphane: deneme');
            reg.set('T_lim_Nm', []);                   % cleared: not given again
            tc.verifyTrue(isnan(reg.value('T_lim_Nm')));
            tc.verifyEqual(reg.source('T_lim_Nm'), '');
            tc.verifyEqual(reg.value('T_design_Nm'), 388.483, 'AbsTol', 1e-3);
            reg.set('T_lim_Nm', NaN);
            tc.verifyTrue(isnan(reg.value('T_lim_Nm')));
            tc.verifyEmpty(reg.conflicts());
            reg.set('M_tip_static_max', 0.3);          % below its static range
            C = reg.conflicts();
            tc.verifyEqual({C.id}, {'M_tip_static_max'});
            tc.verifyEqual([C.lo C.hi], [0.5 0.95]);
            reg.set('M_tip_static_max', 0.8);          % allows 1947 rpm: no conflict
            tc.verifyEmpty(reg.conflicts());
        end

        function testClearedInputHasNoSource(tc)
            reg = studyRegistry();
            reg.set('P_TO_kW', []);
            tc.verifyEmpty(reg.value('P_TO_kW'));
            tc.verifyEqual(reg.source('P_TO_kW'), '');
            tc.verifyEmpty(reg.value('T_TO_Nm'));
            tc.verifyEmpty(reg.conflicts());           % an unfilled input is not a conflict
            tc.verifyFalse(reg.stepComplete(1));
        end

        function testConflictStructAndMessages(tc)
            reg = studyRegistry();
            reg.set('n_prop_rpm', 1750);
            C = reg.conflicts();
            tc.verifyEqual(fieldnames(C)', {'id', 'with', 'lo', 'hi', 'unit', 'msg_tr', 'msg_en'});
            tc.verifyEqual({C.id}, {'n_prop_rpm'});
            tc.verifyEqual(C.with{1}, 'M_tip_max');    % the limit first, then the inputs behind n_prop_max_rpm
            tc.verifyEqual(sort(C.with), sort({'M_tip_max', 'h_cruise_m', 'V_cruise_kmh', ...
                'D_prop_m', 'n_cruise_pct'}));
            tc.verifyEqual(C.lo, 22000 / 37.156, 'RelTol', 1e-12);
            tc.verifyEqual(C.unit, 'rpm');
            % numbers in the format of each language: Turkish 1.703,5, English 1,703.5
            for t = {'n_prop_rpm = 1.750 rpm', 'M_tip_max = 0,85', '1.703,5 rpm ya da altında bir değer girin'}
                tc.verifySubstring(C.msg_tr, t{1});
            end
            for t = {'n_prop_rpm = 1,750 rpm', 'M_tip_max = 0.85', 'Enter 1,703.5 rpm or less'}
                tc.verifySubstring(C.msg_en, t{1});
            end
            % a dot in Turkish only groups three digits
            tc.verifyEmpty(regexp(C.msg_tr, '\d\.(\d{1,2}|\d{4,})(?!\d)', 'match'), 'a decimal point in the Turkish text');
            reg.set('axis_layout', 'coaxial');
            c = reg.conflicts(); c = c(strcmp({c.id}, 'axis_layout'));
            tc.verifySubstring(c.msg_tr, 'M1 kaçık eksen ister; eş eksenli mimariler Plan 2''de');
            tc.verifyTrue(iscell(c.with) && isempty(c.with));
            tc.verifyTrue(isnan(c.lo) && isnan(c.hi));
            reg = studyRegistry();
            reg.set('V_cruise_kmh', 1100);             % the message names the tip limit
            c = reg.conflicts(); c = c(strcmp({c.id}, 'V_cruise_kmh'));
            tc.verifyTrue(any(strcmp(c.with, 'M_tip_max')));
            tc.verifySubstring(c.msg_tr, 'uç Mach');
            tc.verifySubstring(c.msg_tr, 'M_tip_max');
            tc.verifySubstring(c.msg_en, 'tip Mach');
        end

        function testAdviceBoundsRoundInward(tc)
            % the advice shows an upper bound rounded down and a lower bound rounded up,
            % so a value entered as shown is allowed (nearest would give 1582.2 and 538.27)
            reg = studyRegistry();
            reg.set('M_tip_static_max', 0.65);         % n_static_max = 1582.1868 rpm
            c = reg.conflicts();
            tc.assertEqual({c.id}, {'n_prop_rpm'});
            tc.verifySubstring(c.msg_en, 'Enter 1,582.1 rpm or less (allowed range 592.1 – 1,582.1 rpm)');
            tc.verifySubstring(c.msg_tr, '1.582,1 rpm ya da altında bir değer girin (izinli aralık 592,1 – 1.582,1 rpm)');
            reg = studyRegistry();
            reg.set('n_out_rpm', 20000);
            reg.set('n_prop_rpm', 500);                % below 20000/37.156 = 538.2711 rpm
            c = reg.conflicts();
            tc.assertEqual({c.id}, {'n_prop_rpm'});
            tc.verifySubstring(c.msg_en, 'Enter 538.28 rpm or more (allowed range 538.28 – 1,703.5 rpm)');
            tc.verifySubstring(c.msg_tr, '538,28 rpm ya da üstünde bir değer girin');
            tc.verifySubstring(c.msg_tr, 'i = n_out_rpm/n_prop_rpm = 40 > 37,156');
        end

        function testRangeOf(tc)
            reg = gbd.params.Registry();               % nothing given yet: the static range
            [lo, hi] = gbd.params.rangeOf(reg, 'n_prop_rpm');
            tc.verifyEqual([lo hi], [300 6000]);
            reg = studyRegistry();
            [lo, hi] = gbd.params.rangeOf(reg, 'n_prop_rpm');
            tc.verifyEqual(lo, 22000 / 37.156, 'RelTol', 1e-12);
            tc.verifyEqual(hi, 1703.51, 'AbsTol', 0.01);
            [lo, hi] = gbd.params.rangeOf(reg, 'P_MC_kW');
            tc.verifyEqual([lo hi], [50 895]);
            [lo, hi] = gbd.params.rangeOf(reg, 'V_cruise_kmh');
            tc.verifyEqual([lo hi], [50 950]);
            [lo, hi] = gbd.params.rangeOf(reg, 'planet_counts');
            tc.verifyEqual([lo hi], [3 5]);
            reg.set('M_tip_static_max', 0.65);
            [~, hi] = gbd.params.rangeOf(reg, 'n_prop_rpm');
            tc.verifyEqual(hi, 0.65 * gbd.phys.isa(0) * 60 / (pi * 2.67), 'RelTol', 1e-12);
            [lo, hi] = gbd.params.rangeOf(reg, 'axis_layout');      % no numeric range
            tc.verifyTrue(isnan(lo) && isnan(hi));
            [lo, hi] = gbd.params.rangeOf(reg, 'T_TO_Nm');
            tc.verifyTrue(isnan(lo) && isnan(hi));
            tc.verifyError(@() gbd.params.rangeOf(reg, 'no_such_id'), 'gbd:params:unknown');
        end

        function testRatioLimitsOfM1(tc)
            [~, ~, k] = gbd.params.definitions();
            tc.verifyEqual([k.M1_ratio_min k.M1_ratio_max], [6.933 37.156]);
            reg = studyRegistry();
            reg.set('n_prop_rpm', 500);                % i = 44 > 37.156
            C = reg.conflicts();
            tc.verifyEqual({C.id}, {'n_prop_rpm'});
            tc.verifyEqual(C.with, {'n_out_rpm'});
            tc.verifyEqual(C.lo, 22000 / 37.156, 'RelTol', 1e-12);
            tc.verifySubstring(C.msg_en, '37.156');
            reg.set('M_tip_max', 1);                   % the tip limit allows 5552 rpm
            reg.set('D_prop_m', 1);
            reg.set('n_prop_rpm', 3500);               % i = 6.29 < 6.933
            C = reg.conflicts();
            tc.verifyEqual({C.id}, {'n_prop_rpm'});
            tc.verifyEqual(C.with, {'n_out_rpm'});
            tc.verifyEqual(C.hi, 22000 / 6.933, 'RelTol', 1e-12);
            tc.verifySubstring(C.msg_en, '6.933');
        end

        function testEmptyRange(tc)
            % A large propeller, a low tip Mach limit and a high cruise altitude leave
            % no propeller speed that meets the tip limit inside the M1 ratio range.
            reg = studyRegistry();
            reg.set('h_cruise_m', 11000);
            reg.set('M_tip_max', 0.5);
            reg.set('D_prop_m', 6.5);
            C = reg.conflicts();
            tc.verifyEqual({C.id}, {'n_prop_rpm'});
            n_max = 60 * sqrt((0.5 * gbd.phys.isa(11000))^2 - (450 / 3.6)^2) / (pi * 6.5);   % 230.3 rpm
            tc.verifyEqual(C.hi, n_max, 'RelTol', 1e-12);
            tc.verifyEqual(C.lo, 22000 / 37.156, 'RelTol', 1e-12);
            tc.verifyTrue(all(ismember({'n_out_rpm', 'M_tip_max', 'D_prop_m'}, C.with)));
            tc.verifySubstring(C.msg_tr, 'boş');
            tc.verifySubstring(C.msg_en, 'empty');
        end

        function testConflictClearsWhenUpstreamAllows(tc)    % a driver change that clears a conflict
            reg = studyRegistry();
            reg.set('n_prop_rpm', 1750);
            tc.verifyFalse(reg.stepComplete(2));
            reg.set('n_cruise_pct', 95);               % n_prop_max 1793 rpm
            tc.verifyEmpty(reg.conflicts());
            tc.verifyTrue(reg.stepComplete(2));
        end

        function testStepComplete(tc)
            reg = gbd.params.Registry();
            tc.verifyFalse(reg.stepComplete(1));       % no engine data yet
            tc.verifyFalse(reg.stepComplete(2));
            tc.verifyTrue(reg.stepComplete(3));        % every step 3 input has a default or is optional
            reg = studyRegistry();
            tc.verifyTrue(reg.stepComplete(1) && reg.stepComplete(2) && reg.stepComplete(3));
            reg.set('axis_layout', 'coaxial');
            tc.verifyFalse(reg.stepComplete(1));
            tc.verifyTrue(reg.stepComplete(2));
            tc.verifyError(@() reg.stepComplete(4), 'gbd:params:unknown');
        end

        function testRuleBoundsReadTheirDepends(tc)
            % A bound reads exactly the ids in its depends list: it applies only once
            % they are given, and its conflict names the inputs behind them.
            [~, rules] = gbd.params.definitions();
            for r = rules(strcmp({rules.kind}, 'bound'))
                t = regexp(func2str(r.bound), '\<v\.(\w+)', 'tokens');
                used = unique(cellfun(@(c) c{1}, t, 'UniformOutput', false));
                tc.verifyEqual(used, sort(r.depends), r.id);
            end
        end

        function testRulesBoundByTheSameOrEarlierSteps(tc)
            % A rule bounds an input only by inputs of its own step or an earlier one
            % (derived values resolved to the inputs behind them). Its conflict then lands
            % on the later input, which stays editable while the app keeps the steps after
            % an incomplete one closed: a limit can never lock the step it is entered in.
            [defs, rules] = gbd.params.definitions();
            step = containers.Map({defs.id}, num2cell([defs.step]));
            for r = rules
                for id = inputsBehind(defs, r.depends)
                    tc.verifyLessThanOrEqual(step(id{1}), step(r.id), [r.id ' is bounded by ' id{1}]);
                end
            end
            % the static tip Mach limit is a design driver beside the cruise one
            ids = {defs.id};
            tc.verifyEqual(step('M_tip_static_max'), 1);
            tc.verifyEqual(find(strcmp(ids, 'M_tip_static_max')), find(strcmp(ids, 'M_tip_max')) + 1);
        end
    end
end

function ids = inputsBehind(defs, todo)
% The inputs that the ids in todo stand for: inputs themselves, derived values replaced
% by the inputs they are computed from, transitively.
ids = {};
while ~isempty(todo)
    d = defs(strcmp({defs.id}, todo{1}));
    todo(1) = [];
    if strcmp(d.kind, 'derived')
        todo = [todo, d.depends]; %#ok<AGROW>
    elseif ~any(strcmp(ids, d.id))
        ids{end + 1} = d.id; %#ok<AGROW>
    end
end
end

classdef ConflictTest < matlab.unittest.TestCase
%CONFLICTTEST Live ranges, conflicts and complete steps of gbd.params.Registry.
%   The first thirteen tests cover the main conflicts and derived limits: the propeller
%   speed against the tip Mach limit, the cruise speed alone above it, a driver change
%   that flags a later input, the maximum continuous power, the coaxial layout, which M4
%   gives, the architecture against the propeller axis and rotation (and the selectable
%   architectures behind its choices), a forced M4 against them, the propeller speed
%   share in cruise, the design torque, the static tip limit and the static tip Mach
%   number below one. The others cover optional inputs, values outside their static
%   ranges, whole numbers, the source of a cleared input, the ratio hull of the
%   selectable architectures (the window of a forced one), an empty range and the
%   conflict struct itself, whose messages write numbers in the format of their language
%   (gbd.ui.fmt) and round the bounds of the advice inward, and the rules themselves: a
%   rule reads exactly its depends, and it bounds an input only by inputs of the same or
%   an earlier step.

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

        function testCoaxialAutoSelectsM2AndM4(tc)
            % M2 and M4 give a coaxial axis: with the study's forced M1 the coaxial layout
            % is a conflict of architecture, not of the axis; with auto (prop_rotation
            % 'any') M2 and M4 are selectable and the architecture has no conflict, the
            % propeller speed being bounded by the hull of their windows, from the lower
            % end of M4 to the upper end of M2
            reg = studyRegistry(); reg.set('axis_layout', 'coaxial');
            ids = {reg.conflicts().id};
            tc.verifyTrue(any(strcmp(ids, 'architecture')));
            tc.verifyFalse(any(strcmp(ids, 'axis_layout')));
            reg.set('architecture', 'auto');
            tc.verifyEqual(gbd.arch.allowedChoices('coaxial', 'any'), {'auto', 'M2', 'M4'});
            tc.verifyEmpty(reg.conflicts());                           % the study's i = 12.94: in M2's window
            reg.set('n_out_rpm', 33000); reg.set('n_prop_rpm', 300);   % i = 110 > 100
            c = conflictOf(reg, 'n_prop_rpm');
            tc.verifySubstring(c.msg_tr, 'seçilebilir mimarilerin (M2, M4) oran pencerelerinin zarfı 2,566 – 100 dışında');
            reg.set('n_out_rpm', 9000); reg.set('n_prop_rpm', 1700);   % i = 5.29, inside the window of M4
            tc.verifyEmpty(reg.conflicts());
        end

        function testArchitectureConflictsWithAxisAndRotation(tc)
            reg = studyRegistry();                                    % M1, offset
            reg.set('prop_rotation', 'same');
            c = conflictOf(reg, 'architecture');
            tc.verifyEqual(sort(c.with), {'axis_layout', 'prop_rotation'});
            tc.verifySubstring(c.msg_tr, 'M1'); tc.verifySubstring(c.msg_en, 'opposite');
            reg.set('prop_rotation', 'any'); reg.set('axis_layout', 'coaxial');
            tc.verifyNotEmpty(conflictOf(reg, 'architecture'));       % M1 needs an offset axis
            reg.set('prop_rotation', 'opposite'); reg.set('architecture', 'auto');
            c = conflictOf(reg, 'architecture');                      % the coaxial M4 turns the same way
            tc.verifySubstring(c.msg_tr, 'coaxial'); tc.verifySubstring(c.msg_en, 'opposite');
            reg.set('axis_layout', 'any'); tc.verifyEmpty(reg.conflicts());
        end

        function testForcedM4AgainstTheAxisAndRotation(tc)
            % a forced M4 names what it needs or does against the inputs that do not
            % match it: the coaxial axis, the same direction of rotation; then the
            % architectures to choose instead, or what to change when none is selectable
            reg = studyRegistry(); reg.set('architecture', 'M4');      % the study: offset, rotation any
            c = conflictOf(reg, 'architecture');
            tc.verifyEqual(c.msg_tr, ['architecture = M4, M4 eş eksen ister; axis_layout = offset ile ' ...
                'çelişiyor. Otomatik ya da şunlardan birini seçin: M0, M1, M3.']);
            tc.verifyEqual(c.msg_en, ['architecture = M4: M4 needs a coaxial propeller axis; conflicts with ' ...
                'axis_layout = offset. Choose automatic or one of these: M0, M1, M3.']);
            tc.verifyEqual(c.with, {'axis_layout', 'prop_rotation'});
            reg.set('axis_layout', 'coaxial'); reg.set('prop_rotation', 'opposite');
            c = conflictOf(reg, 'architecture');
            tc.verifyEqual(c.msg_tr, ['architecture = M4, M4 pervaneyi motor çıkış miline göre aynı yönde ' ...
                'döndürür; prop_rotation = opposite ile çelişiyor. axis_layout ya da prop_rotation değiştirin.']);
            tc.verifyEqual(c.msg_en, ['architecture = M4: M4 turns the propeller in the same direction as the ' ...
                'engine output shaft; conflicts with prop_rotation = opposite. Change axis_layout or prop_rotation.']);
            reg.set('axis_layout', 'any');                             % M0 and M1 turn opposite: selectable
            c = conflictOf(reg, 'architecture');
            tc.verifySubstring(c.msg_tr, 'prop_rotation = opposite ile çelişiyor. Otomatik ya da şunlardan birini seçin: M0, M1.');
            % the ratio is bounded by the window of the forced M4 even when the axis asked
            % for makes it unselectable, and the message names it as the forced one
            reg.set('prop_rotation', 'any'); reg.set('axis_layout', 'offset');
            c = conflictOf(reg, 'n_prop_rpm');                         % the study's i = 12.94
            tc.verifyEqual(c.lo, 22000 / 10, 'RelTol', 1e-12);
            tc.verifySubstring(c.msg_tr, 'i = 12,94, zorlanan mimarinin (M4) oran penceresi 2,566 – 10 dışında');
            tc.verifySubstring(c.msg_en, ['i = 12.94, outside the ratio window of the forced architecture (M4), ' ...
                '2.566 – 10']);
            tc.verifyFalse(contains(c.msg_en, '10.000'), c.msg_en);    % a whole end without decimals
            tc.verifyFalse(contains(c.msg_tr, 'seçilebilir'));
            % the window written rounded inward, as the screening writes it, a whole end bare
            window = gbd.arch.windowText([gbd.arch.hull('M4', 'offset', 'any', 'lo'), ...
                gbd.arch.hull('M4', 'offset', 'any', 'hi')], 'tr');
            tc.verifyEqual(window, '2,566 – 10');
            tc.verifySubstring(c.msg_tr, sprintf('oran penceresi %s dışında', window));
        end

        function testSelectableArchitecturesAndTheirChoices(tc)
            % the architectures of the catalog whose propeller axis and rotation match
            % ('any' matches each), in catalog order; the choices of architecture they
            % allow: auto first, then them, or none at all
            C = gbd.arch.catalog();
            tc.verifyEqual(gbd.arch.selectable('any', 'any'), {C.code});
            for k = 1:numel(C)
                for asked = {{C(k).axis, C(k).rotation}, {C(k).axis, 'any'}, {'any', C(k).rotation}}
                    tc.verifyTrue(any(strcmp(gbd.arch.selectable(asked{1}{:}), C(k).code)), C(k).code);
                end
            end
            tc.verifyFalse(any(strcmp(gbd.arch.selectable('coaxial', 'any'), 'M1')));
            tc.verifyFalse(any(strcmp(gbd.arch.selectable('any', 'same'), 'M1')));
            tc.verifyFalse(any(strcmp(gbd.arch.selectable('offset', 'any'), 'M4')));
            tc.verifyFalse(any(strcmp(gbd.arch.selectable('any', 'opposite'), 'M4')));
            tc.verifyEqual(gbd.arch.selectable('coaxial', 'opposite'), {});    % none in the catalog
            tc.verifyEqual(gbd.arch.allowedChoices('any', 'any'), [{'auto'}, {C.code}]);
            tc.verifyEqual(gbd.arch.allowedChoices('coaxial', 'opposite'), {});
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

        function testStaticTipMachBelowOne(tc)
            reg = studyRegistry(); reg.set('n_cruise_pct', 50); reg.set('n_prop_rpm', 2500);
            c = conflictOf(reg, 'n_prop_rpm');
            tc.verifyEqual(c.hi, 60 * gbd.phys.isa(0) / (pi * 2.67), 'AbsTol', 1e-9);   % 2434.13 rpm
            tc.verifyTrue(any(strcmp(c.with, 'D_prop_m')));
            % the reason in both languages with the static tip Mach number at the speed
            % entered, as the other tip conflicts give theirs (π 2,67 m 2500 rpm/60 over
            % a(0) = 340,29 m/s is 1,0271), the bound of the advice rounded down
            tc.verifyEqual(reg.value('M_tip_static'), 1.0271, 'AbsTol', 5e-5);
            tc.verifySubstring(c.msg_tr, ['statik uç Mach 1''e ulaşıyor (ses üstü uç hızı; bu devirde ' ...
                'M_tip_static = ' gbd.ui.fmt(reg.value('M_tip_static'), 'tr') ')']);
            tc.verifySubstring(c.msg_tr, 'M_tip_static = 1,0271)');
            tc.verifySubstring(c.msg_tr, '2.434,1 rpm');
            tc.verifySubstring(c.msg_en, ['static tip Mach number reaches 1 (supersonic tip speed; at this ' ...
                'speed M_tip_static = 1.0271)']);
            tc.verifySubstring(c.msg_en, '2,434.1 rpm');
            reg.set('n_prop_rpm', 2400); tc.verifyEmpty(reg.conflicts());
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
            for id = {'P_rated_kW', 'T_TO_Nm', 'T_design_Nm', 'T_prop_Nm'}   % computed from it
                tc.verifyTrue(isnan(reg.value(id{1})), id{1});
            end
            tc.verifyTrue(isnan(reg.value('T_MC_Nm')));   % min(P_MC, P_rated): the rated power needs it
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

        function testExplainGivesTheInputsThatResolveIt(tc)
            % the tip Mach conflict of a PT6A-like propeller at the study's cruise point:
            % the propeller speed down to its live maximum; the tip Mach limit up and the
            % diameter and the cruise share of the speed down, each to where the conflict
            % goes, rounded inward as shown it resolves it and a little beyond it does
            % not; the cruise speed and altitude, which cannot within their ranges, left out
            reg = studyRegistry();
            reg.set('D_prop_m', 2.362);
            reg.set('n_prop_rpm', 2189.4);
            P = reg.explain('n_prop_rpm');
            tc.verifyEqual(fieldnames(P)', {'id', 'why_tr', 'why_en', 'fixes'});
            tc.verifyEqual(P.why_tr, 'uç Mach sınırıyla çelişiyor (M_tip_max = 0,85; bu devirde seyirde M_tip = 0,9425)');
            tc.verifySubstring(P.why_en, 'conflicts with the tip Mach limit');
            tc.verifyEqual({P.fixes.id}, {'n_prop_rpm', 'M_tip_max', 'D_prop_m', 'n_cruise_pct'});
            tc.verifyEqual({P.fixes.direction}, {'down', 'up', 'down', 'down'});
            [~, hi] = gbd.params.rangeOf(reg, 'n_prop_rpm');
            tc.verifyEqual(P.fixes(1).bound, hi);
            verifyFixesResolve(tc, reg, P);
            for f = P.fixes                                     % a little beyond: not
                t = copy(reg);
                t.set(f.id, f.bound * (1 + 1e-4 * (2 * strcmp(f.direction, 'down') - 1)));
                tc.verifyNotEmpty(t.conflicts(), f.id);
            end
            tc.verifyEqual(reg.value('n_prop_rpm'), 2189.4);  % the registry itself is unchanged
            tc.verifyEmpty(reg.explain('P_TO_kW'));           % no conflict: nothing to explain
            % a choice: the choices of it, and of each choice behind it, that resolve it
            reg = studyRegistry();
            reg.set('architecture', 'M4');
            P = reg.explain('architecture');
            tc.verifyEqual({P.fixes.id}, {'architecture', 'axis_layout'});
            tc.verifyEqual({P.fixes.direction}, {'choose', 'choose'});
            tc.verifyEqual(P.fixes(1).choices, {'auto', 'M0', 'M1', 'M3'});
            tc.verifyEqual(P.fixes(2).choices, {'coaxial', 'any'});
            % an empty range (the tip limit below the hull's lowest speed): the propeller
            % speed cannot resolve it, the tip limit and the diameter can
            reg = studyRegistry();
            reg.set('M_tip_max', 0.5);
            reg.set('V_cruise_kmh', 500);
            [lo, hi] = gbd.params.rangeOf(reg, 'n_prop_rpm');
            tc.assertGreaterThan(lo, hi);
            P = reg.explain('n_prop_rpm');
            tc.verifyEqual({P.fixes.id}, {'M_tip_max', 'D_prop_m'});
            tc.verifySubstring(P.why_tr, 'izinli aralık boş');
            verifyFixesResolve(tc, reg, P);
        end

        function testExplainOffersNoFixThatBreaksAnotherInput(tc)
            % a fix counts only when a side of the live range of the input known before
            % stays known and no input clear before comes into conflict: lowering the tip Mach
            % limit below V/a leaves the propeller speed unbounded but puts the cruise
            % speed in conflict, so it is not offered (raising it would need more than 1)
            reg = studyRegistry();
            reg.set('V_cruise_kmh', 600);
            reg.set('n_prop_rpm', 2000);
            P = reg.explain('n_prop_rpm');
            tc.verifyFalse(any(strcmp({P.fixes.id}, 'M_tip_max')));
            tc.verifyTrue(any(strcmp({P.fixes.id}, 'D_prop_m')));
            verifyFixesResolve(tc, reg, P);
            % a ratio above the hull of auto with an offset axis (M1): the same direction
            % of rotation leaves no architecture selectable, so it is not offered; the
            % output speed resolves it only on part of its range (below it the ratio
            % falls under the window), which the steps find; a coaxial axis, or any,
            % makes M2 selectable, whose window reaches 100
            reg = studyRegistry();
            reg.set('architecture', 'auto');
            reg.set('n_prop_rpm', 500);
            P = reg.explain('n_prop_rpm');
            tc.verifyEqual({P.fixes.id}, {'n_prop_rpm', 'n_out_rpm', 'axis_layout'});
            out = P.fixes(2);
            tc.verifyEqual(out.direction, 'down');
            tc.verifyEqual(out.bound, 500 * 37.156, 'AbsTol', 1);     % ≈ 18.578 rpm
            tc.verifyEqual(P.fixes(3).choices, {'coaxial', 'any'});
            verifyFixesResolve(tc, reg, P);
        end

        function testExplainOffersWholeNumbers(tc)
            % a value inside its range but not whole: the whole numbers next to it; in a
            % row, each element that is not whole with the whole numbers to replace it by
            reg = studyRegistry();
            reg.set('prop_blades', 3.5);
            P = reg.explain('prop_blades');
            tc.verifyEqual({P.fixes.direction}, {'whole'});
            tc.verifyEqual(P.fixes.choices, struct('value', 3.5, 'numbers', [3 4]));
            verifyFixesResolve(tc, reg, P);
            [html, ~] = gbd.ui.conflictHtml(reg, reg.conflicts(), 'tr');
            tc.verifySubstring(html, '→ tam sayı girin: 3 ya da 4');
            [html, ~] = gbd.ui.conflictHtml(reg, reg.conflicts(), 'en');
            tc.verifySubstring(html, '→ enter a whole number: 3 or 4');
            reg = studyRegistry();
            reg.set('planet_counts', [3 4.5]);
            P = reg.explain('planet_counts');
            tc.verifyEqual({P.fixes.direction}, {'whole'});
            tc.verifyEqual(P.fixes.choices, struct('value', 4.5, 'numbers', [4 5]));
            verifyFixesResolve(tc, reg, P);
            [html, ~] = gbd.ui.conflictHtml(reg, reg.conflicts(), 'tr');
            tc.verifySubstring(html, '→ 4,5 yerine 4 ya da 5 girin');
            [html, ~] = gbd.ui.conflictHtml(reg, reg.conflicts(), 'en');
            tc.verifySubstring(html, '→ replace 4.5 with 4 or 5');
            reg.set('planet_counts', [3.5 4.5]);                % never one merged list
            P = reg.explain('planet_counts');
            tc.verifyEqual(P.fixes.choices, struct('value', {3.5, 4.5}, 'numbers', {[3 4], [4 5]}));
            verifyFixesResolve(tc, reg, P);
            [html, ~] = gbd.ui.conflictHtml(reg, reg.conflicts(), 'tr');
            tc.verifySubstring(html, '→ 3,5 yerine 3 ya da 4 girin; 4,5 yerine 4 ya da 5 girin');
            [html, ~] = gbd.ui.conflictHtml(reg, reg.conflicts(), 'en');
            tc.verifySubstring(html, '→ replace 3.5 with 3 or 4; replace 4.5 with 4 or 5');
            % a whole-number input whose live bound is not whole: the bound rounded inward
            reg = gbd.params.Registry([toyInput('a', 0, 20), toyInput('b', 0, 20)], ...
                [toyWhole('b'), toyBound('b', '<=', {'a'}, @(v) v.a)]);
            reg.set('a', 7.5);
            reg.set('b', 9);
            P = reg.explain('b');
            own = P.fixes(strcmp({P.fixes.id}, 'b'));
            tc.assertNumElements(own, 1);
            tc.verifyEqual(own.direction, 'down');
            tc.verifyEqual(own.bound, 7);
            verifyFixesResolve(tc, reg, P);
        end

        function testOwnRangeSearchOfAWholeNumberInput(tc)
            % a whole-number input whose own edge puts another input into conflict: the
            % search inward from the edge tries whole numbers, so it finds the whole
            % number nearest to the edge that resolves it (b <= a = 7.5: the edge is 7,
            % where c <= 4 |b - 7.5| = 2 breaks c = 6; at 6 the bound of c is 6)
            reg = gbd.params.Registry([toyInput('a', 0, 20), toyInput('b', 0, 20), toyInput('c', 0, 20)], ...
                [toyWhole('b'), toyBound('b', '<=', {'a'}, @(v) v.a), ...
                 toyBound('c', '<=', {'b'}, @(v) 4 * abs(v.b - 7.5))]);
            reg.set('a', 7.5);
            reg.set('b', 9);
            reg.set('c', 6);
            tc.assertEqual({reg.conflicts().id}, {'b'});
            P = reg.explain('b');
            own = P.fixes(strcmp({P.fixes.id}, 'b'));
            tc.assertNumElements(own, 1);
            tc.verifyEqual(own.direction, 'down');
            tc.verifyEqual(own.bound, 6);
            verifyFixesResolve(tc, reg, P);
        end

        function testExplainSearchesTheInputsOwnRange(tc)
            % the edge of the input's own range puts another input into conflict: the
            % value nearest to it inside the range that does not. A cruise speed above
            % the tip Mach limit (V < 3.6 M_tip,max a, about 854 km/h) at 1.200 rpm: near
            % the edge the propeller speed would break its tip limit, so the speed goes
            % down to about 604 km/h, where nothing is in conflict
            reg = studyRegistry();
            reg.set('M_tip_max', 0.75);
            reg.set('n_prop_rpm', 1200);
            reg.set('V_cruise_kmh', 900);
            tc.assertEqual({reg.conflicts().id}, {'V_cruise_kmh'});
            P = reg.explain('V_cruise_kmh');
            f = P.fixes(strcmp({P.fixes.id}, 'V_cruise_kmh'));
            tc.assertNumElements(f, 1);
            tc.verifyEqual(f.direction, 'down');
            tc.verifyEqual(f.bound, 604, 'AbsTol', 2);
            verifyFixesResolve(tc, reg, P);
        end

        function testExplainWhenAnotherSideIsUnknown(tc)
            % a side of the range already unknown (the diameter above its static range
            % leaves the tip limit unknown) does not keep a fix from counting: the
            % propeller speed up to the hull's lowest speed still resolves its conflict,
            % as do the output speed and a coaxial axis (M2)
            reg = studyRegistry();
            reg.set('architecture', 'auto');
            reg.set('n_prop_rpm', 500);
            reg.set('D_prop_m', 7);
            [lo, hi] = gbd.params.rangeOf(reg, 'n_prop_rpm');
            tc.assertEqual(lo, 22000 / 37.156, 'RelTol', 1e-12);
            tc.assertTrue(isnan(hi));
            P = reg.explain('n_prop_rpm');
            tc.verifyEqual({P.fixes.id}, {'n_prop_rpm', 'n_out_rpm', 'axis_layout'});
            own = P.fixes(strcmp({P.fixes.id}, 'n_prop_rpm'));
            tc.assertNumElements(own, 1);
            tc.verifyEqual(own.direction, 'up');
            tc.verifyEqual(gbd.ui.fmt(own.bound, 'tr', 'Round', 'up'), '592,1');
            for f = P.fixes                         % its own conflict goes, nothing new comes
                if any(strcmp(f.direction, {'down', 'up'}))
                    values = {gbd.ui.parseNum(gbd.ui.fmt(f.bound, 'en', 'Round', f.direction), 'en')};
                else
                    values = f.choices;             % each choice of the axis
                end
                for v = values
                    t = copy(reg);
                    t.set(f.id, v{1});
                    tc.verifyEqual({t.conflicts().id}, {'D_prop_m'}, f.id);
                    t.set('D_prop_m', 2.67);        % the advice holds once D is fixed too
                    tc.verifyEmpty(t.conflicts(), f.id);
                end
            end
        end

        function testResolvesKeepsOtherInputsClear(tc)
            % alone decisive: a value that resolves the conflict but puts an input clear
            % before into conflict (c >= a) does not count, while the range of the input
            % in conflict (b <= a) stays known
            reg = gbd.params.Registry([toyInput('a', 0, 10), toyInput('b', 0, 10), toyInput('c', 0, 10)], ...
                [toyBound('b', '<=', {'a'}, @(v) v.a), toyBound('c', '>=', {'a'}, @(v) v.a)]);
            reg.set('a', 2);
            reg.set('b', 5);
            reg.set('c', 3);
            tc.assertEqual({reg.conflicts().id}, {'b'});
            P = reg.explain('b');
            tc.verifyEqual({P.fixes.id}, {'b'});                % a up to 5 would break c
            verifyFixesResolve(tc, reg, P);
        end

        function testResolvesKeepsKnownSidesKnown(tc)
            % alone decisive: a value that leaves the bound of the input in conflict
            % unknown (d = 10 - a cannot be computed above a = 5) does not count, though
            % no other input comes into conflict
            reg = gbd.params.Registry([toyInput('a', 2, 10), toyInput('b', 0, 20), ...
                toyDerived('d', {'a'}, @(v) 10 - v.a + 0 ./ (v.a <= 5))], ...
                toyBound('b', '<=', {'d'}, @(v) v.d));
            reg.set('a', 2);
            reg.set('b', 9);
            tc.assertEqual({reg.conflicts().id}, {'b'});
            P = reg.explain('b');
            tc.verifyEqual({P.fixes.id}, {'b'});                % a above 5 hides the bound
            verifyFixesResolve(tc, reg, P);
        end

        function testConflictHtmlHelpNamesTheRowForm(tc)
            % the help of conflictHtml describes the fix of a row that must hold whole
            % numbers: each element to replace with its whole numbers
            h = regexprep(help('gbd.ui.conflictHtml'), '\s+', ' ');
            tc.verifySubstring(h, 'ui_fix_whole_row');
            tc.verifySubstring(h, 'each element that is not whole');
        end

        function testExplainChoiceReasonWithoutAdvice(tc)
            % the reason of a choice that computes its list says what conflicts, not what
            % to choose: the fixes say that, so the two never disagree (here auto or M2,
            % while M4 would put the propeller speed outside its window, i = 12.94 above
            % 10). The message of the conflict keeps its advice: the architectures the
            % axis and the rotation allow.
            reg = studyRegistry();
            reg.set('axis_layout', 'coaxial');
            reg.set('prop_rotation', 'same');
            P = reg.explain('architecture');
            tc.verifyFalse(contains(P.why_tr, 'seçin'), P.why_tr);
            tc.verifyFalse(contains(P.why_en, 'Choose'), P.why_en);
            tc.verifyTrue(startsWith(P.why_tr, 'M1 '), P.why_tr);
            f = P.fixes(strcmp({P.fixes.id}, 'architecture'));
            tc.assertNumElements(f, 1);
            tc.verifyEqual(f.choices, {'auto', 'M2'});
            verifyFixesResolve(tc, reg, P);
            c = conflictOf(reg, 'architecture');
            tc.verifySubstring(c.msg_tr, 'Otomatik ya da şunlardan birini seçin: M2, M4');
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
            % a choice: the architecture and what does not match it, then what to choose
            % (M2 and M4 are selectable with a coaxial axis and the rotation any); the
            % inputs behind its rule, no range
            reg.set('axis_layout', 'coaxial');
            c = conflictOf(reg, 'architecture');
            tc.assertNumElements(c, 1);
            tc.verifyEqual(c.msg_tr, ['architecture = M1, M1 kaçık eksen ister; axis_layout = coaxial ' ...
                'ile çelişiyor. Otomatik ya da şunlardan birini seçin: M2, M4.']);
            tc.verifyEqual(c.msg_en, ['architecture = M1: M1 needs an offset propeller axis; conflicts ' ...
                'with axis_layout = coaxial. Choose automatic or one of these: M2, M4.']);
            tc.verifyEqual(c.with, {'axis_layout', 'prop_rotation'});
            tc.verifyTrue(isnan(c.lo) && isnan(c.hi));
            reg.set('prop_rotation', 'same');                 % both properties named
            c = conflictOf(reg, 'architecture');
            tc.verifySubstring(c.msg_tr, ['M1 kaçık eksen ister ve pervaneyi motor çıkış miline göre ' ...
                'ters döndürür; axis_layout = coaxial ve prop_rotation = same ile çelişiyor']);
            tc.verifySubstring(c.msg_en, ['M1 needs an offset propeller axis and turns the propeller ' ...
                'opposite to the engine output shaft; conflicts with axis_layout = coaxial and ' ...
                'prop_rotation = same']);
            reg.set('axis_layout', 'offset');                 % the rotation alone; M3 turns it the same way
            c = conflictOf(reg, 'architecture');
            tc.verifySubstring(c.msg_tr, ['M1 pervaneyi motor çıkış miline göre ters döndürür; ' ...
                'prop_rotation = same ile çelişiyor. Otomatik ya da şunlardan birini seçin: M3.']);
            tc.verifySubstring(c.msg_en, ['M1 turns the propeller opposite to the engine output shaft; ' ...
                'conflicts with prop_rotation = same. Choose automatic or one of these: M3.']);
            reg.set('axis_layout', 'coaxial');                % auto: nothing to select
            reg.set('prop_rotation', 'opposite');
            reg.set('architecture', 'auto');
            c = conflictOf(reg, 'architecture');
            tc.verifyEqual(c.msg_tr, ['architecture = auto, axis_layout = coaxial ve prop_rotation = ' ...
                'opposite ile seçilebilir mimari yok; axis_layout ya da prop_rotation değiştirin.']);
            tc.verifyEqual(c.msg_en, ['architecture = auto: no architecture is selectable with ' ...
                'axis_layout = coaxial and prop_rotation = opposite; change axis_layout or prop_rotation.']);
            % the bound of the ratio hull is unknown then: no conflict on n_prop_rpm, and
            % its step is not complete
            tc.verifyEmpty(conflictOf(reg, 'n_prop_rpm'));
            tc.verifyFalse(reg.stepComplete(2));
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
            tc.verifySubstring(c.msg_tr, 'i = 40,00, zorlanan mimarinin (M1) oran penceresi 6,933 – 37,156 dışında');
            tc.verifySubstring(c.msg_en, 'i = 40.00, outside the ratio window of the forced architecture (M1), 6.933 – 37.156');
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

        function testRatioHullOfTheSelectableArchitectures(tc)
            reg = studyRegistry(); reg.set('n_prop_rpm', 500);        % i = 44
            c = conflictOf(reg, 'n_prop_rpm');
            tc.verifyEqual(c.lo, 22000 / 37.156, 'RelTol', 1e-12);
            tc.verifyTrue(all(ismember({'n_out_rpm','architecture','axis_layout','prop_rotation'}, c.with)));
            tc.verifySubstring(c.msg_en, '37.156');
            % the other end of the hull: the smallest ratio
            reg.set('M_tip_max', 1);                   % the tip limit allows 5552 rpm
            reg.set('D_prop_m', 1);                    % and the static tip Mach one 6499 rpm
            reg.set('n_prop_rpm', 3500);               % i = 6.29 < 6.933
            C = reg.conflicts();
            tc.assertEqual({C.id}, {'n_prop_rpm'});
            tc.verifyEqual(sort(C.with), sort({'n_out_rpm', 'architecture', 'axis_layout', 'prop_rotation'}));
            tc.verifyEqual(C.hi, 22000 / 6.933, 'RelTol', 1e-12);
            tc.verifySubstring(C.msg_tr, 'i = 6,29, zorlanan mimarinin (M1) oran penceresi 6,933 – 37,156 dışında');
            % auto: the hull of the selectable architectures, with the study's offset axis
            % M0, M1 and M3, from the upper end of M1 to the lower end of M0 (2, which would
            % allow 11,000 rpm: the tip limit of 5552 rpm bounds the speed first), with
            % either axis M0 to M4: from the lower end of M0 to the upper end of M2
            reg.set('architecture', 'auto');
            [lo, hi] = gbd.params.rangeOf(reg, 'n_prop_rpm');
            tc.verifyEqual(lo, 22000 / 37.156, 'RelTol', 1e-12);
            tc.verifyLessThan(hi, 22000 / 2);
            tc.verifyEqual(hi, 5552, 'AbsTol', 0.5);
            reg.set('axis_layout', 'any');
            reg.set('n_prop_rpm', 500);                                % i = 44, inside M2's window
            tc.verifyEmpty(conflictOf(reg, 'n_prop_rpm'));
            reg.set('n_out_rpm', 40000);
            reg.set('n_prop_rpm', 300);                                % i = 133.33
            c = conflictOf(reg, 'n_prop_rpm');
            tc.verifySubstring(c.msg_tr, ['i = 133,33, seçilebilir mimarilerin (M0, M1, M2, M3, M4) oran ' ...
                'pencerelerinin zarfı 2 – 100 dışında']);
            tc.verifySubstring(c.msg_en, ['i = 133.33, outside the hull of the ratio windows of the selectable ' ...
                'architectures (M0, M1, M2, M3, M4), 2 – 100']);
            tc.verifyFalse(contains(c.msg_en, '100.000'), c.msg_en);
            tc.verifyEqual(c.lo, 40000 / 100, 'RelTol', 1e-12);
            tc.verifyEqual(gbd.arch.hull('auto', 'offset', 'any', 'lo'), 2);           % M0's lower end
            tc.verifyEqual(gbd.arch.hull('auto', 'offset', 'any', 'hi'), 37.156);
            tc.verifyEqual(gbd.arch.hull('auto', 'any', 'any', 'lo'), 2);
            tc.verifyEqual(gbd.arch.hull('auto', 'any', 'any', 'hi'), 100);           % M2
            tc.verifyEqual(gbd.arch.hull('auto', 'coaxial', 'any', 'hi'), 100);       % M2 and M4: M2's upper end
            tc.verifyEqual(gbd.arch.hull('auto', 'coaxial', 'any', 'lo'), 2.566);     % M4's lower end
            tc.verifyTrue(isnan(gbd.arch.hull('auto', 'coaxial', 'opposite', 'hi')));    % nothing selectable
            tc.verifyEqual(gbd.arch.hull('M1', 'coaxial', 'same', 'hi'), 37.156);   % a forced one: its own window
            tc.verifyError(@() gbd.arch.hull('M9', 'offset', 'any', 'lo'), 'gbd:arch:unknown');
            tc.verifyError(@() gbd.arch.hull('M1', 'offset', 'any', 'mid'), 'gbd:arch:side');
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
            % A bound, and the allowed list a choice rule computes, reads exactly the
            % ids in its depends list: it applies only once they are given, and its
            % conflict names the inputs behind them.
            [~, rules] = gbd.params.definitions();
            computed = arrayfun(@(r) isa(r.allowed, 'function_handle'), rules);
            tc.verifyEqual({rules(computed).id}, {'architecture'});
            for r = rules(strcmp({rules.kind}, 'bound') | computed)
                if strcmp(r.kind, 'bound')
                    f = r.bound;
                else
                    f = r.allowed;
                end
                t = regexp(func2str(f), '\<v\.(\w+)', 'tokens');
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
            % the choice rule whose allowed list follows other inputs is among them: the
            % architecture, by the axis and the rotation of step 1
            dependent = rules(strcmp({rules.kind}, 'choice') & ~cellfun(@isempty, {rules.depends}));
            tc.assertEqual({dependent.id}, {'architecture'});
            tc.verifyEqual(sort(dependent.depends), {'axis_layout', 'prop_rotation'});
            tc.verifyEqual(cellfun(@(id) step(id), [{'architecture'}, dependent.depends]), [1 1 1]);
            % the static tip Mach limit is a design driver beside the cruise one
            ids = {defs.id};
            tc.verifyEqual(step('M_tip_static_max'), 1);
            tc.verifyEqual(find(strcmp(ids, 'M_tip_static_max')), find(strcmp(ids, 'M_tip_max')) + 1);
            % the flat rating rules bound the rating and the power the aircraft needs by
            % inputs of step 1 only, the step they are entered in, which they never lock
            tc.verifyEqual(find(strcmp(ids, 'P_req_kW')), find(strcmp(ids, 'K_transient')) + 1);
            flat = rules(ismember({rules.id}, {'flat_pct', 'P_req_kW'}));
            tc.verifyEqual(unique(cellfun(@(id) step(id), [{flat.id}, inputsBehind(defs, [flat.depends])])), 1);
        end
    end
end

function verifyFixesResolve(tc, reg, P)
% Each fix of the explanation P of a conflict in the registry reg, entered as shown (a
% bound rounded inward as gbd.ui.fmt writes it, each choice, each whole number; in a row
% each element replaced by each of its whole numbers), leaves no conflict and every
% step complete (step 1 alone for a registry of other definitions).
steps = 1:3;
if ~isfield(reg.toStruct(), 'P_TO_kW')
    steps = 1;
end
for f = P.fixes
    switch f.direction
        case {'down', 'up'}
            values = {gbd.ui.parseNum(gbd.ui.fmt(f.bound, 'en', 'Round', f.direction), 'en')};
        case 'whole'
            x = reg.value(f.id);
            base = x;
            for c = f.choices
                base(x == c.value) = c.numbers(1);
            end
            values = {};
            for c = f.choices
                for n = c.numbers
                    row = base;
                    row(x == c.value) = n;
                    values{end + 1} = row; %#ok<AGROW>
                end
            end
        otherwise
            values = f.choices;
    end
    for v = values
        t = copy(reg);
        t.set(f.id, v{1});
        tc.verifyEmpty(t.conflicts(), sprintf('%s = %s', f.id, num2str(v{1})));
        tc.verifyTrue(all(arrayfun(@(k) t.stepComplete(k), steps)), sprintf('%s = %s', f.id, num2str(v{1})));
    end
end
end

function e = toyInput(id, lo, hi)
% A number input of step 1 for a registry of other definitions (gbd.params.Registry(defs,
% rules)), with the fields of gbd.params.definitions; it starts unfilled.
e = struct('id', id, 'kind', 'driver', 'step', 1, 'unit', '–', 'label_tr', id, 'label_en', id, ...
    'type', 'number', 'choices', {{}}, 'default', {[]}, 'lo', lo, 'hi', hi, 'depends', {{}}, ...
    'formula_tex', '', 'compute', []);
end

function e = toyDerived(id, depends, compute)
% A derived value of step 1 for a registry of other definitions.
e = toyInput(id, [], []);
[e.kind, e.depends, e.formula_tex, e.compute] = deal('derived', depends, id, compute);
end

function r = toyBound(id, op, depends, bound)
% A bound rule for a registry of other definitions, with a plain reason.
reason = @(v, f) 'bound';
r = struct('id', id, 'kind', 'bound', 'op', op, 'depends', {depends}, 'bound', bound, ...
    'allowed', {{}}, 'reason_tr', reason, 'reason_en', reason);
end

function r = toyWhole(id)
% A whole-number rule for a registry of other definitions.
r = toyBound(id, '', {}, []);
[r.kind, r.reason_tr, r.reason_en] = deal('whole', '', '');
end

function c = conflictOf(reg, id)
% The conflict of input id in the registry reg, or an empty struct when it has none.
c = reg.conflicts();
c = c(strcmp({c.id}, id));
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

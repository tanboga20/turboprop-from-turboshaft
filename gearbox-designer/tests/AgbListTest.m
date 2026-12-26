classdef AgbListTest < matlab.unittest.TestCase
    %AGBLISTTEST The accessory list of a design: the published list of its engine
    %   (gbd.agb.defaults), a row from a standard pad (gbd.agb.fromPad), and the accessories with
    %   their speed windows, torques, origins and warnings (gbd.agb.list).

    properties (Constant)
        LBIN = 0.1129848290276167      % N·m
    end

    methods (Test)
        function testDefaultsAreTheEnginesOwn(tc)
            % engine, output and propeller speed, the accessories in the train with the middle
            % of their speed windows [rpm] and their torques [N·m]
            cases = {'study_t700', 22000, 1700, 'study', {'generator', 12023, 41.8; 'overspeed_governor', 8380.02, 1.13
                    'prop_control', 1700, 1.81; 'oil_pump', 6200, 3.69}
                'pt6a_1971', 2200 / 0.0663, 2200, 'published', {'prop_governor', 4194.268, 50 * tc.LBIN
                    'overspeed_governor', 4194.268, 50 * tc.LBIN; 'tachometer', 4194.268, 7 * tc.LBIN}
                't56_a1', 13800, 1104, 'published', {'starter', 14214, 3600 * tc.LBIN; 'alternator', 5961.6, 1500 * tc.LBIN
                    'supercharger', 3684.6, 1385 * tc.LBIN; 'hydraulic_pump', 3684.6, 1000 * tc.LBIN
                    'tachometer_1', 4195.2, 25 * tc.LBIN; 'tachometer_2', 4195.2, 25 * tc.LBIN}
                'ct7_9', 22000, 1384, 'published', {'generator', 12023, 370 * tc.LBIN; 'hydraulic_pump', 6145.04, 123 * tc.LBIN
                    'overspeed_governor', 8380.02, 10 * tc.LBIN; 'prop_control', 1384.02, 16 * tc.LBIN}};
            for c = cases.'
                [engine, want] = c{[1 5]};
                t = gbd.agb.defaults(engine);
                L = gbd.agb.engineList(engine);
                tc.verifyEqual(t.id, [L.rgb.id; L.own.id], engine);
                tc.verifyEqual(t.T, [L.rgb.T_cont_Nm; L.own.T_cont_Nm], engine);
                tc.verifyEqual(t.use, t.on == "rgb", engine);
                tc.verifyTrue(all(startsWith(t.base, [engine '/'])), engine);
                acc = gbd.agb.list(t, runOf(c{1:3}));
                in = acc([acc.active]);
                tc.verifyEqual({in.id}, want(:, 1).', engine);
                tc.verifyEqual(([in.n_lo] + [in.n_hi]) / 2, [want{:, 2}], 'RelTol', 1e-5, engine);
                tc.verifyEqual([in.n_hi] ./ [in.n_lo], repmat(1.01 / 0.99, 1, numel(in)), 'RelTol', 1e-9);
                tc.verifyEqual([in.T], [want{:, 3}], 'RelTol', 1e-5, engine);
                for a = in
                    tc.verifyEqual({a.origin.n, a.origin.T, a.why_tr}, {c{4}, c{4}, ''}, [engine ' ' a.id]);
                end
                % those on the engine itself are shown, not driven, and say why
                own = acc(strcmp({acc.on}, 'engine'));
                tc.verifyNumElements(own, height(L.own));
                tc.verifyFalse(any([own.active]));
                tc.verifyTrue(all(contains({own.why_tr}, 'motorun kendi dişli kutusundan')));
            end
            % names on the screen: those of the row, of the kind, numbered when there are two
            t = gbd.agb.defaults('t56_a1');
            tc.verifyEqual(t.name_tr(ismember(t.id, ["alternator", "tachometer_1", "tachometer_2"])), ...
                ["Alternatör"; "Takometre 1"; "Takometre 2"]);
            % overload, static torque, moment and envelope of the example's generator
            a = one(gbd.agb.list(gbd.agb.defaults('study_t700'), runOf('study_t700', 22000, 1700)), 'generator');
            tc.verifyEqual([a.T_over, a.D, a.L, a.m], [46.89 200 300 16]);
            tc.verifyEqual(a.M_over, 16 * 9.80665 * 0.140, 'RelTol', 1e-12);
            tc.verifyEqual({a.origin.M_over, a.origin.pad, a.side}, {'study', 'none', 'rear'});
            % the pad named in the certificate gives its moment limit, marked as such
            a = one(gbd.agb.list(gbd.agb.defaults('ct7_9'), runOf('ct7_9', 22000, 1384)), 'hydraulic_pump');
            tc.verifyEqual({a.pad, a.origin.pad, a.origin.M_over}, {'MS3326-2', 'published', 'standard'});
            tc.verifyEqual(a.M_over, 150 * tc.LBIN, 'RelTol', 1e-5);
            tc.verifyEqual(a.T_static, 5 * 123 * tc.LBIN, 'RelTol', 1e-5);
        end

        function testUsersEngineStartsEmpty(tc)
            t = gbd.agb.defaults('custom');
            tc.verifyEqual(height(t), 0);
            tc.verifyEqual(t.Properties.VariableNames, gbd.agb.defaults('ct7_9').Properties.VariableNames);
            [acc, W] = gbd.agb.list(t, runOf('custom', 20000, 1500));
            tc.verifySize(acc, [1 0]);
            tc.verifyEqual({W.code}, {'agb_empty'});
            tc.verifyEqual(W.severity, 'info');
            [acc, W] = gbd.agb.list(t, []);
            tc.verifySize(acc, [1 0]);
            tc.verifyEqual({W.code}, {'agb_empty'});
        end

        function testMissingTorqueIsNamed(tc)
            % what the 501-D13 documents leave out is asked for, accessory by accessory
            t = gbd.agb.defaults('t56_a1');
            res = runOf('t56_a1', 13800, 1104);
            [acc, W] = gbd.agb.list(t, res);
            blank = {'oil_pump', 'scavenge_pump', 'nose_scavenge_pump', 'prop_brake', 'prop_alternator'};
            tc.verifyEqual({W(strcmp({W.code}, 'agb_no_data')).field}, blank);
            for id = blank
                a = one(acc, id{1});
                tc.verifyFalse(a.active, id{1});
                tc.verifyTrue(all(ismember({'n', 'T', 'M_over', 'pad'}, a.missing)), id{1});
                tc.verifyEqual({a.origin.n, a.origin.T}, {'none', 'none'}, id{1});
                tc.verifyEqual(a.why_tr, gbd.ui.str('agblist_why_data', 'tr'));
                w = W(strcmp({W.field}, id{1}));
                tc.verifyTrue(contains(w(1).msg_tr, a.name_tr) && contains(w(1).action_tr, 'kataloğunda'), id{1});
            end
            % the speed given, the torque is still missing, and the other way round
            k = find(t.id == "prop_brake");
            t.n_lo(k) = 6000;
            t.n_hi(k) = 6000;
            [acc, W] = gbd.agb.list(t, res);
            tc.verifyEqual(codesOn(W, 'prop_brake'), {'agb_no_torque'});
            tc.verifyFalse(any(strcmp(one(acc, 'prop_brake').missing, 'n')));
            t.n_lo(k) = NaN;
            t.n_hi(k) = NaN;
            t.T(k) = 20;
            [acc, W] = gbd.agb.list(t, res);
            tc.verifyEqual(codesOn(W, 'prop_brake'), {'agb_no_speed'});
            tc.verifyFalse(one(acc, 'prop_brake').active);
            % ratios without the speeds of the engine
            [acc, W] = gbd.agb.list(gbd.agb.defaults('ct7_9'), []);
            tc.verifyFalse(any([acc.active]));
            tc.verifyEqual(sum(strcmp({W.code}, 'agb_no_engine_speed')), 4);
        end

        function testPadRatingIsMarkedAsStandard(tc)
            row = gbd.agb.fromPad('AND20002-XII-K', 'hydraulic_pump');
            tc.verifyEqual(row.Properties.VariableNames, gbd.agb.defaults('ct7_9').Properties.VariableNames);
            tc.verifyEqual([row.n_lo, row.n_hi], [3250 3750]);
            tc.verifyEqual([row.T, row.T_over, row.T_static, row.M_over], [112.985 169.477 497.133 45.194], 'AbsTol', 1e-3);
            tc.verifyTrue(all(isnan([row.D, row.L, row.m, row.cg])), 'the accessory itself is not known');
            [a, W] = gbd.agb.list(row, runOf('custom', 20000, 1500));
            tc.verifyTrue(a.active);
            tc.verifyTrue(ismember('agb_old_pad', {W.code}), 'its standard is cancelled');
            tc.verifyEqual({a.origin.n, a.origin.T, a.origin.T_over, a.origin.T_static, a.origin.M_over, a.origin.pad}, ...
                repmat({'standard'}, 1, 6));
            tc.verifyEqual({a.origin.D, a.origin.m}, {'none', 'none'});
            tc.verifyEqual([a.n_lo, a.n_hi], [3250 3750], 'a range stays as the standard gives it');
            % a pad rated by its power, with a single speed
            a = gbd.agb.list(gbd.agb.fromPad('MS3327-1', 'generator'), []);
            tc.verifyEqual(a.T, 30 * 745.6998715822702 / (8000 * pi / 30), 'RelTol', 1e-5);
            tc.verifyEqual([a.n_lo, a.n_hi], [7920 8080], 'RelTol', 1e-12);
            % a pad chosen in a row without values fills its speed and torque
            t = gbd.agb.defaults('t56_a1');
            k = find(t.id == "oil_pump");
            t.pad(k) = "AND20001-XI-B";
            a = one(gbd.agb.list(t, runOf('t56_a1', 13800, 1104)), 'oil_pump');
            tc.verifyTrue(a.active);
            tc.verifyEqual([a.n_lo, a.n_hi], [3250 3750]);
            tc.verifyEqual(a.T, 250 * tc.LBIN, 'RelTol', 1e-5);
            tc.verifyEqual({a.origin.pad, a.origin.n, a.origin.T}, {'user', 'standard', 'standard'});
            tc.verifyError(@() gbd.agb.fromPad('XII', 'generator'), 'gbd:agb:pad');
            tc.verifyError(@() gbd.agb.fromPad('MS3326-2', 'dynamo'), 'gbd:agb:kind');
        end

        function testPumpTorqueFromItsPower(tc)
            t = gbd.agb.defaults('study_t700');
            k = find(t.id == "oil_pump");
            t.T(k) = NaN;
            t.P(k) = 2395.8;
            a = one(gbd.agb.list(t, runOf('study_t700', 22000, 1700)), 'oil_pump');
            tc.verifyEqual(a.T, 3.690, 'AbsTol', 5e-4);
            tc.verifyEqual(a.P, 2395.8);
            tc.verifyEqual({a.origin.T, a.origin.P, a.origin.n}, {'user', 'user', 'study'});
        end

        function testPumpTorqueFromTheLubrication(tc)
            % no torque and no power: the pump power of the lubrication calculator for this design
            res = designCase('M1');
            in = gbd.calc.defaults(gbd.calc.lube.spec());
            s = gbd.calc.lube.designSets(res);
            in.lube_heat = s(1).values.lube_heat;
            r = gbd.calc.lube.compute(in).rows;
            P = @(id) 1000 * r(strcmp({r.id}, id)).value;
            t = gbd.agb.defaults('study_t700');
            k = find(t.id == "oil_pump");
            t.T(k) = NaN;
            [acc, W] = gbd.agb.list(t, res);
            a = one(acc, 'oil_pump');
            tc.verifyEqual(a.P, P('P_sup') + P('P_scav'), 'RelTol', 1e-12);
            tc.verifyEqual(a.T, a.P / (6200 * pi / 30), 'RelTol', 1e-12);
            tc.verifyEqual({a.origin.T, a.active}, {'calculated', true});
            tc.verifyTrue(ismember('agb_pump_power', codesOn(W, 'oil_pump')));
            % with two scavenge pumps in the list each pump takes its own share
            s = gbd.agb.fromPad('AND20001-XI-B', 'scavenge_pump');
            s.T = NaN;
            s.pad = "";
            t = [t; s; s];
            acc = gbd.agb.list(t, res);
            tc.verifyEqual(one(acc, 'oil_pump').P, P('P_sup'), 'RelTol', 1e-12);
            v = acc(strcmp({acc.kind}, 'scavenge_pump'));
            tc.verifyEqual([v.P], P('P_scav') / 2 * [1 1], 'RelTol', 1e-12);
            tc.verifyEqual(v(1).T, P('P_scav') / 2 / (3500 * pi / 30), 'RelTol', 1e-12);
            tc.verifyEqual(numel(unique({acc.id})), numel(acc), 'every accessory has an id of its own');
        end

        function testStarterOnAFreeTurbineIsAFinding(tc)
            % the T56 has one shaft, so its starter belongs there; the CT7 and a user's engine
            starter = gbd.agb.fromPad('MS3327-8S', 'starter');
            [~, W] = gbd.agb.list(gbd.agb.defaults('t56_a1'), runOf('t56_a1', 13800, 1104));
            tc.verifyFalse(any(startsWith({W.code}, 'agb_starter')));
            [~, W] = gbd.agb.list([gbd.agb.defaults('ct7_9'); starter], runOf('ct7_9', 22000, 1384));
            w = W(startsWith({W.code}, 'agb_starter'));
            tc.verifyEqual({w.code, w.severity, w.field}, {'agb_starter', 'warning', 'starter'});
            [~, W] = gbd.agb.list(starter, runOf('custom', 20000, 1500));
            w = W(startsWith({W.code}, 'agb_starter'));
            tc.verifyEqual({w.code, w.severity}, {'agb_starter_check', 'info'});
            % cleared, it is no finding
            starter.use = false;
            [acc, W] = gbd.agb.list([gbd.agb.defaults('ct7_9'); starter], runOf('ct7_9', 22000, 1384));
            tc.verifyFalse(any(startsWith({W.code}, 'agb_starter')));
            tc.verifyEqual(acc(end).why_en, gbd.ui.str('agblist_why_off', 'en'));
        end

        function testAccessoryHeavierThanItsPad(tc)
            res = runOf('custom', 20000, 1500);
            row = gbd.agb.fromPad('MS3326-3', 'hydraulic_pump');       % 25 lb, 100 lb·in, 600 lb·in
            [~, W] = gbd.agb.list(row, res);
            tc.verifyFalse(any(startsWith({W.code}, 'agb_over')));
            row.m = 12;
            [~, W] = gbd.agb.list(row, res);
            tc.verifyEqual(codesOf(W, 'agb_over'), {'agb_over_pad_mass'});
            tc.verifyTrue(contains(W(strcmp({W.code}, 'agb_over_pad_mass')).msg_tr, '11,3 kg'));
            row.m = NaN;
            row.T = 70;
            [~, W] = gbd.agb.list(row, res);
            w = W(strcmp({W.code}, 'agb_over_pad_torque'));
            tc.verifyTrue(contains(w.msg_tr, '67,8 N·m') && contains(w.msg_en, '70 N·m'));
            tc.verifyTrue(contains(w.action_en, 'MS3327-4'), w.action_en);   % 1000 lb·in, 200 lb·in
            row.T = 60;
            row.M_over = 12;
            [~, W] = gbd.agb.list(row, res);
            tc.verifyEqual(codesOf(W, 'agb_over'), {'agb_over_pad_moment'});
            % a pad rated by its power: 12 hp are 7.1 N·m at 12,000 rpm and 14.2 at 6,000
            row = gbd.agb.fromPad('MS3326-2', 'hydraulic_pump');
            row.T = 14;
            row.n_lo = 6000;
            row.n_hi = 6000;
            [~, W] = gbd.agb.list(row, res);
            tc.verifyFalse(any(startsWith({W.code}, 'agb_over')));
            row.n_lo = 7000;
            row.n_hi = 7000;
            [~, W] = gbd.agb.list(row, res);
            tc.verifyEqual(codesOf(W, 'agb_over'), {'agb_over_pad_power'});
            tc.verifyFalse(any(strcmp({W.code}, 'agb_old_pad')));
            % the pumps of the certificates stay within the pads they name
            for c = {'ct7_9', 22000, 1384; 't56_a1', 13820, 1021}.'
                [~, W] = gbd.agb.list(gbd.agb.defaults(c{1}), runOf(c{:}));
                tc.verifyFalse(any(startsWith({W.code}, 'agb_over')), c{1});
            end
            % a pad without public limits is not reported as checked
            [~, W] = gbd.agb.list(gbd.agb.defaults('ct7_9'), runOf('ct7_9', 22000, 1384));
            tc.verifyEqual(codesOn(W, 'generator'), {'agb_pad_unrated'});
        end

        function testSmallestPadIsOffered(tc)
            [acc, W] = gbd.agb.list(gbd.agb.defaults('t56_a1'), runOf('t56_a1', 13820, 1021));
            w = W(strcmp({W.code}, 'agb_no_pad'));
            tc.verifyTrue(contains(w.msg_tr, 'Alternatör') && ~contains(w.msg_tr, 'Hidrolik'));
            tc.verifyTrue(endsWith(w.action_en, gbd.ui.str('agblist_not_checked', 'en')), 'no mass is published');
            T = gbd.agb.pads();
            for id = {'alternator', 'supercharger', 'starter'}
                a = one(acc, id{1});
                offer = regexp(w.action_en, [regexptranslate('escape', a.name_en) ': ([A-Z0-9-]+)'], 'tokens', 'once');
                tc.assertNotEmpty(offer, id{1});
                p = gbd.agb.pads(offer{1});
                omega = (a.n_lo + a.n_hi) / 2 * pi / 30;
                holds = @(q) max([q.T_Nm, q.P_kW * 1000 / omega]) >= a.T * (1 - 1e-4) && q.M_over_Nm >= a.M_over * (1 - 1e-4);
                tc.verifyTrue(holds(p), [id{1} ' ' p.id]);
                % no smaller pad of the same use holds it
                tc.verifyEqual(p.status, 'active');
                less = T(T.status == "active" & T.outline_mm < p.outline_mm & (T.use_en == "Starter") == strcmp(id{1}, 'starter'), :);
                for k = 1:height(less)
                    tc.verifyFalse(holds(gbd.agb.pads(less.id(k))), [id{1} ' ' char(less.id(k))]);
                end
            end
        end

        function testUserValueWins(tc)
            t = gbd.agb.defaults('ct7_9');
            res = runOf('ct7_9', 22000, 1384);
            k = find(t.id == "generator");
            t.T(k) = 50;
            t.D(k) = 180;
            t.rotation(k) = "ccw";
            t.n_lo(k) = 11500;
            t.n_hi(k) = 12500;
            a = one(gbd.agb.list(t, res), 'generator');
            tc.verifyEqual([a.T, a.D, a.n_lo, a.n_hi], [50 180 11500 12500]);
            tc.verifyEqual({a.origin.T, a.origin.D, a.origin.n, a.origin.rotation}, repmat({'user'}, 1, 4));
            tc.verifyEqual({a.origin.T_over, a.origin.pad}, {'published', 'published'}, 'the rest keeps its origin');
            t.T(k) = 370 * tc.LBIN;                        % entered again, not the stored number
            t.T(k) = gbd.agb.defaults('ct7_9').T(k);       % the published one again
            tc.verifyEqual(one(gbd.agb.list(t, res), 'generator').origin.T, 'published');
            % the tolerance of the window
            acc = gbd.agb.list(gbd.agb.defaults('ct7_9'), res, struct('tol_pct', 0.5));
            tc.verifyEqual(acc(1).n_hi, 0.5465 * 22000 * 1.005, 'RelTol', 1e-12);
            % values left from another engine are named
            [~, W] = gbd.agb.list(gbd.agb.defaults('study_t700'), res);
            w = W(strcmp({W.code}, 'agb_other_engine'));
            tc.verifyNumElements(w, 1);
            tc.verifyTrue(contains(w.msg_en, 'Oil pump'));
        end

        function testNoInputStopsTheList(tc)
            t = gbd.agb.defaults('ct7_9');
            res = runOf('ct7_9', 22000, 1384);
            t.T(1) = -5;
            t.pad(2) = "MS9999-1";
            t.kind(3) = "dynamo";
            t.n_lo(4) = 2000;
            t.n_hi(4) = 1000;
            [acc, W] = gbd.agb.list(t, res);
            tc.verifyFalse(any([acc(1:4).active] ~= [false true false false]));
            tc.verifyTrue(all(ismember({'agb_bad_value', 'agb_unknown_pad', 'agb_unknown_kind', 'agb_bad_range'}, {W.code})));
            pump = gbd.agb.fromPad('AND20001-XI-B', 'feather_pump');
            [acc, W] = gbd.agb.list(pump, res);
            tc.verifyFalse(acc.active);
            tc.verifyEqual(acc.why_tr, gbd.ui.str('agblist_why_electric', 'tr'));
            tc.verifyTrue(ismember('agb_electric', {W.code}));
        end

        function testGovernorAndOilPumpAreAskedFor(tc)
            row = gbd.agb.fromPad('MS3327-1', 'generator');
            [~, W] = gbd.agb.list(row, runOf('custom', 20000, 1500));
            tc.verifyTrue(all(ismember({'agb_no_governor', 'agb_no_oil_pump'}, {W.code})));
            % the PT6A feeds the reduction gearbox from the pumps of the engine
            [~, W] = gbd.agb.list(gbd.agb.defaults('pt6a_1971'), runOf('pt6a_1971', 33183, 2200));
            tc.verifyTrue(ismember('agb_engine_oil', {W.code}));
            tc.verifyFalse(any(ismember({'agb_no_governor', 'agb_no_oil_pump'}, {W.code})));
            tc.verifyTrue(contains(W(strcmp({W.code}, 'agb_family')).msg_tr, 'PT6A-27'));
            [~, W] = gbd.agb.list(gbd.agb.defaults('study_t700'), runOf('study_t700', 22000, 1700));
            tc.verifyFalse(any(ismember({'agb_no_governor', 'agb_no_oil_pump', 'agb_engine_oil', 'agb_family'}, {W.code})));
        end

        function testBothLanguages(tc)
            % every text of the list: both languages, one idea per sentence, no raw symbol
            S = struct('tr', gbd.ui.str('tr'), 'en', gbd.ui.str('en'));
            keys = fieldnames(S.tr);
            keys = keys(startsWith(keys, 'agblist_'));
            tc.verifyGreaterThan(numel(keys), 50);
            for k = keys.'
                [a, b] = deal(S.tr.(k{1}), S.en.(k{1}));
                tc.verifyEqual(count(a, '%s'), count(b, '%s'), k{1});
                tc.verifyEmpty(regexp(b, '[ığşİĞŞ]', 'once'), k{1});
                tc.verifyFalse(contains([a b], ';'), k{1});
                tc.verifyEmpty(regexp(a, '%s[’'']', 'once'), k{1});
                tc.verifyEmpty(regexp(a, '\w(ın|in|un|ün|ınız|iniz|unuz|ünüz)[.,]? *$', 'once'), k{1});
                tc.verifyLessThanOrEqual(longest(a), 20, k{1});
                tc.verifyLessThanOrEqual(longest(b), 24, k{1});
                if endsWith(k{1}, '_msg')
                    tc.verifyTrue(isfield(S.tr, regexprep(k{1}, '_msg$', '_action')) || startsWith(k{1}, 'agblist_over_'), k{1});
                end
            end
            % the warnings as they are shown
            t = [gbd.agb.defaults('t56_a1'); gbd.agb.fromPad('MS3326-3', 'feather_pump')];
            t.m(1) = 500;
            [acc, W] = gbd.agb.list(t, runOf('t56_a1', 13800, 1104));
            tc.verifyEqual(fieldnames(W), fieldnames(gbd.calc.warn()));
            for w = W
                for f = {'msg_tr', 'msg_en', 'action_tr', 'action_en'}
                    tc.verifyFalse(contains(w.(f{1}), '%s') || isempty(w.(f{1})), w.code);
                    tc.verifyEmpty(notationLeaks(w.(f{1})), w.code);
                end
                tc.verifyNotEqual(w.msg_tr, w.msg_en, w.code);
                tc.verifyTrue(isempty(w.field) || any(strcmp({acc.id}, w.field)), w.code);
            end
            tc.verifyTrue(all(~cellfun(@isempty, {acc.name_tr})) && all(~cellfun(@isempty, {acc.name_en})));
        end
    end
end

function res = runOf(engine, n_out, n_prop)
% What the list reads of a run that gave no design: its engine and its speeds.
res = struct('ok', false, 'params', struct('engine_id', engine, 'n_out_rpm', n_out, 'n_prop_rpm', n_prop));
end

function a = one(acc, id)
a = acc(strcmp({acc.id}, id));
end

function c = codesOn(W, id)
% The codes of the warnings on one accessory.
c = {W(strcmp({W.field}, id)).code};
end

function c = codesOf(W, start)
c = {W(startsWith({W.code}, start)).code};
end

function n = longest(s)
% The words of the longest sentence.
parts = regexp(s, '(?<=[.!?:]) ', 'split');
n = max(cellfun(@(p) numel(regexp(p, '\S+', 'match')), parts));
end

classdef DiffCauseTest < matlab.unittest.TestCase
%DIFFCAUSETEST Why one result differs from another: the arrows of the trace
%   (gbd.diff.links), the old gearbox in the new conditions (gbd.diff.counterTrial), the
%   share of each input (gbd.diff.shares) and the chain of causes (gbd.diff.chain).

    methods (Test)
        function testEveryArrowIsInTheTrace(tc)
            % each arrow is named by the source of its row, or by the definition of a
            % parameter; the chain rests on no other
            [a, b] = deal(diffCase('M1'), diffCase('M1', 'P_TO_kW', 984.5, 'P_MC_kW', 984.5));
            for res = {a, b}
                L = gbd.diff.links(res{1});
                tc.verifyEqual(L, gbd.diff.links(gbd.diff.digest(res{1})));
                defs = gbd.params.definitions();
                for x = L
                    if strcmp(x.kind, 'formula')
                        d = defs(strcmp({defs.id}, x.to));
                        tc.verifyTrue(strcmp(d.kind, 'derived') && any(strcmp(d.depends, x.from)), [x.from ' ' x.to]);
                        continue
                    end
                    in = entryOf(res{1}.trace, x.to).inputs;
                    source = in.source{strcmp(in.name, x.name)};
                    tc.verifySubstring(source, x.from);
                end
                step = L(strcmp({L.kind}, 'step'));
                tc.verifyTrue(any(strcmp({step.from}, 'stage1') & strcmp({step.to}, 'layout.shafts')));
                tc.verifyTrue(any(strcmp({L.from}, 'SH_min') & strcmp({L.to}, 'stage2')));
                tc.verifyTrue(any(strcmp({L.from}, 'prop_Ip_use') & strcmp({L.to}, 'M_gyro_Nm')));
                tc.verifyTrue(any(strcmp({L.from}, 'prop_Ip_kgm2') & strcmp({L.to}, 'prop_Ip_use')));
                tc.verifyTrue(any(strcmp({L.from}, 'MTOW_kg') & strcmp({L.to}, 'gyro_yaw_use')));   % by the category
                tc.verifyFalse(any(strcmp({L.from}, 'prop_config')));   % no step reads it
            end
            [K, D, L] = chainOf(a, b);
            used = L([K.arrows]);
            tc.verifyNotEmpty(used);
            for x = used                                             % and their values moved
                r = D.reads(strcmp({D.reads.step}, x.to) & strcmp({D.reads.name}, x.name));
                tc.verifyTrue(any(~strcmp({r.state}, 'same')), [x.from ' ' x.to ' ' x.name]);
            end
        end

        function testOwnDesignPassesItsOwnTrial(tc)
            % every architecture, rollers and plain bearings: in its own conditions the trial
            % gives the checks of the trace again, value and limit
            runs = [cellfun(@designCase, {gbd.arch.catalog().code}, 'UniformOutput', false), ...
                cellfun(@plainCase, {'M2', 'M4'}, 'UniformOutput', false)];
            for r = runs
                res = r{1};
                C = gbd.diff.counterTrial(res, res);
                G = gbd.diff.digest(res);
                want = G.checks(strcmp({G.checks.about}, 'design'));
                for t = [C.forward, C.back, C.own]
                    tc.verifyTrue(t.ok && t.passes, res.arch);
                    tc.verifyEqual({t.checks.name}, {want.name}, res.arch);
                    tc.verifyEqual([t.checks.value], [want.value], 'RelTol', 1e-9, 'AbsTol', 1e-12, res.arch);
                    tc.verifyEqual([t.checks.limit], [want.limit], 'RelTol', 1e-9, res.arch);
                    tc.verifyEmpty(t.failed);
                    tc.verifyEqual(t.mass, gbd.arch.massOf(res.R.best));
                end
                tc.verifyEmpty(C.alone);
                tc.verifyEmpty(C.own.other);
                tc.verifyEqual(C.forward.twin.state, 'found', res.arch);
                % the search has the same teeth at the mass before the temperatures
                tc.verifyEqual([C.forward.twin.mass, C.searched], gbd.arch.massOf(res.R.best) * [1 1 1]);
            end
        end

        function testTrialFollowsTheLoads(tc)
            % the contact safety falls with the root of the torque and the life with its power
            % 10/3 (the centrifugal load aside): the numbers of the trial against a closed form;
            % a check the sizing makes itself, against that of a search held to one design
            [a, b] = deal(diffCase('M1'), diffCase('M1', 'P_TO_kW', 984.5, 'P_MC_kW', 984.5));
            t = gbd.diff.counterTrial(a, b).forward;
            value = @(name) t.checks(strcmp({t.checks.name}, name)).value;
            tc.verifyEqual(value('S_H,sp'), traceValue(a, 'stage2', 'S_H,sp') / sqrt(1.1), 'RelTol', 1e-12);
            tc.verifyEqual(value('S_F,1'), traceValue(a, 'stage1', 'S_F,1') / 1.1, 'RelTol', 1e-12);
            in = b.R.in;
            in.sized = a.R.sized.shafts;               % the shafts as the old gearbox has them
            brg = a.R.best.s2.brg;
            P = hypot(1.1 * brg.F_gear * in.mission(:, 2), brg.F_c);
            L10 = 1 / sum(in.mission(:, 1) .* 60 * a.R.best.s2.n_p_rel / 1e6 .* (P / brg.C) .^ (10 / 3));
            tc.verifyEqual(value('L_10,mis'), L10, 'RelTol', 1e-9);
            L = gbd.arch.m1.layout(a.R.best.t, setfield(a.R.best.s1, 'r', iso6336_lite(a.R.best.s1.g, in.T_PT, in.n_PT, in.f)), ...
                a.R.best.s2, in);
            % the old intermediate shaft is as thin as the old torque allowed: the new torque asks
            % for a larger one, and the trial judges the old section
            tc.verifyGreaterThan(L.mid.sh.d_o, a.R.best.mid.sh.d_o);
            x = num2cell([in.T_PT * a.R.best.t.u1, L.mid.M, L.mid.F_a]);
            x = [x, num2cell(in.K_over * [x{:}])];
            old = shaft_check(a.R.best.mid.sh.d_o, a.R.best.mid.sh.d_i, x{:}, in);
            tc.verifyEqual(value('n_f,mid'), old.n_f, 'RelTol', 1e-9);
            % the same for the propeller shaft: the trial judges the section the old gearbox has
            tc.verifyLessThanOrEqual(a.R.best.prop.sh.d_o, L.prop.sh.d_o);
            old = shaft_check(a.R.best.prop.sh.d_o, a.R.best.prop.sh.d_i, in.T_prop, L.prop.M_alt, in.thrust, ...
                in.K_over * in.T_prop, L.prop.M_lim, in.thrust, in);
            tc.verifyEqual(value('n_f,prop'), old.n_f, 'RelTol', 1e-9);
        end

        function testLimitLoadsFollowTheOverloadFactor(tc)
            % another overload factor and other speed limits: the shafts of the trial against the
            % legacy check of the same sections at the stored rated loads and K_over times them
            for code = {'M0', 'M1', 'M3'}
                a = designCase(code{1});
                b = withInputs(a, 'K_transient', a.params.K_use * 1.25, 'n_cont_pct', 103);
                in = gbd.arch.baseInputs(b.params);
                t = gbd.diff.counterTrial(a, b).forward;
                P = gbd.arch.parts(a);
                L = a.R.best;
                for x = P.shafts(~strcmp({P.shafts.key}, 'prop'))
                    [g, K, T] = deal(L.(x.key), in.K_over, x.T);
                    sh = shaft_check(x.d_o, x.d_i, T, g.M, g.F_a, K * T, K * g.M, K * g.F_a, in);
                    for c = {'n_f', sh.n_f; 'n_y', sh.n_yield; 'n_u', sh.n_ult}'
                        at = strcmp({t.checks.name}, [c{1} ',' x.tag]);
                        tc.verifyEqual(t.checks(at).value, c{2}, 'RelTol', 1e-12, [code{1} ' ' c{1}]);
                    end
                    c = t.checks(strcmp({t.checks.name}, ['n_crit,' x.tag]));
                    tc.verifyEqual(c.limit, in.ncr_margin * 1.03 * x.n, 'RelTol', 1e-12);
                end
                c = t.checks(strcmp({t.checks.name}, 'n_crit,prop'));
                tc.verifyEqual(c.limit, in.ncr_margin * 1.03 * a.params.n_prop_rpm, 'RelTol', 1e-12);
            end
        end

        function testOldGearboxKeepsItsBearingSpans(tc)
            % other spans asked for: a rule the old gearbox does not meet, while its own shafts
            % stay as they were built; a span left open asks for nothing
            a = diffCase('M1');
            was = a.R.in.span1_extra;
            C = gbd.diff.counterTrial(a, withInputs(a, 'span_stage_mm', was + 12));
            r = C.forward.rules(~[C.forward.rules.ok]);
            tc.verifyEqual({r.id, r.has, r.wants}, {'span_stage_mm', was, was + 12});
            tc.verifyEqual([C.forward.checks.value], [C.own.checks.value]);
            C = gbd.diff.counterTrial(a, withInputs(a, 'span_stage_mm', NaN, 'span_prop_mm', NaN));
            tc.verifyTrue(all([C.forward.rules.ok]));
            tc.verifyEqual([C.forward.checks.value], [C.own.checks.value]);
        end

        function testKeptResultTellsTheSame(tc)
            % without the designs of its search a result says as much about the old teeth
            for pair = {{designCase('M1'), diffCase('M1', 'P_TO_kW', 984.5, 'P_MC_kW', 984.5)}, ...
                    {diffCase('M4'), diffCase('M4', 'SH_min', 1.3)}, {designCase('M0'), designCase('M0')}, ...
                    {designCase('M2'), designCase('M2')}, {designCase('M3'), designCase('M3')}}
                [a, b] = pair{1}{:};
                [x, y] = deal(gbd.diff.keep(a), gbd.diff.keep(b));
                tc.verifyEmpty(x.R.designs);
                tc.verifyEmpty([x.candidates(strcmp({x.candidates.code}, x.arch)).R.designs]);
                tc.verifyEqual(gbd.diff.counterTrial(x, y), gbd.diff.counterTrial(a, b), a.arch);
                tc.verifyEqual(gbd.diff.keep(x), x);
                w = whos('x');
                tc.verifyLessThan(w.bytes, 8e6);
            end
            odd = struct('R', struct('designs', 5), 'candidates', 'none');      % a stand-in
            tc.verifyEmpty(gbd.diff.keep(odd).R.designs);
        end

        function testBlameIsProvedByTheCounterTrial(tc)
            % the study with 10 % more power: the old gearbox fails in the trial, and the chain
            % names the check and the number of the trial
            [a, b] = deal(diffCase('M1'), diffCase('M1', 'P_TO_kW', 984.5, 'P_MC_kW', 984.5));
            [K, D, ~, C] = chainOf(a, b);
            tc.verifyEqual(D.verdict, 'design');
            t = C.forward;
            tc.verifyFalse(t.passes);
            tc.verifyTrue(t.ratio.ok && all([t.rules.ok]));
            % one input acts: nothing to share the blame with; the maximum continuous power idles
            tc.verifyFalse(any(contains({K.text_tr}, 'tek başına yeten')));
            tc.verifyEqual(K(strcmp({K.kind}, 'idle')).about, 'P_MC_kW');
            tc.verifyFalse(any(strcmp({K.kind}, 'shares')));
            % the contact stress grows with the square root of the torque: 10 % more takes 4.7 %
            % off the pitting safety of the sun, which had less than that left. The check that
            % misses its limit by most comes first
            failed = t.checks(t.failed);
            tc.verifyEqual([failed.margin], sort([failed.margin]));
            tc.verifyLessThan(valueOf(entryOf(a.trace, 'stage2').outputs, 'S_H,sp'), 1.2 * sqrt(1.1));
            worst = failed(strcmp({failed.step}, 'stage2') & strcmp({failed.name}, 'S_H,sp'));
            tc.assertNumElements(worst, 1);
            tc.verifyLessThan(worst.value, 1.2);
            old = K(strcmp({K.kind}, 'old'));
            tc.verifyEqual(unique({old.proof}), {'trial'});
            k = old(strcmp({old.about}, 'stage2|S_H,sp'));
            tc.verifySubstring(k.text_tr, sprintf(['güneş–planet kavramasının çukurlaşma emniyet katsayısı %s ' ...
                'çıkıyor, en az 1,2 olmalı'], shown(worst.value, 'tr')));
            tc.verifySubstring(k.text_en, sprintf('is %s and must be at least 1.2', shown(worst.value, 'en')));
            % each failing check of the trial is told, by its step, and nothing else
            about = arrayfun(@(x) [x.step '|' x.name], t.checks(t.failed), 'UniformOutput', false);
            tc.verifyTrue(all(ismember({old.about}, about)));
            % the search of the new run knows the old teeth: heavier, and that is told
            twin = C.forward.twin;
            tc.verifyEqual(twin.state, 'found');
            tc.verifyGreaterThan(twin.mass, C.searched(2));
            k = K(strcmp({K.kind}, 'choice') & strcmp({K.about}, 'teeth'));
            tc.verifySubstring(k(1).text_tr, [gbd.ui.fmt(twin.mass, 'tr', 'Decimals', 1) ' kg']);
            tc.verifySubstring(k(1).text_tr, [shown(twin.mass - C.searched(2), 'tr') ' kg daha hafif']);
        end

        function testLighterSetWinsWhenTheOldOnePasses(tc)
            % less power: the old gearbox still passes, but a lighter one does too; the reason
            % is the rule of the search, with both masses, and the new one failed before
            [a, b] = deal(diffCase('M4', 'P_TO_kW', 1790, 'P_MC_kW', 1790), diffCase('M4'));
            [K, D, ~, C] = chainOf(a, b);
            tc.verifyEqual(D.verdict, 'design');
            tc.verifyTrue(C.forward.passes);
            tc.verifyFalse(C.back.passes);
            tc.verifyLessThan(gbd.arch.massOf(b.R.best), gbd.arch.massOf(a.R.best));
            tc.verifyEqual({K(strcmp({K.kind}, 'old')).text_tr}, {gbd.ui.str('diffwords_old_passes', 'tr')});
            k = K(strcmp({K.kind}, 'choice') & ~strcmp({K.about}, 'search'));
            tc.verifyEqual({k.proof}, {'search', 'trial'});
            for m = [gbd.arch.massOf(a.R.best), gbd.arch.massOf(b.R.best)]
                tc.verifySubstring(k(1).text_tr, [gbd.ui.fmt(m, 'tr', 'Decimals', 1) ' kg']);
            end
            worst = C.back.checks(C.back.failed(1));
            tc.verifySubstring(k(2).text_en, sprintf('would have been %s and had to be at least', ...
                shown(worst.value, 'en')));
        end

        function testOtherBearingIsTriedAtTheSameTeeth(tc)
            % plain planet bearings instead of rollers: the rule, and what the plain bearing does
            % at the old teeth and module of each stage, against its own sizing held to them
            tried = [];
            for code = {'M2', 'M4'}
                [a, b] = deal(designCase(code{1}), plainCase(code{1}));
                [K, ~, ~, C] = chainOf(a, b);
                t = C.forward;
                tc.verifyEqual({t.rules(~[t.rules.ok]).id}, {'planet_bearing'});
                tc.verifyFalse(any(startsWith({t.checks.name}, {'L_10,mis', 's_0'})));
                P = gbd.arch.parts(a).planetary;
                tc.verifyEqual({t.other.step}, {P.key});
                k = K(strcmp({K.kind}, 'old') & strcmp({K.about}, 'planet_bearing'));
                tc.verifySubstring(k.text_tr, 'makaralı rulmanla dönüyor');
                tc.verifySubstring(k.text_tr, 'ince bir yağ filmi taşır');     % the term explained
                for j = 1:numel(P)
                    [p, in, x] = deal(P(j), b.R.in, t.other(j));
                    in.modules = p.m;
                    q = struct('zs', p.zs, 'zp', p.zp, 'zr', p.zr, 'N', p.N, 'gap', p.ref.gap / p.m);
                    slow = p.ns;                        % the second stage of M2 is sized once for
                    if strcmp([a.arch p.key], 'M2stage2')           % every first stage it may follow
                        slow = p.ns * (1 - in.i_tol) / (1 + in.i_tol);
                    end
                    [s, why] = gbd.arch.stage.plainPlanetarySize(q, p.Ts, p.ns, in, slow);
                    tc.verifyEqual(x.ok, ~isempty(s));
                    if ~x.ok
                        tc.verifyEqual({x.name, x.limit}, {why.reading.name, why.reading.limit});
                        tc.verifyEqual(x.value, why.reading.value, 'RelTol', 1e-9);
                        tc.verifySubstring(k.text_tr, 'Aynı diş sayıları ve modülle');
                    end
                end
                fits = strfind(K(find(strcmp({K.kind}, 'old'), 1, 'last')).text_tr, gbd.ui.str('diffwords_bearing_fits', 'tr'));
                tc.verifyEqual(~isempty(fits), all([t.other.ok]));
                if ~isempty(fits)                       % no fault: said after the conclusion
                    last = K(find(strcmp({K.kind}, 'old'), 1, 'last')).text_tr;
                    tc.verifyLessThan(strfind(last, gbd.ui.str('diffwords_old_out', 'tr')), fits);
                end
                tried = [tried, t.other.ok]; %#ok<AGROW>
                tc.verifyTrue(gbd.diff.counterTrial(b, b).forward.passes);
            end
            tc.verifyTrue(any(~tried));                                 % one of the stages needs more
        end

        function testRatioWindow(tc)
            % a slower propeller: the old teeth miss the new ratio, and that is the reason
            [a, b] = deal(diffCase('M1'), diffCase('M1', 'n_prop_rpm', 1530));
            [K, ~, ~, C] = chainOf(a, b);
            r = C.forward.ratio;
            tc.verifyFalse(r.ok);
            tc.verifyEqual([r.i, r.target], [a.R.best.key.ratio, 22000 / 1530], 'RelTol', 1e-12);
            k = K(strcmp({K.about}, 'ratio'));
            tc.verifyEqual({k.kind, k.proof}, {'old', 'trial'});
            tc.verifySubstring(k.text_tr, sprintf('Eski dişlilerin oranı %s, yeni hedef 14,38', ...
                gbd.ui.fmt(r.i, 'tr', 'Decimals', 2)));
            load = K(strcmp({K.kind}, 'load'));
            tc.verifyEqual({load.about}, {'i_target', 'T_prop,design'});
            tc.verifyTrue(all(contains({load.text_tr}, 'tek nedeni şu girdi: pervane devri')));
        end

        function testRulesOfTheNewInputs(tc)
            % other planet counts: the rule is told, and not that the old teeth were tried again;
            % a smallest module the old one is above asks nothing
            a = diffCase('M4', 'n_prop_rpm', 1700, 'planet_counts', 3);
            b = diffCase('M4', 'n_prop_rpm', 1700, 'planet_counts', [4 5], 'm_min_mm', 1.5);
            tc.assertTrue(a.ok && b.ok);
            [K, ~, ~, C] = chainOf(a, b);
            r = C.forward.rules;
            tc.verifyEqual({r(~[r.ok]).id}, {'planet_counts'});
            tc.verifyEqual({r(~[r.ok]).has, r(~[r.ok]).wants}, {3, [4 5]});
            tc.verifyFalse(C.forward.passes);
            k = K(strcmp({K.about}, 'planet_counts'));
            tc.verifySubstring(k.text_tr, 'Eski tasarımda 3 planet var. Yeni girdilerde izin verilen planet sayıları: 4, 5');
            tc.verifyFalse(any(contains({K.text_tr}, 'bütün modülleri denedi')));
        end

        function testTwoInputsAtOnceAreSaidTo(tc)
            % power and speed of the engine up by the same share: neither alone keeps the
            % torque, and what each does alone is said; no single cause is named
            [a, b] = deal(diffCase('M4'), diffCase('M4', 'P_TO_kW', 1200, 'P_MC_kW', 1200, 'n_out_rpm', 9900));
            [K, ~, ~, C] = chainOf(a, b);
            tc.verifyEqual({C.alone.id}, {'P_TO_kW', 'P_MC_kW', 'n_out_rpm'});
            k = K(strcmp({K.about}, 'T_design'));
            tc.verifySubstring(k.text_tr, gbd.ui.str('diffwords_cause_many', 'tr'));
            up = 100 * (1200 / 895 - 1);
            tc.verifySubstring(k.text_tr, sprintf('Kalkış gücü tek başına torku %%%s artırırdı', ...
                gbd.ui.fmt(up, 'tr', 'Significant', 3)));
            tc.verifySubstring(k.text_tr, sprintf('tek başına torku %%%s azaltırdı', ...
                gbd.ui.fmt(100 * (1 - 1 / 1.1), 'tr', 'Significant', 3)));
            joint = K(strcmp({K.kind}, 'shares'));
            tc.verifySubstring(joint.text_en, 'comes from 2 inputs together: take-off power and');
            tc.verifyFalse(any(contains({joint.text_tr}, 'zami sürekli güç')));
            % power and propeller speed: the trial tells which of them breaks which rule
            b = diffCase('M4', 'P_TO_kW', 1790, 'P_MC_kW', 1790, 'n_prop_rpm', 1300);
            K = chainOf(a, b);
            old = K(strcmp({K.kind}, 'old'));
            tc.verifySubstring(old(strcmp({old.about}, 'ratio')).text_tr, 'tek başına yeten değişiklik: pervane devri');
            k = old(startsWith({old.about}, 'stage1'));
            tc.verifySubstring(k.text_tr, 'tek başına yeten değişiklik: kalkış gücü');
        end

        function testTheCertifiedLimitSetsTheTorque(tc)
            % a torque limit above the take-off torque: more power alone moves nothing, and of a
            % higher limit and more power the limit makes the whole change
            [a, b] = deal(diffCase('M4', 'T_lim_Nm', 1200), diffCase('M4', 'T_lim_Nm', 1200, 'P_TO_kW', 984.5));
            [K, D] = chainOf(a, b);
            tc.verifyTrue(any(strcmp(D.verdict, {'identical', 'margins'})));
            k = K(strcmp({K.about}, 'T_design'));
            tc.verifySubstring(k.text_tr, 'sertifikalı tork sınırı belirliyor');
            c = diffCase('M4', 'T_lim_Nm', 1400, 'P_TO_kW', 1200);
            K = chainOf(a, c);
            k = K(strcmp({K.about}, 'T_design'));
            tc.verifySubstring(k.text_en, 'One input makes the whole difference on its own: certified torque limit');
        end

        function testClearedInputIsTheOneCause(tc)
            % a torque limit taken out again: it alone moves the torque, and it is among the
            % inputs tried alone
            [a, b] = deal(diffCase('M4', 'T_lim_Nm', 1200), diffCase('M4', 'T_lim_Nm', []));
            [K, ~, ~, C] = chainOf(a, b);
            tc.verifyEqual({C.alone.id}, {'T_lim_Nm'});
            k = K(strcmp({K.about}, 'T_design'));
            tc.verifySubstring(k.text_tr, 'Bunun tek nedeni şu girdi: sertifikalı tork sınırı');
            tc.verifySubstring(K(1).text_tr, 'bu kez boş');
        end

        function testIdleIsOnlyWhatTheSizingDoesNotRead(tc)
            % the maximum continuous power sizes the bearings when the whole life is at it, and
            % the take-off mass the propeller shaft when the 1P moment is estimated from it:
            % neither is then told to be without effect
            a = diffCase('M4', 'mission_mode', 'continuous');
            b = diffCase('M4', 'mission_mode', 'continuous', 'P_MC_kW', 700);
            K = chainOf(a, b);
            tc.verifyFalse(any(strcmp({K.kind}, 'idle') & contains({K.text_tr}, 'yalnız kayıpları')));
            tc.verifyFalse(gbd.diff.sameSizing(a.params, b.params));
            wing = {'M_1P_Nm', [], 'S_wing_m2', 26, 'b_wing_m', 16, 'V_climb_kmh', 200, 'prop_chord_mm', 250};
            a = withInputs(diffCase('M4'), wing{:});
            b = withInputs(a, 'MTOW_kg', 1.2 * a.params.MTOW_kg);
            tc.verifyFalse(gbd.diff.sameSizing(a.params, b.params));
            K = chainOf(a, b);
            tc.verifyFalse(any(contains({K.text_tr}, 'hiçbir adımında kullanılmaz')));
            % a bearing life no check of the old gearbox reads still sizes its bearings: it is
            % told so, and it counts among the inputs of a difference in mass. Without a mission
            % the gears do not read it
            a = gbd.run(archCase('M0', 4560, 1500, 'mission_mode', 'continuous'));
            b = gbd.run(archCase('M0', 4560, 1500, 'mission_mode', 'continuous', ...
                'L10_req_h', 2 * a.params.L10_req_h, 'SF_min', 2.2));
            tc.assertTrue(b.ok);
            [K, D] = chainOf(a, b);
            tc.assertNotEqual(D.masses(end).delta, 0);
            k = K(strcmp({K.kind}, 'idle') & contains({K.about}, 'L10_req_h'));
            tc.verifySubstring(k.text_tr, 'tek başına eski tasarımın hiçbir kontrolünü değiştirmiyor');
            joint = K(strcmp({K.kind}, 'shares'));
            tc.verifySubstring(joint.text_tr, '2 girdiden birlikte');
            % the take-off torque under the certified limit in both runs does nothing; the limit
            % that moves with it does it all
            [a, b] = deal(diffCase('M4', 'T_lim_Nm', 1200), diffCase('M4', 'T_lim_Nm', 1400, 'P_TO_kW', 984.5));
            K = chainOf(a, b);
            k = K(strcmp({K.kind}, 'idle'));
            tc.verifyEqual({k.about}, {'P_TO_kW'});
            tc.verifySubstring(k.text_tr, 'bu iki hesapta sonucu etkilemiyor');
        end

        function testLibraryEngineIsTried(tc)
            % an engine without the values the study gives (thrust, inertia, overload factor):
            % the old gearbox is tried with what a run takes in their place, and the many inputs
            % of another engine are counted, not listed
            a = diffCase('M1');
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 'ct7_9', gbd.lib.examples());
            reg.set('onep_mode', 'left_out');
            S = reg.toStruct();
            tc.assertTrue(any(isnan([S.thrust_N, S.prop_Ip_kgm2, S.K_transient])));
            b = a;
            [b.params, b.sources] = deal(S, struct());
            for d = gbd.params.definitions()
                b.sources.(d.id) = reg.source(d.id);
            end
            C = gbd.diff.counterTrial(a, b);
            tc.verifyTrue(C.forward.ok);
            tc.verifyFalse(C.forward.passes);
            % without the 1P moment the fatigue of the propeller shaft is not judged
            tc.verifyFalse(any(strcmp({C.forward.checks.name}, 'n_f,prop')));
            tc.verifyTrue(any(strcmp({C.own.checks.name}, 'n_f,prop')));
            tc.verifyFalse(any(strcmp({gbd.diff.digest(b).checks.name}, 'n_f,prop')));
            tc.verifyFalse(any(isnan([C.forward.checks.value])));
            tc.verifyTrue(C.back.ok);
            D = gbd.diff.compare(gbd.diff.digest(a), gbd.diff.digest(b));
            K = gbd.diff.chain(D, [gbd.diff.links(a), gbd.diff.links(b)], C);
            tc.verifyTrue(any(strcmp({K.kind}, 'old')));
            tc.verifyLessThan(numel(K(1).text_tr), 500);
            tc.verifySubstring(K(1).text_tr, 'girdi daha değişti');
            k = K(strcmp({K.about}, 'T_design'));
            tc.verifySubstring(k.text_tr, 'sertifikalı tork sınırı belirliyor');
            X = gbd.diff.explain(a, b);
            tc.verifySubstring(X.T.open_tr{1}, 'pervanenin 1P momentini hesaba katmadı');
            T = gbd.diff.tables(X);
            T = T(strcmp({T.id}, 'masses'));
            % the mass is that of the parts: no row for an allowance the engine may not have
            tc.verifyFalse(any(cellfun(@(x) strcmp(x{2}, 'Accessory drives'), T.data(:, 1))));
            % a value a run cannot do without is still missed
            b.params.L10_req_h = [];
            tc.verifyFalse(gbd.diff.counterTrial(a, b).forward.ok);
        end

        function testChosenAmongTheDesignsFound(tc)
            % the count and the lightest of the new search, from its own designs
            [a, b] = deal(diffCase('M1'), diffCase('M1', 'n_prop_rpm', 1530));
            [K, ~, ~, C] = chainOf(a, b);
            % the mass of the parts as drawn: the one the page gives the chosen design as well
            [m, drawn] = arrayfun(@gbd.arch.massOf, b.R.designs);
            tc.verifyEqual([C.found.n, C.found.mass], [numel(m), min(m(drawn))]);
            k = K(strcmp({K.kind}, 'choice') & strcmp({K.about}, 'search'));
            tc.verifySubstring(k.text_tr, [gbd.ui.fmt(numel(m), 'tr') ' geçerli tasarım buldu']);
            tc.verifySubstring(k.text_tr, [gbd.ui.fmt(gbd.arch.massOf(b.R.best), 'tr', 'Decimals', 1) ' kg']);
        end

        function testLightestOfASearchWithTheFinalShafts(tc)
            % a design whose shafts grew is searched again: the lightest one of that search can
            % weigh more than the design did in the first one. Its final mass then counts
            [a, b] = deal(diffCase('M1'), diffCase('M1', 'n_prop_rpm', 1530));
            [~, D, L, C] = chainOf(a, b);
            total = gbd.arch.massOf(b.R.best);
            C.searched(2) = total - 2;
            C.found.mass = total;
            K = gbd.diff.chain(D, L, C);
            k = K(strcmp({K.kind}, 'choice') & strcmp({K.about}, 'search'));
            say = [gbd.ui.fmt(total, 'tr', 'Decimals', 1) ' kg'];
            tc.verifySubstring(k.text_tr, ['Seçilen tasarım ' say ' ile en hafifleri']);
            % lighter than all of them, as a design exchanged after the search can be
            C.found.mass = total + 1;
            K = gbd.diff.chain(D, L, C);
            k = K(strcmp({K.kind}, 'choice') & strcmp({K.about}, 'search'));
            tc.verifySubstring(k.text_tr, ['Seçilen tasarım ' say ' ile en hafifleri']);
        end

        function testWhatOnlyMovesTogether(tc)
            % both powers of the engine under a certified limit, the whole life at the lower of
            % them: neither moves the bearing life alone, both do, and that is said
            base = {'mission_mode', 'continuous', 'T_lim_Nm', 1400};
            [a, b] = deal(diffCase('M4', base{:}), diffCase('M4', base{:}, 'P_TO_kW', 1000, 'P_MC_kW', 1000));
            [K, D, ~, C] = chainOf(a, b);
            tc.assertEqual(D.verdict, 'margins');
            life = @(t) t.checks(strcmp({t.checks.name}, 'L_10,mis')).value;
            tc.verifyLessThan(life(C.forward), life(C.own));
            tc.verifyEqual([life(C.alone(1).trial), life(C.alone(2).trial)], life(C.own) * [1 1], 'RelTol', 1e-9);
            k = K(strcmp({K.kind}, 'idle'));
            tc.verifySubstring(k.text_tr, 'tek başına');
            tc.verifySubstring(k.text_tr, 'Birlikte değişince');
        end

        function testTheRuleThatFailsIsNamed(tc)
            % of two stages the one whose planet count is out, and no 'very close' for designs
            % that are not
            a = designCase('M2');
            D = gbd.diff.compare(gbd.diff.digest(a), gbd.diff.digest(a));
            [D.verdict, D.inputs] = deal('design', diffInputs(a, 'planet_counts', [3 4]));
            C = gbd.diff.counterTrial(a, a);
            k = strcmp({C.forward.rules.id}, 'planet_counts');
            [C.forward.rules(k).ok, C.forward.rules(k).has, C.forward.rules(k).wants] = deal(false, [3 5], [3 4]);
            C.forward.passes = false;
            K = gbd.diff.chain(D, gbd.diff.links(a), C);
            t = K(strcmp({K.about}, 'planet_counts') & strcmp({K.kind}, 'old')).text_tr;
            tc.verifySubstring(t, 'bir kademesinde 5 planet var');
            [a, b] = deal(diffCase('M1'), diffCase('M1', 'P_TO_kW', 984.5, 'P_MC_kW', 984.5));
            [~, D, L, C] = chainOf(a, b);
            key = D.b.design;                       % a twin equal to the chosen but for its mass
            [C.forward.twin.hunt, C.forward.twin.ratio_err] = deal(key.hunt, key.ratio_err);
            for x = [-10 -0.2 0.2 10]               % the twin lighter or heavier than the chosen
                C.forward.twin.mass = C.searched(2) + x;
                K = gbd.diff.chain(D, L, C);
                t = K(strcmp({K.kind}, 'choice') & strcmp({K.about}, 'teeth'));
                tc.verifyEqual(contains(t(1).text_tr, 'daha hafif.'), x > 0);
                tc.verifyEqual(contains(t(1).text_tr, gbd.ui.str('diffwords_unread_choice', 'tr')), x < 0);
            end
            % at the same mass the smaller ratio error comes first (gbd.arch.select.order)
            C.forward.twin.mass = C.searched(2);
            for err = [2 1 0.5] * key.ratio_err
                C.forward.twin.ratio_err = err;
                K = gbd.diff.chain(D, L, C);
                t = K(strcmp({K.kind}, 'choice') & strcmp({K.about}, 'teeth'));
                tc.verifyEqual(contains(t(1).text_tr, 'oranları hedefe daha yakın'), err > key.ratio_err);
                tc.verifyEqual(contains(t(1).text_tr, gbd.ui.str('diffwords_unread_choice', 'tr')), err <= key.ratio_err);
            end
        end

        function testInputCheckIsNotTheGearbox(tc)
            % inputs that contradict each other: no design, and the old gearbox is not to blame
            [a, b] = deal(diffCase('M4'), diffCase('M4', 'M_tip_max', 0.6));
            tc.assertFalse(b.ok);
            K = chainOf(a, b);
            k = K(strcmp({K.kind}, 'old'));
            tc.verifyEqual({k.text_tr}, {gbd.ui.str('diffwords_old_strong', 'tr')});
        end

        function testIdleInputsAreNamed(tc)
            % the take-off mass leaves the aircraft in its category; the hot day alone only bounds the flat rating
            [a, b] = deal(diffCase('M4'), diffCase('M4', 'MTOW_kg', 6000, 'dT_hot_C', 25));
            [K, D] = chainOf(a, b);
            tc.verifyEqual(D.verdict, 'identical');
            k = K(strcmp({K.kind}, 'idle'));
            tc.verifyEqual(sort({k.about}), {'MTOW_kg', 'dT_hot_C'});
            tc.verifyTrue(all(cellfun(@isempty, {k.arrows})));
            k = K(strcmp({K.kind}, 'mass'));
            tc.verifySubstring(k.text_tr, 'Toplam kütle aynı kaldı');
            tc.verifyFalse(any(ismember({K.kind}, {'old', 'stage', 'shafts', 'limit'})));
        end

        function testSharesAddUp(tc)
            % three inputs, a real search each: the shares and the rest make the total
            [a, b] = deal(diffCase('M4'), diffCase('M4', 'P_TO_kW', 1300, 'P_MC_kW', 1300, 'SH_min', 1.3, ...
                'n_prop_rpm', 1300));
            S = gbd.diff.shares(a, b);
            tc.verifyEqual({S.rows.status}, {'ok', 'ok', 'ok'});
            tc.verifyEqual({S.rows.ids}, {{'P_TO_kW', 'P_MC_kW'}, {'n_prop_rpm'}, {'SH_min'}});
            tc.verifyEqual(S.runs, 3);
            tc.verifyTrue(S.complete);
            tc.verifyEqual(sum([S.rows.mass]) + S.together.mass, gbd.arch.massOf(b.R.best) - gbd.arch.massOf(a.R.best), ...
                'AbsTol', 1e-9);
            tc.verifyEqual(sum([S.rows.eta]) + S.together.eta, S.total.eta, 'AbsTol', 1e-9);
            one = diffCase('M4', 'SH_min', 1.3);
            tc.verifyEqual(S.rows(3).mass, gbd.arch.massOf(one.R.best) - gbd.arch.massOf(a.R.best), 'AbsTol', 1e-9);
            % the chain gives them in place of 'comes from three inputs'
            K = chainOf(a, b, S);
            k = K(strcmp({K.kind}, 'shares'));
            tc.verifyEqual({k.proof}, {'runs'});
            tc.verifySubstring(k.text_tr, [shown(S.rows(3).mass, 'tr') ' kg']);
        end

        function testSharesOfAChosenDesignKeepItsGears(tc)
            % the old design was chosen: each input is tried on its gears, in a run of one design;
            % the goal beside other inputs has no share of its own, and it is never called idle
            a = diffCase('M4');
            ch = gbd.arch.choice(a, a.R.best, 'margin');
            ch.stage.mn = min(a.R.in.modules(a.R.in.modules > ch.stage.mn));
            own = gbd.run(a.params, 'Choice', ch);
            tc.assertTrue(own.ok, own.message_en);
            b = diffCase('M4', 'n_prop_rpm', 1300, 'SH_min', 1.25);
            S = gbd.diff.shares(own, b);
            tc.verifyTrue(S.held);
            for r = S.rows(strcmp({S.rows.status}, 'ok'))
                x = own.params;
                for id = r.ids
                    x.(id{1}) = b.params.(id{1});
                end
                ch.inputs = gbd.arch.inputTexts(x);
                one = gbd.run(x, 'Choice', ch);
                tc.verifyEqual(one.R.best.t, own.R.best.t);
                tc.verifyEqual(r.mass, gbd.arch.massOf(one.R.best) - gbd.arch.massOf(own.R.best), 'AbsTol', 1e-9);
            end
            tc.verifyTrue(any(strcmp({S.rows.status}, 'ok')));
            K = chainOf(own, b, S);
            words = @(K, key) any(startsWith({K.text_tr}, gbd.ui.str(['diffwords_' key], 'tr')) ...
                & endsWith({K.text_tr}, gbd.ui.str('diffwords_picked_mass', 'tr')));
            tc.verifyTrue(words(K, 'picked_old'));
            took = own;                         % the settling took it, not the user
            took.R.sized.teeth = struct('cause', 'planet_life');
            tc.verifyTrue(words(chainOf(took, b, S), 'took_old'));
            tc.verifyTrue(words(chainOf(b, took, S), 'took_new'));
            picked = b;
            picked.choice = gbd.arch.choice(b, b.R.best, 'margin');
            both = chainOf(took, picked, S);
            tc.verifySubstring(strjoin({both.text_en}, ' '), gbd.ui.str('diffwords_took_old', 'en'));
            tc.verifySubstring(strjoin({both.text_en}, ' '), gbd.ui.str('diffwords_picked_new', 'en'));
            took.R.sized.teeth.cause = 'hot_own';       % the design of the search, with its own shafts
            took.mode = a.mode;
            tc.verifyEqual(gbd.diff.digest(took).mode, a.mode);
            g = withInputs(b, 'objective', 'efficiency');
            S = gbd.diff.shares(own, g);
            row = S.rows(cellfun(@(x) any(strcmp(x, 'objective')), {S.rows.ids}));
            tc.verifyEqual(row.status, 'goal');
            tc.verifyEqual(row.reason_tr, gbd.ui.str('diffwords_share_goal', 'tr'));
            tc.verifyFalse(S.complete);
            idle = @(K, id) any(strcmp({K.kind}, 'idle') & cellfun(@(x) any(strcmp(x, id)), {K.about}));
            tc.verifyFalse(idle(chainOf(a, withInputs(a, 'objective', 'efficiency')), 'objective'));
            % the size a goal does not ask for changes nothing
            tc.verifyTrue(idle(chainOf(a, withInputs(a, 'goal_size', 'length')), 'goal_size'));
        end

        function testOneChangedInputTakesAll(tc)
            [a, b] = deal(diffCase('M4'), diffCase('M4', 'SH_min', 1.3));
            S = gbd.diff.shares(a, b, struct('RunFcn', @(varargin) error('no run is needed')));
            tc.verifyEqual(S.runs, 0);
            tc.verifyEqual({S.rows.ids}, {{'SH_min'}});
            tc.verifyEqual([S.rows.mass, S.together.mass], [S.total.mass, 0]);
            tc.verifyTrue(S.complete);
            tc.verifyEqual(S.total.mass, gbd.arch.massOf(b.R.best) - gbd.arch.massOf(a.R.best));
        end

        function testKnownSharesNeedNoSearch(tc)
            % two inputs that leave the sizing as it was, a power only the losses read and one input that acts:
            % no search, the whole mass to the one that acts, the efficiency shared exactly
            [a, b] = deal(diffCase('M4'), diffCase('M4', 'SH_min', 1.3, 'MTOW_kg', 6000, 'dT_hot_C', 20, ...
                'P_MC_kW', 800));
            S = gbd.diff.shares(a, b, struct('RunFcn', @(varargin) error('no run is needed')));
            tc.verifyEqual([S.runs, S.needed], [0 0]);
            of = @(id) S.rows(cellfun(@(x) any(strcmp(x, id)), {S.rows.ids}));
            tc.verifyEqual({of('MTOW_kg').status, of('dT_hot_C').status, of('P_MC_kW').status, of('SH_min').status}, ...
                {'none', 'none', 'none', 'ok'});
            tc.verifyEqual([of('MTOW_kg').mass, of('P_MC_kW').mass, of('SH_min').mass], [0 0 S.total.mass]);
            tc.verifyNotEqual(of('P_MC_kW').eta, 0);
            one = diffCase('M4', 'P_MC_kW', 800);
            tc.verifyEqual(of('P_MC_kW').eta, gbd.calc.efficiency.designLosses(one).eta ...
                - gbd.calc.efficiency.designLosses(a).eta, 'AbsTol', 1e-12);
            tc.verifyTrue(S.complete);
            tc.verifyEqual(S.together.mass, 0, 'AbsTol', 1e-9);
        end

        function testManyInputsAreSharedByKind(tc)
            % another engine: the inputs of one kind together, every changed input once, and the
            % propeller speed with the diameter it suits, so none conflicts. The face width
            % ratio stays that of the first design
            a = diffCase('M1');
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 'ct7_9', gbd.lib.examples());
            b = a;
            b.params = reg.toStruct();
            b.params.face_width_ratio = a.params.face_width_ratio;
            S = gbd.diff.shares(a, b, struct('MaxRuns', 0));
            defs = gbd.params.definitions();
            ids = {defs(~strcmp({defs.kind}, 'derived')).id};
            changed = ids(cellfun(@(id) ~isequaln(a.params.(id), b.params.(id)), ids));
            tc.verifyEqual(sort([S.rows.ids]), sort(changed));
            tc.verifyLessThanOrEqual(S.needed, 11);         % ten kinds and, since 22 Dec 2026, the materials
            tc.verifyEqual(nnz(arrayfun(@(r) any(startsWith(r.ids, 'mat_')), S.rows)), 1);
            tc.verifyFalse(any(strcmp({S.rows.status}, 'conflict')));
            k = cellfun(@(x) any(strcmp(x, 'n_prop_rpm')), {S.rows.ids});
            tc.verifyTrue(any(strcmp(S.rows(k).ids, 'D_prop_m')));
            tc.verifyEqual(numel(unique({S.rows.label_tr})), numel(S.rows));
        end

        function testRunsAreLimitedAndCancelled(tc)
            % a stand-in for the search: the design of a with a mass that follows the changed
            % input; a limit, a stop, a value in conflict and a search without a design
            [a, b] = deal(diffCase('M4'), diffCase('M4', 'P_TO_kW', 1300, 'P_MC_kW', 1300, 'SH_min', 1.3, ...
                'n_prop_rpm', 1300));
            seen = containers.Map({'n'}, {0});
            run = @(reg) standIn(a, reg, seen);
            S = gbd.diff.shares(a, b, struct('RunFcn', run, 'MaxRuns', 2));
            tc.verifyEqual({S.rows.status}, {'ok', 'ok', 'left_out'});
            tc.verifyEqual(seen('n'), 2);
            tc.verifyFalse(S.complete);
            tc.verifyNotEmpty(S.rows(3).reason_tr);
            tc.verifyTrue(isnan(S.rows(3).mass));
            S = gbd.diff.shares(a, b, struct('RunFcn', run, 'MaxRuns', 0));         % the list alone
            tc.verifyEqual(unique({S.rows.status}), {'left_out'});
            tc.verifyEqual(seen('n'), 2);
            S = gbd.diff.shares(a, b, struct('RunFcn', run, 'Progress', @(k, varargin) k == 2));
            tc.verifyEqual({S.rows.status}, {'ok', 'cancelled', 'cancelled'});
            tc.verifyTrue(S.cancelled);
            tc.verifyEqual(seen('n'), 3);
            tc.verifyTrue(isnan(S.together.mass));      % a rest that is not whole is none
            S = gbd.diff.shares(a, b, struct('RunFcn', run, 'Stopped', @() seen('n') == 5));
            tc.verifyEqual({S.rows.status}, {'ok', 'cancelled', 'cancelled'});     % stopped in the second
            tc.verifyEqual(S.runs, 2);
            c = b;
            c.params.n_prop_rpm = 1800;             % above the tip Mach limit of a
            S = gbd.diff.shares(a, c, struct('RunFcn', run));
            tc.verifyEqual({S.rows.status}, {'ok', 'conflict', 'no_design'});
            tc.verifySubstring(S.rows(2).reason_tr, 'Pervane devri');
            tc.verifyEqual(S.rows(3).reason_en, 'too strict');
            tc.verifyFalse(S.complete);
        end

        function testArchitectureChangeSaysWhy(tc)
            % another axis: the old architecture is out, with the reason of the screening
            [a, b] = deal(diffCase('M4'), diffCase('M4', 'axis_layout', 'offset'));
            [K, D, L, C] = chainOf(a, b);
            k = K(strcmp({K.kind}, 'architecture'));
            tc.verifyNumElements(k, 2);
            tc.verifySubstring(k(1).text_tr, 'M4');
            tc.verifySubstring(k(1).text_tr, 'pervane motorla aynı eksendedir');
            tc.verifySubstring(k(2).text_tr, ['Yeni düzen: ' D.arch{2}]);
            % both possible: the difference in mass, and that it is small against the model
            code = D.arch{2};
            [D.b.candidates(strcmp({D.b.candidates.code}, 'M4')).status] = deal('ranked');
            [D.b.candidates(strcmp({D.b.candidates.code}, 'M4')).mass] = deal(gbd.arch.massOf(b.R.best) + 2);
            K = gbd.diff.chain(D, L, C);
            k = K(strcmp({K.kind}, 'architecture'));
            tc.verifySubstring(k(1).text_tr, [code ' düzeni 2 kg daha hafif']);
            tc.verifySubstring(k(1).text_tr, 'Bu fark küçük');
            [D.b.candidates(strcmp({D.b.candidates.code}, 'M4')).mass] = deal(gbd.arch.massOf(b.R.best) * 3);
            K = gbd.diff.chain(D, L, C);
            tc.verifyFalse(any(contains({K.text_tr}, 'Bu fark küçük')));
            % chosen by the user
            c = diffCase('M4', 'architecture', 'M4', 'axis_layout', 'any');
            e = diffCase('M4', 'architecture', code, 'axis_layout', 'any');
            K = chainOf(c, e);
            k = K(strcmp({K.kind}, 'architecture'));
            tc.verifySubstring(k.text_tr, 'Girdilerde başka bir düzen seçildi: M4');
        end

        function testNoDesignSaysWhy(tc)
            % the new inputs give no design: the message, and where the old gearbox fails
            [a, b] = deal(diffCase('M4'), diffCase('M4', 'P_TO_kW', 12000));
            [K, ~, ~, C] = chainOf(a, b);
            tc.verifySubstring(K(strcmp({K.about}, 'none_b')).text_tr, 'Yeni girdilerle tasarım bulunamadı');
            tc.verifyTrue(any(strcmp({K.kind}, 'old')));
            tc.verifyTrue(C.forward.ok && ~C.back.ok);
            K = chainOf(b, a);
            tc.verifySubstring(K(strcmp({K.about}, 'none_a')).text_en, 'No design had been found with the old inputs');
            tc.verifySubstring(K(end).text_en, 'could not have been used');
            % conflicting inputs: nothing to try, and no error
            c = diffCase('M4', 'P_MC_kW', 1000);
            [K, ~, ~, C] = chainOf(a, c);
            tc.verifyNotEmpty(K);
            tc.verifyTrue(C.own.ok);
        end

        function testTextsAreReadable(tc)
            % every text of a set of pairs in both languages: no raw symbol, id, format or
            % double space, a stop at the end and a capital at the start; in the words of the
            % app: a sentence of at most 20 words (24 in English) without a semicolon, nobody
            % addressed, no old term, no term used before it is explained
            messages = {'none_a', 'none_b'};                    % they quote a message of the run
            old = 'mimari|bant|pencere|çember|temas|ileti|iz:|koşu(?!l)|öbür|(^| )(sen|siz) ';
            [a, m] = deal(diffCase('M4'), diffCase('M1'));
            B = {diffCase('M4', 'P_TO_kW', 1790, 'P_MC_kW', 1790), diffCase('M4', 'axis_layout', 'offset'), ...
                diffCase('M4', 'planet_bearing', 'plain'), diffCase('M4', 'n_prop_rpm', 1300), ...
                diffCase('M4', 'SF_min', 1.6), diffCase('M4', 'planet_counts', [4 5], 'm_min_mm', 1.5), ...
                diffCase('M4', 'T_lim_Nm', 1200), diffCase('M4', 'P_TO_kW', 12000), a};
            ids = {gbd.params.definitions().id};
            ids = ids(contains(ids, '_'));
            for pair = [cellfun(@(b) {a, b}, B, 'UniformOutput', false), ...
                    {{m, diffCase('M1', 'P_TO_kW', 984.5, 'P_MC_kW', 984.5)}, {m, diffCase('M1', 'n_prop_rpm', 1530)}}]
                both = {chainOf(pair{1}{1}, pair{1}{2}), chainOf(pair{1}{2}, pair{1}{1})};
                for c = both
                    text = strjoin({c{1}.text_tr}, ' ');
                    [use, told] = deal(regexp(text, 'ısa süreli torkta', 'once'), strfind(text, 'Kısa süreli tork: '));
                    tc.verifyEqual(numel(told), double(~isempty(use)), text);
                end
                for k = [both{:}]
                    tc.verifyTrue(any(strcmp(k.proof, {'inputs', 'formula', 'trace', 'trial', 'search', 'runs', 'result'})));
                    for s = {k.text_tr, k.text_en}
                        tc.verifyFalse(contains(s{1}, ids), s{1});
                        tc.verifyEmpty(regexp(s{1}, '_|%[sd]|  |NaN|Inf|\.\.', 'once'), s{1});
                        tc.verifyNotEmpty(regexp(s{1}, '^[A-ZÇĞİÖŞÜ].*\.$', 'once'), s{1});
                        tc.verifyEmpty(notationLeaks(s{1}), s{1});
                    end
                    tc.verifyNotEqual(k.text_tr, k.text_en);
                    if any(strcmp(k.about, messages)) || strcmp(k.kind, 'architecture') || strcmp(k.kind, 'inputs')
                        continue                                 % reasons and labels of other pages
                    end
                    tc.verifyFalse(contains([k.text_tr k.text_en], ';'), k.text_tr);
                    tc.verifyEmpty(regexp(k.text_tr, old, 'once'), k.text_tr);
                    tc.verifyLessThanOrEqual(longest(k.text_tr), 20, k.text_tr);
                    tc.verifyLessThanOrEqual(longest(k.text_en), 24, k.text_en);
                end
            end
        end
    end
end

function [K, D, L, C] = chainOf(a, b, S)
% The chain of two results with the comparison, the arrows and the trials it reads.
[Ga, Gb] = deal(gbd.diff.digest(a), gbd.diff.digest(b));
D = gbd.diff.compare(Ga, Gb);
L = [gbd.diff.links(Ga), gbd.diff.links(Gb)];
C = gbd.diff.counterTrial(a, b);
if nargin < 3
    S = [];
end
K = gbd.diff.chain(D, L, C, S);
end

function b = withInputs(a, varargin)
% The result a with other inputs, as the conditions of a trial; its design is not searched again.
reg = gbd.params.Registry();
for d = gbd.params.definitions()
    if ~strcmp(d.kind, 'derived')
        reg.set(d.id, a.params.(d.id), a.sources.(d.id));
    end
end
for k = 1:2:numel(varargin)
    reg.set(varargin{k}, varargin{k + 1});
end
b = a;
b.params = reg.toStruct();
end

function I = diffInputs(a, varargin)
% The changed inputs of a comparison of a with a run of its design with other inputs.
I = gbd.diff.compare(gbd.diff.digest(a), gbd.diff.digest(withInputs(a, varargin{:}))).inputs;
end

function res = standIn(a, reg, seen)
% The design of a with 5 kg more, or no design for a stricter contact safety factor.
seen('n') = seen('n') + 1; %#ok<NASGU> a handle: the caller reads it
res = a;
res.params = reg.toStruct();
if res.params.SH_min > 1.2
    res.ok = false;
    [res.message, res.message_en] = deal('çok sıkı', 'too strict');
    return
end
res.R.best.mass.drawn = gbd.arch.massOf(a.R.best) + 5;
end

function s = shown(x, lang)
% The size of a number as a sentence writes it: three significant digits.
s = gbd.ui.fmt(abs(x), lang, 'Significant', 3);
end

function n = longest(text)
% The words of the longest sentence of a text; a stop inside a number or a ratio ends none.
parts = regexp(text, '(?<=[.:])\s+(?=[A-ZÇĞİÖŞÜ0-9])', 'split');
n = max(cellfun(@(p) numel(strsplit(strtrim(p), ' ')), parts));
end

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
                    if strcmp(x.name, 'M_1P')           % 'grows with the propeller torque'
                        tc.verifySubstring(source, 'pervane torkuyla ölçeklenmiş');
                    else
                        tc.verifySubstring(source, x.from);
                    end
                end
                step = L(strcmp({L.kind}, 'step'));
                tc.verifyTrue(any(strcmp({step.from}, 'stage1') & strcmp({step.to}, 'layout.shafts')));
                tc.verifyTrue(any(strcmp({L.from}, 'SH_min') & strcmp({L.to}, 'stage2')));
                tc.verifyTrue(any(strcmp({L.from}, 'prop_Ip_kgm2') & strcmp({L.to}, 'M_gyro_Nm')));
                tc.verifyFalse(any(strcmp({L.from}, 'MTOW_kg')));   % no step reads it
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
                    tc.verifyEqual(t.mass, res.R.best.mass.total);
                end
                tc.verifyEmpty(C.alone);
                tc.verifyEmpty(C.own.other);
                tc.verifyEqual(C.forward.twin.state, 'found', res.arch);
                tc.verifyEqual(C.forward.twin.mass, res.R.best.mass.total);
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
            brg = a.R.best.s2.brg;
            P = hypot(1.1 * brg.F_gear * in.mission(:, 2), brg.F_c);
            L10 = 1 / sum(in.mission(:, 1) .* 60 * a.R.best.s2.n_p_rel / 1e6 .* (P / brg.C) .^ (10 / 3));
            tc.verifyEqual(value('L_10,mis'), L10, 'RelTol', 1e-9);
            L = rgb_layout(a.R.best.t, setfield(a.R.best.s1, 'r', iso6336_lite(a.R.best.s1.g, in.T_PT, in.n_PT, in.f)), ...
                a.R.best.s2, in);
            tc.verifyEqual(L.mid.sh.d_o, a.R.best.mid.sh.d_o);      % the old diameter still does
            tc.verifyEqual(value('n_f,mid'), L.mid.sh.n_f, 'RelTol', 1e-9);
            tc.verifyEqual(value('n_f,prop'), L.prop.sh.n_f, 'RelTol', 1e-9);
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
            worst = t.checks(t.failed(1));
            tc.verifyEqual({worst.step, worst.name}, {'stage2', 'S_H,sp'});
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
            tc.verifyGreaterThan(twin.mass, b.R.best.mass.total);
            k = K(strcmp({K.kind}, 'choice') & strcmp({K.proof}, 'search'));
            tc.verifySubstring(k(1).text_tr, [shown(twin.mass, 'tr') ' kg']);
            tc.verifySubstring(k(1).text_tr, [shown(twin.mass - b.R.best.mass.total, 'tr') ' kg daha hafif']);
        end

        function testLighterSetWinsWhenTheOldOnePasses(tc)
            % less power: the old gearbox still passes, but a lighter one does too; the reason
            % is the rule of the search, with both masses, and the new one failed before
            [a, b] = deal(diffCase('M4', 'P_TO_kW', 1790, 'P_MC_kW', 1790), diffCase('M4'));
            [K, D, ~, C] = chainOf(a, b);
            tc.verifyEqual(D.verdict, 'design');
            tc.verifyTrue(C.forward.passes);
            tc.verifyFalse(C.back.passes);
            tc.verifyLessThan(b.R.best.mass.total, a.R.best.mass.total);
            tc.verifyEqual({K(strcmp({K.kind}, 'old')).text_tr}, {gbd.ui.str('diffwords_old_passes', 'tr')});
            k = K(strcmp({K.kind}, 'choice'));
            tc.verifyEqual({k.proof}, {'search', 'trial'});
            for m = [a.R.best.mass.total, b.R.best.mass.total]
                tc.verifySubstring(k(1).text_tr, [shown(m, 'tr') ' kg']);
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
                    [s, why] = gbd.arch.stage.plainPlanetarySize(q, p.Ts, p.ns, in);
                    tc.verifyEqual(x.ok, ~isempty(s));
                    if ~x.ok
                        tc.verifyEqual({x.name, x.limit}, {why.reading.name, why.reading.limit});
                        tc.verifyEqual(x.value, why.reading.value, 'RelTol', 1e-9);
                        tc.verifySubstring(k.text_tr, 'Aynı diş sayıları ve modülle');
                    end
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
            tc.verifySubstring(k.text_tr, 'Eski dişlilerin oranı 12,97, yeni hedef 14,38');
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

        function testIdleInputsAreNamed(tc)
            % the take-off mass enters no step; the hot day alone only bounds the flat rating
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
            tc.verifyEqual(sum([S.rows.mass]) + S.together.mass, b.R.best.mass.total - a.R.best.mass.total, ...
                'AbsTol', 1e-9);
            tc.verifyEqual(sum([S.rows.eta]) + S.together.eta, S.total.eta, 'AbsTol', 1e-9);
            one = diffCase('M4', 'SH_min', 1.3);
            tc.verifyEqual(S.rows(3).mass, one.R.best.mass.total - a.R.best.mass.total, 'AbsTol', 1e-9);
            % the chain gives them in place of 'comes from three inputs'
            K = chainOf(a, b, S);
            k = K(strcmp({K.kind}, 'shares'));
            tc.verifyEqual({k.proof}, {'runs'});
            tc.verifySubstring(k.text_tr, [shown(S.rows(3).mass, 'tr') ' kg']);
        end

        function testOneChangedInputTakesAll(tc)
            [a, b] = deal(diffCase('M4'), diffCase('M4', 'SH_min', 1.3));
            S = gbd.diff.shares(a, b, struct('RunFcn', @(varargin) error('no run is needed')));
            tc.verifyEqual(S.runs, 0);
            tc.verifyEqual({S.rows.ids}, {{'SH_min'}});
            tc.verifyEqual([S.rows.mass, S.together.mass], [S.total.mass, 0]);
            tc.verifyTrue(S.complete);
            tc.verifyEqual(S.total.mass, b.R.best.mass.total - a.R.best.mass.total);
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
            [D.b.candidates(strcmp({D.b.candidates.code}, 'M4')).mass] = deal(b.R.best.mass.total + 2);
            K = gbd.diff.chain(D, L, C);
            k = K(strcmp({K.kind}, 'architecture'));
            tc.verifySubstring(k(1).text_tr, [code ' düzeni 2 kg daha hafif']);
            tc.verifySubstring(k(1).text_tr, 'Bu fark küçük');
            [D.b.candidates(strcmp({D.b.candidates.code}, 'M4')).mass] = deal(b.R.best.mass.total * 3);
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
res.R.best.mass.total = a.R.best.mass.total + 5;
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

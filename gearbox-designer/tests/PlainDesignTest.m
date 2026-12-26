classdef PlainDesignTest < matlab.unittest.TestCase
%PLAINDESIGNTEST The planet bearing as a choice of the design: roller or plain.
%   The runs with rollers are pinned to the last bit (verifyPinned; on another processor to
%   1e-12); those with plain planet bearings are checked for what they give and for what
%   they no longer say.

    properties (Constant)
        % code, digest (resultHash) of res.R and of the numbers of res.trace (withoutTexts:
        % its texts may be written anew) of each design case. Written anew with the mass of the
        % drawn parts (23 Dec 2026): the estimate of the search is the volume of the parts as they
        % are drawn, without the factors, the 10 % and the 6 kg of the earlier model; the lightest
        % design wins whatever its number of planets and its teeth, and the best are weighed
        BEFORE = {
            'M0', 'bdd47650537cb930b1ebe8f414348ac11a0c279db1ca14507e95ca329146946b', ...
                  'db42df3dbfebe5d24e7a98e2b414a30e83ea86baf9afddec0a6fa2ce681d7ad3'
            'M1', 'e1b7b7fb6ae5eac99ac000256ff68d01b4f675bf7d50e835810d5fd56d250f26', ...
                  '4a4013ba7f6151b12720462a36ac319649cd6acb0bd614bfc0f00b45d3b6babb'
            'M2', '4ffab69dacc6b8348785e15af942369440c50675134d486757420c2674db4c9d', ...
                  'd9b21871a74db8573a72ff87b494e8bdd736d0dea2f5f2ba18985a20fe3c9054'
            'M3', '0e611cacf1ea578f620989b0a42d72722b7ec1e409f8221d6bee4dfe44b2ae88', ...
                  '43cc872edb8f93acd2c60cb05da062d363bdefca4ae5c17c4a3300f869c5c7d4'
            'M4', '367e80a5a5bf3d0dab2766eddf5ecdf764faf89ba0193d110055c19254ef1232', ...
                  '51d9943e2a337624018830b0c7052dad41fe283434ca853a70e7ba863fcb0ade'}
    end

    methods (Test)
        function testRollerRunsAreUntouched(tc)
            for k = 1:size(tc.BEFORE, 1)
                [code, R, trace] = tc.BEFORE{k, :};
                res = designCase(code, 'search');       % the shafts as the search compares them
                verifyPinned(tc, rmfield(res.R, 'sized'), [code '.R'], R);
                verifyPinned(tc, withoutTexts(res.trace), [code '.trace'], trace);
            end
        end

        function testStudyWithPlainBearings(tc)
            % the study with plain planet bearings: a design whose bearing meets its limits,
            % its mass, pin and loss readable in the result and in the trace
            res = plainCase('M1');
            L = res.R.best;
            b = L.s2.brg;
            tc.verifyEqual(b.kind, 'plain');
            tc.verifyTrue(b.plain.ok);
            tc.verifyEqual(L.mass.total, traceValue(res, 'mass', 'm_total'));
            shown = @(name) traceValue(res, 'layout.bearings', name);
            tc.verifyEqual(shown('d_pin'), b.d_pin);
            tc.verifyEqual([shown('D'), shown('B')], [b.D_or, b.L_w]);
            tc.verifyEqual(shown('P_f'), b.plain.P_f_W);
            tc.verifyGreaterThan(b.plain.P_f_W, 100);
            tc.verifyLessThan(b.plain.P_f_W, 5000);
            tc.verifyEqual(shown('Q'), b.plain.Q_Lmin);
            % the bearing again from its own definition: the bore inside the rim, the ring's
            % mass, the load of two meshes and of the centrifugal force
            [s, in] = deal(L.s2, res.R.in);
            shares = b.D_or / (s.dp - 2.5 * s.m - 2 * in.rim * s.m);
            tc.verifyLessThan(min(abs(shares - [0.6 0.7 0.8 0.9 1])), 1e-9);
            tc.verifyEqual(s.m_planet, in.rho_steel * pi / 4 * (s.dp^2 - b.D_or^2) * s.b, 'RelTol', 1e-9);
            F_c = s.m_planet * (s.ds + s.dp) / 2000 * (2 * pi * s.n_c / 60)^2;
            kg = in.Kgam(in.N_list == L.t.N);
            tc.verifyEqual(b.P100, hypot(2 * kg * s.Ft_mesh, F_c), 'RelTol', 1e-9);
            % no life in the checks; the limits are the inputs' and the calculator's
            C = entryOf(res.trace, 'layout.bearings').checks;
            lim = @(q) C(strcmp({C.quantity}, q)).limit;
            LIM = gbd.calc.plainbearing.limits();
            tc.verifyEqual([lim('p_m'), lim('h_min'), lim('T_ex')], ...
                [res.params.p_plain_MPa, gbd.calc.plainbearing.filmLimit(b.D_or, b.plain.U), res.params.T_oil_out_C]);
            tc.verifyEqual(res.params.T_oil_out_C, LIM.T_force_C);     % the default
            tc.verifyTrue(all([C.pass]));
        end

        function testTraceAndGuideOfPlainDesigns(tc)
            % the texts of the trace keep every rule of the trace, the guide's numbers are
            % the rows', on the three architectures with planets
            for code = {'M1', 'M2', 'M4'}
                res = plainCase(code{1});
                verifyTraceTexts(tc, res.trace);
                verifyGuide(tc, res.trace);
                e = entryOf(res.trace, 'layout.bearings');
                rel = strjoin([e.guide_tr.design, e.guide_en.design], newline);
                for lead = {'D_max', 'm_planet', 'F_c', 'P_100', 'p_m', 'So', 'h_min', 'P_f', 'Re'}
                    tc.verifyNotEmpty(regexp(rel, ['(^|\n)' lead{1} '(,\d)? = '], 'once'), ...
                        [code{1} ': ' lead{1}]);
                end
                % what the step does not cover, and what the two inputs move
                verifySays(tc, strjoin(e.guide_tr.assumptions, ' '), {{'kalkış', 'çalıştırma', 'başlatma'}, ...
                    {'duruş', 'durdurma', 'durma'}});
                verifySays(tc, strjoin(e.guide_en.assumptions, ' '), {'start', 'stop'});
            end
            % smaller modules and a pressure above the general limit: the texts name both
            % inputs and that the pressure needs the maker's data
            res = gbd.run(archCase('M4', 9000, 1500, 'planet_bearing', 'plain', 'm_min_mm', 1, 'p_plain_MPa', 9));
            tc.assertTrue(res.ok);
            verifyTraceTexts(tc, res.trace);
            verifyGuide(tc, res.trace);
            e = entryOf(res.trace, 'layout.bearings');
            verifySays(tc, strjoin(e.guide_en.assumptions, ' '), {'bearing', {'maker', 'manufacturer'}});
            s = entryOf(res.trace, 'stage1').inputs;
            tc.verifySubstring(s.source{strcmp(s.name, '{m}')}, 'parametre: m_min_mm');
            % the condition of the design, the state of the transient film and what is not
            % checked at it
            e = entryOf(plainCase('M1').trace, 'layout.bearings');
            f = plainCase('M1').R.best.s2.brg.plain;
            tc.verifyEqual(traceValue(plainCase('M1'), 'layout.bearings', 'k_n,st'), ...
                f.st.n / plainCase('M1').R.best.s2.n_p_rel);
            verifySays(tc, strjoin(e.guide_en.meaning, ' '), {'oil film', 'limit'});
            tc.verifyFalse(contains(strjoin(e.guide_en.meaning, ' '), 'nearest row'));
            verifySays(tc, strjoin(e.guide_en.assumptions, ' '), {'oil', 'input'});
            tc.verifySubstring(strjoin(e.guide_tr.assumptions, ' '), 'en çok T_en = 70 °C sıcaklıkta girmesi koşuluyla');
            verifySays(tc, strjoin(e.guide_en.assumptions, ' '), {'rated', 'only'});
            verifySays(tc, strjoin(e.guide_tr.assumptions, ' '), {'yalnız', 'anma'});
            % what the overspeed enters, with either planet bearing
            for pair = {plainCase('M1'), 'bearings: the oil film'; designCase('M1'), 'only in the static safety factor'}'
                g = entryOf(pair{1}.trace, 'derived.torque').guide_en;
                tc.verifySubstring(g.assumptions{end}, pair{2});
            end
        end

        function testEveryPairKeepsItsFilm(tc)
            % the second stage of M2, sized once for the pairs it is in at their largest
            % torque and speed: its film holds in every pair at the pair's own torque and
            % lower speed too, rated and transient, up to the overspeed. The trace gives the
            % state of the lower speeds
            for S = {archCase('M2', 4000, 500, 'planet_counts', 3, 'planet_bearing', 'plain'), plainCase('M2').params}
                res = gbd.run(S{1});
                tc.assertTrue(res.ok, res.message_en);
                in = res.R.in;
                o = gbd.arch.stage.plainOptions(in);
                for L = reshape(res.R.designs, 1, [])
                    [t, s] = deal(L.t2, L.s2);
                    own = gbd.arch.stage.planetStage(t.zs, t.zp, t.zr, t.N, s.m, s.b, in.T_PT * L.t1.i, in.n_PT / L.t1.i, in);
                    F_c = s.m_planet * (s.ds + s.dp) / 2000 * (2 * pi * own.n_c / 60)^2;
                    p = gbd.arch.stage.plainPlanet(s.brg.D_or, s.brg.L_w, hypot(own.brg.F_gear, F_c), own.n_p_rel, ...
                        gbd.arch.stage.plainStates(o, own.brg.F_gear, F_c, own.n_p_rel, s.brg.D_or, in));
                    r = gbd.arch.select.reading(p.checks);
                    tc.verifyTrue(p.ok, sprintf('%s = %g, limit %g', r.name, r.value, r.limit));
                end
                lo = res.R.best.s2.brg.plain.lo;
                k = traceValue(res, 'layout.bearings', 'k_n,lo,2');
                tc.verifyEqual(k, lo.n / res.R.best.s2.n_p_rel);
                tc.verifyGreaterThanOrEqual(k, (1 - in.i_tol) / (1 + in.i_tol) * (1 - 1e-12));
                tc.verifyLessThan(k, 1);
                e = entryOf(res.trace, 'layout.bearings');
                tc.verifyTrue(any(strcmp({e.checks.quantity}, 'h_min,lo,2')));
                tc.verifyFalse(any(strcmp({e.checks.quantity}, 'h_min,lo,1')));
                tc.verifySubstring(strjoin(e.guide_en.meaning, ' '), 'checked at the lower speeds too');
                tc.verifySubstring(strjoin(e.guide_tr.meaning, ' '), 'düşük devirlerde de kontrol edildi');
            end
            tc.verifyEmpty(plainCase('M1').R.best.s2.brg.plain.lo);     % sized at its own speed
        end

        function testConditionsOfTheFilmLimit(tc)
            % the conditions under which the table of the film limit holds stand in the
            % trace and on the page of the calculator, in both languages
            e = entryOf(plainCase('M4').trace, 'layout.bearings');
            S = gbd.calc.plainbearing.spec();
            says = {'bölüm 5.1)', 'ection 5.1)'};
            for c = {e.guide_tr.assumptions, says{1}; e.guide_en.assumptions, says{2}; ...
                    S.panels.scope_tr, says{1}; S.panels.scope_en, says{2}}'
                text = strjoin(reshape(cellstr(c{1}), 1, []), ' ');
                tc.verifySubstring(text, c{2});
                tc.verifySubstring(text, 'ISO 7902-3:2026');
            end
        end

        function testEfficiencyAtTheOilOfTheDesign(tc)
            % the losses of a plain design, and the page fed from it, take the mean oil
            % temperature of the inlet temperature its bearings were sized with; a roller
            % design keeps the 115 °C of the page
            loss = @(varargin) gbd.calc.efficiency.designLosses(varargin{:}).P_loss;
            res = plainCase('M4');
            for T = [70 55]
                res.R.in.T_oil_in_C = T;
                tc.verifyEqual(loss(res), loss(res, struct('T_oil', T + 15)));
                tc.verifyNotEqual(loss(res), loss(res, struct('T_oil', 115)));
                set = gbd.calc.efficiency.designSets(res);
                tc.verifyEqual({set.values.Toil_C, set.entry.Toil_C}, {T + 15, 'layout.bearings'});
            end
            roller = designCase('M4');
            tc.verifyEqual(loss(roller), loss(roller, struct('T_oil', 115)));
            tc.verifyFalse(isfield(gbd.calc.efficiency.designSets(roller).values, 'Toil_C'));
            % M3 has no planets: its input planet_bearing changes nothing
            S = designCase('M3');
            S.R.in.planet_bearing = 'plain';
            tc.verifyEqual(loss(S), loss(designCase('M3')));
        end

        function testOneOilTemperatureForTheDesign(tc)
            % the input reaches the sizing, the trace, the losses and the sets of the plain
            % bearing and lubrication pages; a roller design does not read it
            S = archCase('M4', 9000, 1500, 'planet_bearing', 'plain', 'T_oil_in_C', 60);
            res = gbd.run(S);
            tc.assertTrue(res.ok, res.message_en);
            p = res.R.best.s.brg.plain;
            tc.verifyGreaterThan(p.T_ex, 60);
            e = entryOf(res.trace, 'layout.bearings').inputs;
            k = strcmp(e.name, 'T_en');
            tc.verifyEqual(traceValue(res, 'layout.bearings', 'T_en'), 60);
            tc.verifySubstring(e.source{k}, 'T_oil_in_C');
            set = gbd.calc.plainbearing.designSets(res);
            tc.verifyEqual(set.values.Ten_C, 60);
            out = gbd.calc.plainbearing.compute(withSet(gbd.calc.plainbearing.spec(), set));
            tc.verifyEqual(rowValue(out, 'T_ex'), p.T_ex, 'AbsTol', 0.5);
            set = gbd.calc.lube.designSets(res);
            tc.verifyEqual(set.values.Tin_C, 60);
            tc.verifyEqual(set.entry.Tin_C, 'layout.bearings');
            hot = res;
            hot.R.in.T_oil_in_C = 80;
            loss = @(r) gbd.calc.efficiency.designLosses(r).P_loss;
            tc.verifyLessThan(loss(hot), loss(res));                  % thinner oil, less friction
            % rollers: the page keeps its own temperature and the design does not change
            tc.verifyFalse(isfield(gbd.calc.lube.designSets(designCase('M4')).values, 'Tin_C'));
            S = designCase('M4').params;
            S.T_oil_in_C = 95;
            verifyPinned(tc, searched(S).R, 'M4.R', tc.BEFORE{strcmp(tc.BEFORE(:, 1), 'M4'), 2});
        end

        function testOneOutletLimitForTheDesign(tc)
            % the limit of the oil leaving the bearing is an input: it reaches the sizing,
            % the trace, the set of the plain bearing page and its check there; a roller
            % design does not read it
            S = archCase('M4', 9000, 1500, 'planet_bearing', 'plain', 'T_oil_out_C', 115);
            res = gbd.run(S);
            tc.assertTrue(res.ok, res.message_en);
            tc.verifyLessThan(res.R.best.s.brg.plain.T_ex, 100);      % so the same design as at 100 °C
            tc.verifyEqual(res.R.best.mass, plainCase('M4').R.best.mass);
            C = entryOf(res.trace, 'layout.bearings').checks;
            tc.verifyEqual(C(strcmp({C.quantity}, 'T_ex')).limit, 115);
            e = entryOf(res.trace, 'layout.bearings').inputs;
            tc.verifySubstring(e.source{strcmp(e.name, 'T_ex,lim')}, 'T_oil_out_C');
            set = gbd.calc.plainbearing.designSets(res);
            tc.verifyEqual(set.values.Tlim_C, 115);
            out = gbd.calc.plainbearing.compute(withSet(gbd.calc.plainbearing.spec(), set));
            tc.verifyEqual(out.checks(strcmp({out.checks.id}, 'temperature')).limit, 115);
            S = designCase('M4').params;
            S.T_oil_out_C = 120;
            verifyPinned(tc, searched(S).R, 'M4.R', tc.BEFORE{strcmp(tc.BEFORE(:, 1), 'M4'), 2});
        end

        function testNoRollerWordsInAPlainDesign(tc)
            % a sentence that names a life, a roller or a roller bearing is one about the
            % main bearings: none speaks of a planet's
            for code = {'M1', 'M2', 'M4'}
                res = plainCase(code{1});
                for lang = {'tr', 'en'}
                    verifyNoRollers(tc, traceText(res, lang{1}), [code{1} ' ' lang{1}]);
                end
                for f = {'message', 'message_en'}
                    verifyNoRollers(tc, res.(f{1}), [code{1} ' ' f{1}]);
                end
                W = gbd.report.designWarnings(res);
                W = W(~strcmp({W.code}, 'experimental'));   % what the validation runs took
                verifyNoRollers(tc, strjoin([{W.msg_tr}, {W.msg_en}, {W.action_tr}, {W.action_en}], newline), [code{1} ' warnings']);
                names = entryOf(res.trace, 'layout.bearings').outputs.name;
                tc.verifyEmpty(intersect(regexprep(names, ',\d$', ''), ...
                    {'C', 'C_0', 'L_10,mis', 'L_10,100', 's_0', 'Z_w', 'D_w', 'D_pw', 'D_or'}), code{1});
            end
        end

        function testCalculatorAgreesWithThePlainDesign(tc)
            % the plain bearing calculator fed from the design computes the same bearing:
            % the film, the outlet temperature, the loss and the flow within 2 %, against
            % the same limits; the set is no trial
            S = gbd.calc.plainbearing.spec();
            for code = {'M1', 'M2', 'M4'}
                res = plainCase(code{1});
                sets = gbd.calc.plainbearing.designSets(res);
                stages = gbd.arch.parts(res).planetary;
                tc.assertNumElements(sets, numel(stages), code{1});
                for k = 1:numel(sets)
                    p = stages(k).ref.brg.plain;
                    out = gbd.calc.plainbearing.compute(withSet(S, sets(k)));
                    gbd.calc.validateOut(out, S);
                    row = @(id) out.rows(strcmp({out.rows.id}, id)).value;
                    got = [row('hmin'), row('Pf'), row('Q'), row('Re')];
                    tc.verifyEqual(got, [p.h_min_um, p.P_f_W, p.Q_Lmin, p.Re], 'RelTol', 0.02, code{1});
                    names = {'hmin', 'h_min'; 'pbar', 'p_m'; 'temperature', 'T_ex'};
                    for j = 1:3
                        c = out.checks(strcmp({out.checks.id}, names{j, 1}));
                        own = p.checks(strcmp(p.checks(:, 1), names{j, 2}), :);
                        tc.verifyEqual(c.state, 'pass', names{j, 1});
                        tc.verifyEqual(c.limit, own{4}, names{j, 1});
                        tc.verifyEqual(c.value, own{2}, 'RelTol', 0.02, names{j, 1});
                    end
                    tc.verifyFalse(contains(sets(k).label_tr, 'deneme'));
                    tc.verifyFalse(contains(sets(k).label_en, 'trial'));
                end
            end
            % another allowable pressure goes with the bearing
            res = plainCase('M4');
            res.R.in.p_plain_MPa = 9;
            sets = gbd.calc.plainbearing.designSets(res);
            tc.verifyEqual(sets(1).values.plim_MPa, 9);
            out = gbd.calc.plainbearing.compute(withSet(S, sets(1)));
            tc.verifyEqual(out.checks(strcmp({out.checks.id}, 'pbar')).limit, 9);
            % the planetary stage page rates rollers: it says so of a plain design
            label = @(res) gbd.calc.planetary.designSets(res).label_en;
            verifySays(tc, label(plainCase('M1')), {'planet', 'bearing', 'design', 'plain bearing'});
            tc.verifyFalse(contains(label(designCase('M1')), 'plain'));
            tc.verifyEmpty(setdiff({gbd.calc.fits.designSets(plainCase('M1')).label_en}, ...
                {gbd.calc.fits.designSets(designCase('M1')).label_en}));
        end

        function testLossesOfAPlainDesign(tc)
            % the loss of the planet bearings is the friction power of the film at the mean
            % planet's load, computed again at another load; the other items need no oil of
            % their own (Q_min 0)
            res = plainCase('M1');
            D = gbd.calc.efficiency.designLosses(res);
            tc.verifyTrue(D.complete);
            tc.verifyEqual(sum([D.items.P]), D.P_loss, 'RelTol', 1e-12);
            [s, in, N] = deal(res.R.best.s2, res.R.in, res.R.best.t.N);
            kg = in.Kgam(in.N_list == N);
            k = strcmp({D.items.kind}, 'bearing') & strcmp({D.items.part}, 'stage2');
            tc.assertEqual(sum(k), 1);
            film = @(f) gbd.arch.stage.plainPlanet(s.brg.D_or, s.brg.L_w, ...
                hypot(f * s.brg.F_gear / kg, s.brg.F_c), s.n_p_rel, gbd.arch.stage.plainOptions(in));
            tc.verifyEqual(D.items(k).P, N * film(1).P_f_W, 'RelTol', 1e-9);
            tc.verifyEqual(D.items(k).Q_min, film(1).Q_Lmin, 'RelTol', 1e-9);
            tc.verifyEqual([D.items(~k).Q_min], zeros(1, sum(~k)));
            for f = [0.5 0.1 0]
                half = gbd.calc.efficiency.designLosses(res, struct('f_T', f));
                tc.verifyTrue(all(isfinite([half.items.P])), sprintf('%g', f));
                tc.verifyEqual(half.items(k).P, N * film(f).P_f_W, 'RelTol', 1e-9);
            end
            tc.verifyGreaterThan(half.items(k).P, 0.2 * D.items(k).P);  % a film's loss stays with the speed
            % the page has the same efficiency from the design's set, on every architecture
            S = gbd.calc.efficiency.spec();
            for code = {'M1', 'M2', 'M4'}
                D = gbd.calc.efficiency.designLosses(plainCase(code{1}));
                out = gbd.calc.efficiency.compute(withSet(S, gbd.calc.efficiency.designSets(plainCase(code{1}))));
                tc.verifyEqual(out.headline.value, 100 * D.eta, 'RelTol', 1e-9, code{1});
            end
            tc.verifyFalse(isfield(gbd.calc.efficiency.designSets(designCase('M1')).values, 'Pextra_W'));
            D = gbd.calc.efficiency.designLosses(designCase('M1'));
            tc.verifyEqual([D.items.Q_min], zeros(1, numel(D.items)));
        end

        function testFlowReachesTheLubricationPage(tc)
            % the oil of each plain planet bearing is the least flow of its row, and the
            % page gives the bearings at least that
            S = gbd.calc.lube.spec();
            res = plainCase('M1');
            D = gbd.calc.efficiency.designLosses(res);
            film = D.items([D.items.Q_min] > 0);
            tc.assertNumElements(film, 1);
            set = gbd.calc.lube.designSets(res);
            t = set.values.lube_heat;
            k = find(t.Qmin_Lmin > 0);
            tc.assertNumElements(k, 1);
            tc.verifyEqual([t.kind(k), t.count(k)], [3, res.R.best.t.N]);
            tc.verifyEqual(t.Qmin_Lmin(k), res.R.best.s2.brg.plain.Q_Lmin, 'RelTol', 0.2);   % K_gamma, P_MC
            tc.verifyEqual(t.Qmin_Lmin(k), film.Q_min, 'RelTol', 1e-12);
            out = gbd.calc.lube.compute(withSet(S, set));
            gbd.calc.validateOut(out, S);
            tc.verifyGreaterThanOrEqual(rowValue(out, sprintf('Q_%d', k)), film.count * film.Q_min * (1 - 1e-9));
            t = gbd.calc.lube.designSets(designCase('M1')).values.lube_heat;
            tc.verifyEqual(t.Qmin_Lmin, zeros(height(t), 1));
        end

        function testReportWorkbookAndScriptOfAPlainDesign(tc)
            % the files of a plain design: its bearing named, no roller beside a planet; the
            % script gives the same result again
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            res = plainCase('M4');
            for lang = {'tr', 'en'}
                L = lang{1};
                html = fileread(gbd.report.writeHtml(res, fullfile(folder, L), L), 'Encoding', 'UTF-8');
                text = regexprep(regexprep(html, '<(style|script)[^>]*>.*?</\1>', ' '), '<[^>]*>', newline);
                shown = strrep(text, gbd.arch.label('M4').(['basis_' L]), '');   % the validation's rollers
                verifyNoRollers(tc, shown, ['report ' L]);
                tc.verifySubstring(text, gbd.ui.str('choice_planet_bearing_plain', L));
                file = gbd.report.writeWorkbook(fullfile(folder, [L '.xlsx']), res, [], L);
                for sheet = reshape(sheetnames(file), 1, [])
                    C = readcell(file, 'Sheet', sheet);
                    C = C(cellfun(@ischar, C));
                    verifyNoRollers(tc, strrep(strjoin(C', newline), gbd.arch.label('M4').(['basis_' L]), ''), ...
                        [char(sheet) ' ' L]);
                end
            end
            script = fullfile(folder, 'plain_design.m');
            gbd.report.writeScript(res, script);
            text = fileread(script, 'Encoding', 'UTF-8');
            tc.verifyNotEmpty(regexp(text, 'S\.planet_bearing\s*= ''plain''', 'once'));
            again = resultOf(script);
            tc.verifyEqual(resultHash(again.R), resultHash(gbd.size.settle(res).R));     % the script settles too
        end

        function testOldProjectKeepsTheRollerBearing(tc)
            % inputs recorded before the choice existed: the roller bearing, modules from
            % 2 mm, the same result
            new = {'planet_bearing', 'm_min_mm', 'p_plain_MPa', 'T_oil_in_C', 'T_oil_out_C'};
            S = rmfield(archCase('M4', 9000, 1500), new);
            res = searched(S);
            [~, R, trace] = tc.BEFORE{strcmp(tc.BEFORE(:, 1), 'M4'), :};
            verifyPinned(tc, res.R, 'M4.R', R);
            verifyPinned(tc, withoutTexts(res.trace), 'M4.trace', trace);
            tc.verifyEqual({res.params.planet_bearing, res.params.m_min_mm}, {'roller', 2});
        end

        function testM0AndM3IgnoreTheInput(tc)
            % the architectures without planets do not read the choice of the planet bearing
            C = gbd.arch.catalog();
            for code = {'M0', 'M3'}
                tc.verifyFalse(any(ismember({'planet_bearing', 'p_plain_MPa', 'T_oil_in_C', 'T_oil_out_C'}, C(strcmp({C.code}, code{1})).reads)));
                S = designCase(code{1}).params;
                S.planet_bearing = 'plain';
                S.p_plain_MPa = 12;
                res = gbd.run(S);
                tc.assertTrue(res.ok, code{1});
                tc.verifyEqual(res.R.best, designCase(code{1}).R.best, code{1});
            end
        end

        function testDrawnWithItsBushes(tc)
            % each planet shows the bush of its bearing on the pin, and turns with it; a
            % roller design is drawn as before
            fig = figure('Visible', 'off');
            closer = onCleanup(@() close(fig));
            for code = {'M1', 'M2', 'M4'}
                N = sum([gbd.arch.parts(plainCase(code{1})).planetary.N]);
                n = zeros(1, 2);
                runs = {designCase(code{1}), plainCase(code{1})};
                for k = 1:2
                    clf(fig);
                    ax = axes(fig);
                    p = drawnBy(code{1}, ax, runs{k}.R.best);
                    n(k) = numel(findobj(ax, 'Tag', 'planet', 'Type', 'surface'));
                    held = vertcat(p.motion(strcmp({p.motion.part}, 'planet')).h);
                    tc.verifyNumElements(findobj(held, 'Type', 'surface'), n(k), code{1});
                end
                tc.verifyEqual(n(2), 2 * N, code{1});
                tc.verifyEqual(n(1), sum([gbd.arch.parts(runs{1}).planetary.N]), code{1});
            end
        end
    end
end

function res = searched(S)
% The run of S as the pinned runs are kept: the design as the search compares it.
res = gbd.run(S, 'OwnSizes', false);
res.R = rmfield(res.R, 'sized');
end

function res = resultOf(file)
% The variable res of a written script, run in its own workspace.
run(file);
end

function p = drawnBy(code, ax, L)
% The design L drawn by its architecture.
switch code
    case 'M1'
        p = gbd.viz.drawM1(ax, L);
    case 'M2'
        p = gbd.viz.drawM2(ax, L);
    otherwise
        p = gbd.viz.drawM4(ax, L);
end
end

function s = traceText(res, lang)
% The trace of a result as a reader sees it in lang, the tags removed.
ids = {res.trace.id};
s = '';
for k = 1:numel(ids)
    s = [s newline regexprep(gbd.report.entryHtml(res.trace(k), k, lang, [], 'lang', 'Steps', ids), '<[^>]*>', ' ')]; %#ok<AGROW>
end
end

function verifyNoRollers(tc, s, what)
% No sentence of s joins a planet with a roller, a rolling bearing or a bearing life.
part = regexp(regexprep(s, '&#39;', ''''), '[^\n.;]+', 'match');
hit = part(~cellfun(@isempty, regexp(part, 'makara|[Rr]oller|L_?\s*10|[Pp]lanet rulman|bearing life|rulman ömrü', 'once')) ...
    & ~cellfun(@isempty, regexp(part, '[Pp]lanet', 'once')));
tc.verifyEmpty(hit, [what ': ' strjoin(hit, ' | ')]);
end

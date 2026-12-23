classdef ShaftHubCalcTest < matlab.unittest.TestCase
    %SHAFTHUBCALCTEST The shaft-hub connections calculator: involute spline geometry by
    %   ISO 4156-1 and its load capacity, parallel keys of DIN 6885-1 form A and B, and the
    %   cylindrical press fit by the thick-walled cylinder with the ISO 286 deviations
    %   (gbd.calc.shafthub).
    %
    %   Independent checks: ISO 4156-1:2021, Annex A, examples A.4 and A.5; the relations
    %   of Springer Handbook of Mechanical Engineering, 2nd ed. (2021), 15.4, and of the
    %   ITU course note Mil-Gobek (Vedat Temiz) in their own notation; hand calculations;
    %   ISO 286-2:2010 for the deviations of Ø50 H7/s6.

    methods (Test)

        function testBasics(tc)
            S = gbd.calc.shafthub.spec();
            bad = struct('field', {'T_Nm', 'm_mm', 'z', 'dk_mm', 'DF_mm'}, ...
                'value', {[], 0, NaN, [], -1}, ...
                'set', {[], [], [], struct('joint', 'key'), struct('joint', 'press')});
            verifyCalcBasics(tc, S, @gbd.calc.shafthub.compute, bad);
        end

        function testJointsOfADesign(tc)
            % where the shafts of a design of every architecture pass their torque on: the
            % torque of the shaft at the limit load, a spline that stays within the shaft and
            % the length both parts share
            S = gbd.calc.shafthub.spec();
            kinds = struct('M0', {{'spline', 'key', 'spline'}}, ...
                'M1', {{'spline', 'key', 'spline', 'spline', 'spline', 'spline'}});
            for code = {'M0', 'M1', 'M2', 'M3', 'M4'}
                res = designCase(code{1});
                all = gbd.arch.parts(res).shafts;
                sets = gbd.calc.shafthub.designSets(res);
                tc.assertNotEmpty(sets, code{1});
                tc.verifyNumElements(unique({sets.label_tr}), numel(sets), code{1});
                for s = sets
                    what = [code{1} ' ' s.label_en];
                    v = s.values;
                    shaft = all(cellfun(@(l) startsWith(s.label_en, l), {all.label_en}));
                    tc.assertNumElements(shaft, 1, what);
                    tc.verifyEqual(v.T_Nm, shaft.T_lim, what);
                    if strcmp(v.joint, 'key')
                        tc.verifyEqual(v.dk_mm, shaft.d_o, what);
                        tc.verifyEqual(v.lk_mm, floor(v.lk_mm), what);
                    else
                        g = gbd.calc.shafthub.spline(v.m_mm, v.z, 'flat', 0);
                        tc.verifyLessThanOrEqual(g.D_ee, shaft.d_o, what);
                        tc.verifyGreaterThan(g.D_ee + v.m_mm, shaft.d_o, what);
                        tc.verifyEqual(v.dis_mm, shaft.d_i, what);
                        tc.verifyGreaterThan(v.Ls_mm, 0, what);
                        % the module: at most 2 mm, that of the crowned spline 2.5 mm, and at
                        % least 25 teeth
                        crowned = contains(s.label_en, 'Propeller shaft') && ~strcmp(code{1}, 'M0');
                        tc.verifyLessThanOrEqual(v.m_mm, 2 + 0.5 * crowned, what);
                        tc.verifyGreaterThanOrEqual(v.z, 25, what);
                    end
                    out = gbd.calc.shafthub.compute(withSet(S, s));
                    gbd.calc.validateOut(out, S);
                    tc.verifyFalse(any(strcmp({out.checks.state}, 'not_evaluated')), what);
                    if contains(s.label_en, 'Propeller shaft') && strcmp(v.joint, 'spline')
                        % both splines of the coupling, and that under a gear, hold at the limit load
                        tc.verifyFalse(any(~strcmp({out.checks.state}, 'pass')), what);
                    end
                end
                if isfield(kinds, code{1})
                    tc.verifyEqual(cellfun(@(v) v.joint, {sets.values}, 'UniformOutput', false), kinds.(code{1}), code{1});
                end
            end
            % the study: the coupling of the engine on the input shaft comes first
            sets = gbd.calc.shafthub.designSets(designCase('M1'));
            verifySays(tc, sets(1).label_en, {'coupling'});
            verifySays(tc, sets(end).label_en, {'carrier'});
        end

        function testThreeStates(tc)
            % the flank pressure of the spline against R_e/S_min
            S = gbd.calc.shafthub.spec();
            in = gbd.calc.defaults(S);
            tc.verifyEqual(checkOf(gbd.calc.shafthub.compute(in), 'spline_pressure').state, 'pass');
            heavy = in;
            heavy.T_Nm = 20000;
            tc.verifyEqual(checkOf(gbd.calc.shafthub.compute(heavy), 'spline_pressure').state, 'finding');
            missing = in;
            missing.m_mm = [];
            c = checkOf(gbd.calc.shafthub.compute(missing), 'spline_pressure');
            tc.verifyEqual(c.state, 'not_evaluated');
            d = S.inputs(strcmp({S.inputs.id}, 'm_mm'));
            tc.verifySubstring(c.reason_tr, d.label_tr);
            tc.verifySubstring(c.reason_en, d.label_en);
        end

        function testWarningsPointToTheirFields(tc)
            S = gbd.calc.shafthub.spec();
            base = gbd.calc.defaults(S);
            key = base;
            key.joint = 'key';
            press = base;
            press.joint = 'press';

            % a shaft beyond the key table (over 6 up to 500 mm)
            in = key;
            in.dk_mm = 600;
            out = gbd.calc.shafthub.compute(in);
            w = theWarning(tc, out, 'dk_mm', 'shafthub_key_range', 'warning');
            directed(tc, w, 'azalt', 'Reduce', 500);
            tc.verifyEqual(checkOf(out, 'key_hub').state, 'not_evaluated');

            % a form A key no longer than its width (d 40 mm: b 12 mm)
            in = key;
            in.lk_mm = 10;
            out = gbd.calc.shafthub.compute(in);
            w = theWarning(tc, out, 'lk_mm', 'shafthub_key_length', 'error');
            directed(tc, w, 'artır', 'Raise', 12);
            tc.verifyEqual(checkOf(out, 'key_shear').state, 'not_evaluated');
            tc.verifyNotEqual(out.headline.state, 'pass');

            % no interference left: es 10, ei 0 µm on an H7 hole (ES 25 µm); the shaft's
            % lower deviation must exceed ES + 0,4 (Rz_A + Rz_I) = 28,2 µm
            in = press;
            in.es_um = 10;
            in.ei_um = 0;
            out = gbd.calc.shafthub.compute(in);
            w = theWarning(tc, out, 'es_um', 'shafthub_no_interference', 'warning');
            directed(tc, w, 'daha sıkı', 'tighter', 29);
            tc.verifyEqual(checkOf(out, 'press_interference').state, 'finding');
            % a fit without grip has no margin: the headline is 0, never negative
            tc.verifyLessThan(rowValue(out, 'T_min'), 0);
            tc.verifyEqual(checkOf(out, 'press_slip').value, 0, 'friction carries nothing, no negative torque');
            tc.verifyEqual(out.headline.value, 0);
            tc.verifyEqual(out.headline.state, 'finding');
            verifySays(tc, {out.summary_tr, out.summary_en}, {struct('tr', 'sıkılık', 'en', 'interference'), ...
                rowValue(out, 'Uw_min')});

            % the press fit slips: the hub length that carries S_slip T at the same
            % joint pressure, L_F S_slip T / T_min, rounded up
            in = press;
            in.T_Nm = 2000;
            out = gbd.calc.shafthub.compute(in);
            w = theWarning(tc, out, 'LF_mm', 'shafthub_slip', 'warning');
            need = 40 * 1.5 * 2000 / rowValue(out, 'T_min');
            directed(tc, w, 'artır', 'Raise', gbd.calc.shared.roundBound(need, 'up'));
            tc.verifyEqual(checkOf(out, 'press_slip').state, 'finding');
            in.LF_mm = gbd.calc.shared.roundBound(need, 'up');
            tc.verifyEqual(checkOf(gbd.calc.shafthub.compute(in), 'press_slip').state, 'pass', 'the advice holds');

            % the hub yields: 0,28 mm of interference on Ø50 with a 100 mm hub. On a solid shaft
            % of the same steel the stress is U_w E/D_F, however thick the hub is: 2 p/(1 - Q²)
            % with p = U_w E (1 - Q²)/(2 D_F). The advice is a class with less interference
            in = press;
            in.es_um = 300;
            in.ei_um = 280;
            out = gbd.calc.shafthub.compute(in);
            w = theWarning(tc, out, 'fit_shaft', 'shafthub_hub_stress', 'warning');
            directed(tc, w, 'yetmez', 'not enough', []);
            verifySays(tc, {w.msg_tr, w.msg_en}, {rowValue(out, 'sigma_hub'), 1100, 'MPa'});
            tc.verifyEqual(checkOf(out, 'press_hub_stress').state, 'finding');
            tc.verifyEqual(rowValue(out, 'sigma_hub'), rowValue(out, 'Uw_max') * 205000 / 50, 'RelTol', 1e-12);
            % on a hollow shaft, which gives, a thicker hub helps: the least whole millimetre
            % that is enough
            in.es_um = 345;
            in.ei_um = 325;
            in.DIi_mm = 30;
            in.DAa_mm = 60;
            w = theWarning(tc, gbd.calc.shafthub.compute(in), 'DAa_mm', 'shafthub_hub_stress', 'warning');
            da = 61;
            while strcmp(checkOf(gbd.calc.shafthub.compute(setField(in, 'DAa_mm', da)), 'press_hub_stress').state, 'finding')
                da = da + 1;
            end
            directed(tc, w, 'artır', 'Raise', da);

            % the spline flanks overloaded: the length that brings p to p_all, here the
            % book's 120 MPa (below R_e/S_min = 733,3 MPa)
            in = base;
            in.T_Nm = 20000;
            out = gbd.calc.shafthub.compute(in);
            w = theWarning(tc, out, 'Ls_mm', 'shafthub_spline_pressure', 'warning');
            need = 30 * rowValue(out, 'p') / 120;
            directed(tc, w, 'artır', 'Raise', gbd.calc.shared.roundBound(need, 'up'));
            % a torque no length of the field carries: the advice says so
            in.T_Nm = 1e6;
            w = theWarning(tc, gbd.calc.shafthub.compute(in), 'Ls_mm', 'shafthub_spline_pressure', 'warning');
            directed(tc, w, 'yetmez', 'not enough', 1000);

            % a joint diameter beyond the ISO 286 module (0 < D <= 500 mm)
            in = press;
            in.DF_mm = 600;
            out = gbd.calc.shafthub.compute(in);
            w = theWarning(tc, out, 'es_um', 'shafthub_fit_not_computed', 'warning');
            tc.verifySubstring(w.action_en, 'ISO 286-2');
        end

        function testNumbersFollowTheLanguage(tc)
            S = gbd.calc.shafthub.spec();
            out = gbd.calc.shafthub.compute(gbd.calc.defaults(S));
            tc.verifySubstring(out.summary_tr, gbd.ui.fmtShort(rowValue(out, 'p'), 'tr', 120));
            tc.verifySubstring(out.summary_en, gbd.ui.fmtShort(rowValue(out, 'p'), 'en', 120));
        end

        function testTheSummarySaysWhatIsNotEnough(tc)
            % carries or not, the joint by its name, the value nearest to its limit with it
            S = gbd.calc.shafthub.spec();
            base = gbd.calc.defaults(S);
            said = @(out) {out.summary_tr, out.summary_en};
            for c = {'spline', 'kamalı mil', 'spline'; 'key', 'kama', 'key'; 'press', 'sıkı geçme', 'interference fit'}'
                in = setField(base, 'joint', c{1});
                verifySays(tc, said(gbd.calc.shafthub.compute(setField(in, 'T_Nm', 100))), ...
                    {struct('tr', c{2}, 'en', c{3}), struct('tr', 'taşır', 'en', 'carries this torque')}, c{1});
                verifySays(tc, said(gbd.calc.shafthub.compute(setField(in, 'T_Nm', 50000))), ...
                    {struct('tr', c{2}, 'en', c{3}), struct('tr', 'taşımaz', 'en', 'does not carry')}, c{1});
            end
            % friction carries the torque, but the hub yields
            in = setField(setField(setField(base, 'joint', 'press'), 'fit_shaft', 'x6'), 'Re_MPa', 250);
            out = gbd.calc.shafthub.compute(in);
            tc.verifyEqual(checkOf(out, 'press_slip').state, 'pass');
            verifySays(tc, said(out), {struct('tr', 'akar', 'en', 'yields'), 250, rowValue(out, 'sigma_hub')});
        end

        function testEveryInputSaysWhatItIs(tc)
            S = gbd.calc.shafthub.spec();
            for d = S.inputs
                tc.verifyNotEmpty(gbd.calc.helpText('calc.shafthub', d, 'tr'), d.id);
                tc.verifyNotEmpty(gbd.calc.helpText('calc.shafthub', d, 'en'), d.id);
            end
        end

        function testCoverage(tc)
            C = gbd.calc.shafthub.spec().coverage;
            tc.verifyEqual({C.state}, {'supported', 'partial', 'partial', 'supported', ...
                'unsupported', 'supported', 'unsupported', 'supported'});
            tc.verifySubstring(C(1).item_en, 'ISO 4156-1');
            tc.verifySubstring(C(3).item_en, 'DIN 5466');
            tc.verifySubstring(C(4).item_tr, 'DIN 6885-1');
            tc.verifySubstring(C(5).item_en, 'DIN 6892');
            tc.verifySubstring(C(7).item_en, 'centrifugal');
            tc.verifySubstring(C(8).item_tr, 'ISO 286');
        end

        function testIso4156AnnexExamples(tc)
            % ISO 4156-1:2021, Annex A.4 (EXT 25z x 1m x 30P x 4h, PDF p. 50-51): flat root
            g = gbd.calc.shafthub.spline(1, 25, 'flat', 0);
            tc.verifyEqual(g.D, 25, 'AbsTol', 1e-12);
            tc.verifyEqual(g.D_b, 21.6506, 'AbsTol', 1e-4);
            tc.verifyEqual(g.D_ee, 26, 'AbsTol', 1e-12);
            tc.verifyEqual(g.D_ii, 24, 'AbsTol', 1e-12);
            tc.verifyEqual(g.D_ie, 23.5, 'AbsTol', 1e-12);
            tc.verifyEqual(g.S, 1.5708, 'AbsTol', 1e-4);
            tc.verifyEqual(g.S, 1.571, 'AbsTol', 1e-3);          % as the document writes it
            tc.verifyEqual(g.D_Fe, 23.8906, 'AbsTol', 1e-4);
            tc.verifyEqual(g.D_Fe, 23.89, 'AbsTol', 1e-2);       % as the document writes it
            tc.verifyEqual(g.h_w, 1, 'AbsTol', 1e-12);
            % Annex A.5 (EXT 25z x 1m x 30R x 6e, PDF p. 53-54): fillet root, es_v 0,040
            g = gbd.calc.shafthub.spline(1, 25, 'fillet', 0.040);
            tc.verifyEqual(g.D_ie, 23.1307, 'AbsTol', 1e-4);
            tc.verifyEqual(g.D_ie, 23.13, 'AbsTol', 1e-2);
        end

        function testToothShearRelationIsTheAppsOwn(tc)
            % the tooth shear relation tau_t = F_t/(z K_phi L S) is the app's own: the
            % standard gives only S (ISO 4156-1:2021, A.4), and the method says so in
            % both languages
            out = gbd.calc.shafthub.compute(gbd.calc.defaults(gbd.calc.shafthub.spec()));
            tc.verifySubstring(methodOf(out, 'tau_tooth'), "the app's own relation");
            tc.verifySubstring(methodOf(out, 'tau_tooth'), 'ISO 4156-1:2021, A.4');
            r = out.rows(strcmp({out.rows.id}, 'tau_tooth'));
            tc.verifySubstring(r.method_tr, 'uygulamanın kendi bağıntısı');
        end

        function testSplineHandCase(tc)
            % the relations by hand with the defaults: T 500 N m, m 2, z 20, L 30 mm,
            % K_phi 0,75, solid shaft. F_t = 2000 T/(m z) = 25000 N;
            % p = F_t/(z m L K_phi) = 27,7777778 MPa; tau = F_t/(z K_phi L pi m/2) = 25000/(450 pi)
            % = 17,6838825658 MPa (17,6838826 to nine digits);
            % D_ie = 2 (20 - 1,5) = 37 mm; tau_shaft = 16e3 T/(pi D_ie^3) = 50,2730162 MPa
            S = gbd.calc.shafthub.spec();
            out = gbd.calc.shafthub.compute(gbd.calc.defaults(S));
            tc.verifyEqual(rowValue(out, 'p'), 27.7777778, 'RelTol', 1e-9);
            tc.verifyEqual(rowValue(out, 'tau_tooth'), 17.6838825658, 'RelTol', 1e-9);
            tc.verifyEqual(rowValue(out, 'D_ie'), 37, 'RelTol', 1e-9);
            tc.verifyEqual(rowValue(out, 'tau_shaft'), 50.2730162, 'RelTol', 1e-9);
            % every check passes: p_all = min(120, R_e/S_min = 733,3) = 120 MPa
            tc.verifyEqual({out.checks.id}, {'spline_pressure', 'spline_tooth_shear', 'spline_shaft_shear'});
            tc.verifyTrue(all(strcmp({out.checks.state}, 'pass')));
            tc.verifyEqual(checkOf(out, 'spline_pressure').limit, 120, 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'p_all'), 120, 'RelTol', 1e-12);
            tc.verifyEqual(checkOf(out, 'spline_tooth_shear').limit, 1100 / (sqrt(3) * 1.5), 'RelTol', 1e-12);
            % the headline: the smallest ratio of limit to value, the flank pressure's
            % 120/27,7777778 = 4,32 (the shaft torsion's is 8,42)
            tc.verifyEqual(out.headline.value, 120 / 27.7777778, 'RelTol', 1e-8);
            tc.verifyEqual(out.headline.state, 'pass');
            % a hollow shaft: D_ie^4 - d_i^4
            in = gbd.calc.defaults(S);
            in.dis_mm = 20;
            out = gbd.calc.shafthub.compute(in);
            tc.verifyEqual(rowValue(out, 'tau_shaft'), 16e3 * 500 * 37 / (pi * (37^4 - 20^4)), 'RelTol', 1e-12);
        end

        function testTheHubRoundASpline(tc)
            % the defaults with a hub of 60 mm by hand: T 500 N m, m 2, z 20, L 30 mm. D_ei = 2 x 21.5
            % = 43 mm; F_t tan 30 = 14433.7567 N over pi x 40 x 30 mm^2 gives p_r = 3.82867288 MPa;
            % sigma_h = p_r (3600 + 1849)/(3600 - 1849) = 11.9145851; sigma_b = 4000 x 500/(1600 x 30 x 1.5)
            % = 27.7777778; tau_h = 16000 x 500 x 60/(pi (60^4 - 43^4)) = 16.0135791 MPa
            S = gbd.calc.shafthub.spec();
            in = setField(gbd.calc.defaults(S), 'Dh_mm', 60);
            out = gbd.calc.shafthub.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual(cellfun(@(id) rowValue(out, id), {'D_ei', 'p_r', 'sigma_h', 'sigma_b', 'sigma_t', 'tau_h'}), ...
                [43, 3.8286728849, 11.9145851226, 27.7777777778, 39.6923629004, 16.0135791496], 'RelTol', 1e-9);
            tc.verifyEqual({out.checks.id}, {'spline_pressure', 'spline_tooth_shear', 'spline_shaft_shear', ...
                'spline_hub_tension', 'spline_hub_shear'});
            tc.verifyEqual([out.checks(4:5).limit], [310, 310 / sqrt(3)], 'RelTol', 1e-12);
            tc.verifyTrue(all(strcmp({out.checks.state}, 'pass')));
            % at 1500 N m a hub of 46 mm twists too much; 49 mm is the least that holds
            in.T_Nm = 1500;
            out = gbd.calc.shafthub.compute(setField(in, 'Dh_mm', 46));
            w = theWarning(tc, out, 'Dh_mm', 'shafthub_spline_hub_shear', 'warning');
            directed(tc, w, 'artır', 'Raise', 49);
            out = gbd.calc.shafthub.compute(setField(in, 'Dh_mm', 49));
            tc.verifyEqual({out.checks(4:5).state}, {'pass', 'pass'});
            % a short spline of 8 mm: no diameter brings the tension down, only more length does
            out = gbd.calc.shafthub.compute(setField(setField(in, 'Ls_mm', 8), 'Dh_mm', 60));
            theWarning(tc, out, 'Ls_mm', 'shafthub_spline_hub_tension', 'warning');
            % a hub that ends inside its own teeth
            out = gbd.calc.shafthub.compute(setField(in, 'Dh_mm', 42));
            theWarning(tc, out, 'Dh_mm', 'shafthub_hub_bore', 'warning');
            tc.verifyTrue(all(strcmp({out.checks.state}, 'not_evaluated')));
        end

        function testKeyTableAndHandCase(tc)
            % DIN 6885-1 form A dimensions from a public table page
            K = gbd.calc.shafthub.keys();
            tc.verifyEqual(K.Properties.VariableNames, ...
                {'d_lo', 'd_hi', 'b', 'h', 't1', 't2', 'source_url', 'read_date'});
            row = K(K.d_lo < 40 & K.d_hi >= 40, :);
            tc.verifyEqual([row.b, row.h, row.t1, row.t2], [12 8 5.0 3.3]);
            row = K(K.d_lo < 22 & K.d_hi >= 22, :);
            tc.verifyEqual([row.b, row.h, row.t1, row.t2], [6 6 3.5 2.8]);
            tc.verifyEqual([K.d_lo(1), K.d_hi(end)], [6 500]);
            tc.verifyEqual(K.d_lo(2:end), K.d_hi(1:end - 1), 'The rows follow each other.');
            tc.verifyTrue(all(startsWith(K.source_url, 'https://')));
            tc.verifyTrue(all(~cellfun(@isempty, regexp(cellstr(K.read_date), '^\d{4}-\d{2}-\d{2}$', 'once'))));
            % by hand: T 300 N m, d 40, l 50, form A: l_tr = 50 - 12 = 38 mm;
            % p_hub = 2000 T/(d (h - t1) l_tr) = 131,578947, p_shaft = 2000 T/(d t1 l_tr) = 78,9473684,
            % tau = 2000 T/(d b l_tr) = 32,8947368 MPa
            r = gbd.calc.shafthub.keyJoint(300, 40, 50, 'A', K);
            tc.verifyEqual(r.l_tr, 38, 'RelTol', 1e-12);
            tc.verifyEqual(r.p_hub, 131.578947, 'RelTol', 1e-8);
            tc.verifyEqual(r.p_shaft, 78.9473684, 'RelTol', 1e-8);
            tc.verifyEqual(r.tau, 32.8947368, 'RelTol', 1e-8);
            % form B: the whole length carries
            r = gbd.calc.shafthub.keyJoint(300, 40, 50, 'B', K);
            tc.verifyEqual(r.l_tr, 50, 'RelTol', 1e-12);
            % no row: d beyond the table
            r = gbd.calc.shafthub.keyJoint(300, 600, 50, 'A', K);
            tc.verifyFalse(r.found);
            tc.verifyTrue(isnan(r.p_hub));
        end

        function testPressFitHandCase(tc)
            % the relations by hand, the deviations given as numbers: D_F 50, D_Aa 100,
            % solid shaft, E 210000 MPa, nu 0,3, hole +25/0, shaft +59/+43 µm (Ø50 H7/s6,
            % ISO 286-2:2010, Tables 6 and 28), Rz 4 + 4 µm, s 0,8, mu 0,15, L_F 40 mm.
            % Q_A = 0,5: D_F [(1/E)(1,25/0,75 + 0,3) + (1/E)(1 - 0,3)] = 1/1575 mm/MPa, so
            % p = 1575 U_w; T = mu p pi D_F^2 L_F/2; sigma_hub = 2 p_max/(1 - 0,25);
            % T_joint = 20 + (0,059 + 0,05)/(11e-6 50)
            p = pressInput(25, 0, 59, 43, 4, 0.8);
            r = gbd.calc.shafthub.pressFit(p);
            tc.verifyEqual(r.U_max, 0.059, 'AbsTol', 1e-12);
            tc.verifyEqual(r.U_min, 0.018, 'AbsTol', 1e-12);
            tc.verifyEqual(r.dU, 0.0064, 'AbsTol', 1e-12);
            tc.verifyEqual(r.Uw_min, 0.0116, 'AbsTol', 1e-12);
            tc.verifyEqual(r.Uw_max, 0.0526, 'AbsTol', 1e-12);
            tc.verifyEqual(r.p_min, 18.27, 'AbsTol', 1e-9);
            tc.verifyEqual(r.p_max, 82.845, 'AbsTol', 1e-9);
            tc.verifyEqual(r.T_min, 430.476733, 'AbsTol', 1e-6);
            tc.verifyEqual(r.T_min, 0.15 * 18.27 * pi * 50^2 * 40 / 2000, 'RelTol', 1e-12);
            tc.verifyEqual(r.sigma_hub, 220.92, 'AbsTol', 1e-9);
            tc.verifyEqual(r.sigma_shaft, 82.845, 'AbsTol', 1e-9);
            tc.verifyEqual(r.T_joint, 218.181818, 'AbsTol', 1e-6);
            % second case: U_w 0,04 mm (hole 0/0, shaft +40/+40, Rz 0)
            r = gbd.calc.shafthub.pressFit(pressInput(0, 0, 40, 40, 0, 0.8));
            tc.verifyEqual([r.p_min, r.p_max], [63.0, 63.0], 'AbsTol', 1e-9);
            tc.verifyEqual(r.T_max, 1484.40253, 'AbsTol', 1e-5);
            tc.verifyEqual(r.sigma_hub, 168.0, 'AbsTol', 1e-9);
            % a hollow shaft: sigma = 2 p/(1 - Q_I^2)
            p = pressInput(25, 0, 59, 43, 4, 0.8);
            p.DIi_mm = 25;
            r = gbd.calc.shafthub.pressFit(p);
            tc.verifyEqual(r.sigma_shaft, 2 * r.p_max / (1 - 0.25), 'RelTol', 1e-12);
        end

        function testPressFitTakesIso286Deviations(tc)
            % Ø50 H7/s6, the four deviations left empty: ES 25, EI 0, es 59, ei 43 µm
            % (gbd.std.iso286.limits; ISO 286-2:2010, Tables 6 and 28)
            S = gbd.calc.shafthub.spec();
            in = gbd.calc.defaults(S);
            in.joint = 'press';
            tc.verifyEqual({in.fit_hole, in.fit_shaft}, {'H7', 's6'});
            tc.verifyEmpty([in.ES_um, in.EI_um, in.es_um, in.ei_um]);
            out = gbd.calc.shafthub.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual([rowValue(out, 'ES_hole'), rowValue(out, 'EI_hole'), ...
                rowValue(out, 'es_shaft'), rowValue(out, 'ei_shaft')], [25 0 59 43], 'AbsTol', 1e-9);
            tc.verifyEqual(rowValue(out, 'U_max'), 0.059, 'AbsTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'U_min'), 0.018, 'AbsTol', 1e-12);
            for id = {'ES_hole', 'EI_hole', 'es_shaft', 'ei_shaft'}
                tc.verifySubstring(sourceOf(out, id{1}), 'ISO 286');
            end
            % entered values replace those of the class
            in.es_um = 86;
            in.ei_um = 70;
            out = gbd.calc.shafthub.compute(in);
            tc.verifyEqual(rowValue(out, 'U_max'), 0.086, 'AbsTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'U_min'), 0.045, 'AbsTol', 1e-12);
            % an entered value: its method says so, its source names the standard
            for id = {'es_shaft', 'ei_shaft'}
                r = out.rows(strcmp({out.rows.id}, id{1}));
                tc.verifyEqual(r.source, 'ISO 286-1:2010', id{1});
                tc.verifySubstring(r.method_en, 'The value entered', id{1});
                tc.verifySubstring(r.method_tr, 'Girilen değer', id{1});
            end
            tc.verifySubstring(sourceOf(out, 'ES_hole'), 'ISO 286');
            % beyond the module: no deviation, no press check passes
            in = gbd.calc.defaults(S);
            in.joint = 'press';
            in.DF_mm = 600;
            in.DAa_mm = 1200;
            out = gbd.calc.shafthub.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyNotEmpty(warningsOn(out, 'es_um'));
            tc.verifyEqual({warningsOn(out, 'es_um').code}, {'shafthub_fit_not_computed'});
            press = out.checks(startsWith({out.checks.id}, 'press_'));
            tc.verifyEqual(numel(press), 4);
            tc.verifyTrue(all(strcmp({press.state}, 'not_evaluated')));
            % with the four deviations entered the module is not needed
            in.ES_um = 46;
            in.EI_um = 0;
            in.es_um = 200;
            in.ei_um = 150;
            out = gbd.calc.shafthub.compute(in);
            tc.verifyEmpty(warningsOn(out, 'es_um'));
            tc.verifyEqual(rowValue(out, 'U_min'), 0.104, 'AbsTol', 1e-12);
        end

        function testTextbookExamples(tc)
            % Neither Springer Handbook of Mechanical Engineering (2021), 15.4 (book p.
            % 551-561), nor the course note Mil-Gobek has a solved example of a spline, a
            % parallel key or a press fit. In their place the calculator is checked against
            % the relations of both, written in their own notation and arrangement, at
            % inputs other than the hand cases.
            S = gbd.calc.shafthub.spec();

            % the defaults are the book's coefficients: K_phi 0,75 for involute splines
            % (15.86, p. 555; the note, p. 109, the same), smoothing 0,4 (Rz_A + Rz_I)
            % (15.100, p. 559; the note's 2 (0,4 Rz + 0,4 Rz) of p. 53 is twice it), joining
            % clearance S_e/D_F = 1e-3 (p. 560; the note's d/1000 of p. 39), alpha_A of
            % steel 11e-6 1/K (Table 15.43)
            in = gbd.calc.defaults(S);
            tc.verifyEqual([in.Kphi, in.smooth, in.clear_rel, in.alphaA], [0.75, 0.4, 1e-3, 11e-6]);

            % spline, (15.86): p = 2 T/(d_m h l_t i phi), with the note's (p. 109)
            % r_m = (d2 + d3)/4 and h = (d3 - d2)/2 from the tip diameters of the hub (d2 =
            % D_ii) and the shaft (d3 = D_ee): m 3, z 24, L 40 mm, T 1200 N m
            in.m_mm = 3;
            in.z = 24;
            in.Ls_mm = 40;
            in.T_Nm = 1200;
            out = gbd.calc.shafthub.compute(in);
            g = gbd.calc.shafthub.spline(3, 24, 'flat', 0);
            dm = (g.D_ii + g.D_ee) / 2;
            h = (g.D_ee - g.D_ii) / 2;
            tc.verifyEqual(rowValue(out, 'p'), 2 * 1200e3 / (dm * h * 40 * 24 * 0.75), 'RelTol', 1e-12);

            % parallel key, (15.84) and (15.85) with l_t = l - b for form A (p. 553), one key
            % (phi 1), and the note's shear of p. 100: d 60 mm (b 18, h 11, t1 7), l 70 mm,
            % T 900 N m
            in = gbd.calc.defaults(S);
            in.joint = 'key';
            in.dk_mm = 60;
            in.lk_mm = 70;
            in.T_Nm = 900;
            out = gbd.calc.shafthub.compute(in);
            lt = 70 - 18;
            tc.verifyEqual(rowValue(out, 'p_hub'), 2 * 900e3 / (60 * (11 - 7) * lt), 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'p_shaft'), 2 * 900e3 / (60 * 7 * lt), 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'tau_key'), 2 * 900e3 / (60 * 18 * lt), 'RelTol', 1e-12);

            % press fit, (15.98) to (15.101): the adhesion Z = U - dU = p D_F K/E_A with
            % K = (E_A/E_I)((1 + Q_I^2)/(1 - Q_I^2) - nu_I) + (1 + Q_A^2)/(1 - Q_A^2) + nu_A;
            % torque (15.91) at S_r 1; joining temperature (15.104) with the shaft at room
            % temperature. A hollow shaft of another steel: D_F 60, D_Aa 120, D_Ii 20,
            % L_F 50, E_A 210000, E_I 200000, nu 0,3 and 0,28, H7/u6 entered as numbers
            in = gbd.calc.defaults(S);
            in.joint = 'press';
            in.DF_mm = 60;
            in.DAa_mm = 120;
            in.DIi_mm = 20;
            in.LF_mm = 50;
            in.EA_MPa = 210000;
            in.EI_MPa = 200000;
            in.nuI = 0.28;
            in.ES_um = 30;
            in.EI_um = 0;
            in.es_um = 106;
            in.ei_um = 87;
            in.T_Nm = 1000;
            out = gbd.calc.shafthub.compute(in);
            QA = 60 / 120;
            QI = 20 / 60;
            K = (210000 / 200000) * ((1 + QI^2) / (1 - QI^2) - 0.28) + (1 + QA^2) / (1 - QA^2) + 0.3;
            dU = 0.4 * (4 + 4) / 1000;
            pmin = ((87 - 30) / 1000 - dU) * 210000 / (60 * K);
            pmax = ((106 - 0) / 1000 - dU) * 210000 / (60 * K);
            tc.verifyEqual(rowValue(out, 'p_min'), pmin, 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'p_max'), pmax, 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'T_min'), in.mu * pi * 60^2 * 50 * pmin / 2 / 1000, 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'T_joint'), 20 + (0.106 + 1e-3 * 60) / (11e-6 * 60), 'RelTol', 1e-12);
            % the note's stresses (p. 46-47): 2 p/(1 - Q^2) at the hub bore and in the
            % hollow shaft
            tc.verifyEqual(rowValue(out, 'sigma_hub'), 2 * pmax / (1 - QA^2), 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'sigma_shaft'), 2 * pmax / (1 - QI^2), 'RelTol', 1e-12);

            % the note's popular case (p. 52): solid shaft, one material, dd = 2 p d/(E (1 - Q_G^2))
            r = gbd.calc.shafthub.pressFit(pressInput(25, 0, 59, 43, 4, 0.4));
            tc.verifyEqual(r.p_min, r.Uw_min * 210000 * (1 - 0.5^2) / (2 * 50), 'RelTol', 1e-12);
        end

        function testOnlyTheChosenJointIsChecked(tc)
            S = gbd.calc.shafthub.spec();
            in = gbd.calc.defaults(S);
            in.joint = 'key';
            in.m_mm = [];
            out = gbd.calc.shafthub.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEmpty(warningsOn(out, 'm_mm'));
            ids = {out.checks.id};
            tc.verifyEqual(ids, {'key_hub', 'key_shaft', 'key_shear'});
            % the default key carries 219 MPa in the hub against the book's 120 MPa
            tc.verifyEqual(out.headline.state, 'finding');
            in = gbd.calc.defaults(S);
            in.DF_mm = [];
            out = gbd.calc.shafthub.compute(in);
            tc.verifyEmpty(warningsOn(out, 'DF_mm'));
            tc.verifyFalse(any(startsWith({out.checks.id}, {'press_', 'key_'})));
            % an unknown joint: every check not evaluated, a warning on the choice
            in.joint = 'weld';
            out = gbd.calc.shafthub.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyNotEmpty(warningsOn(out, 'joint'));
            tc.verifyTrue(all(strcmp({out.checks.state}, 'not_evaluated')));
            tc.verifyEqual(out.headline.state, 'not_evaluated');
        end

        function testKeyAllowablesFollowTheBook(tc)
            % the default key: T 500 N m, d 40, l 50, form A, 12 x 8 x 5: l_tr = 38 mm,
            % p_hub = 2000 T/(d (h - t1) l_tr) = 219,298 MPa, p_shaft = 131,579 MPa,
            % tau = 2000 T/(d b l_tr) = 54,825 MPa
            S = gbd.calc.shafthub.spec();
            in = gbd.calc.defaults(S);
            in.joint = 'key';
            tc.verifyEqual([in.pall_MPa, in.Rmk_MPa], [120 500]);
            out = gbd.calc.shafthub.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual(rowValue(out, 'p_hub'), 1e6 / (40 * 3 * 38), 'RelTol', 1e-12);
            % Springer (2021), Table 15.35, steel hub, one-way torque, light shocks: 120 MPa,
            % below R_e/S_min = 733,3 MPa, so it governs
            c = checkOf(out, 'key_hub');
            tc.verifyEqual(c.limit, 120);
            tc.verifyEqual(c.state, 'finding');
            tc.verifyEqual(checkOf(out, 'key_shaft').limit, 120);
            tc.verifyEqual(checkOf(out, 'key_shaft').state, 'finding');
            tc.verifySubstring(sourceOf(out, 'p_all'), 'Table 15.35');
            verifySays(tc, methodOf(out, 'p_all'), {'pressure', 'input'});
            % the key shears against its own steel: 0,6 R_m,k/(sqrt(3) S_min) = 115,47 MPa
            c = checkOf(out, 'key_shear');
            tc.verifyEqual(c.limit, 0.6 * 500 / (sqrt(3) * 1.5), 'RelTol', 1e-12);
            tc.verifyEqual(c.state, 'pass');
            verifySays(tc, methodOf(out, 'tau_all_key'), {'assumption of the app', 500, 600});
            tc.verifySubstring(sourceOf(out, 'tau_all_key'), 'Mil-Göbek');
            tc.verifyEqual(out.headline.state, 'finding');
            tc.verifyEqual(out.headline.value, 120 / (1e6 / (40 * 3 * 38)), 'RelTol', 1e-12);
            % a cited higher allowed pressure, 250 MPa: now the key steel's own bearing
            % limit governs the flanks, 0,6 R_m,k/S_min = 0,6 500/1,5 = 200 MPa, and the
            % hub flank at 219 MPa stays a finding
            in.pall_MPa = 250;
            out = gbd.calc.shafthub.compute(in);
            c = checkOf(out, 'key_hub');
            tc.verifyEqual(c.limit, 0.6 * 500 / 1.5, 'RelTol', 1e-12);
            tc.verifyEqual(c.state, 'finding');
            tc.verifyEqual(checkOf(out, 'key_shaft').limit, 0.6 * 500 / 1.5, 'RelTol', 1e-12);
            tc.verifyEqual(checkOf(out, 'key_shaft').state, 'pass');
            verifySays(tc, methodOf(out, 'p_all'), {'crushing', 'steel'});
            verifySays(tc, methodOf(out, 'p_all'), {'assumption of the app'});
            % the note's upper key steel, R_m,k 600 MPa: 240 MPa, and the key passes
            in.Rmk_MPa = 600;
            out = gbd.calc.shafthub.compute(in);
            tc.verifyEqual(checkOf(out, 'key_hub').limit, 0.6 * 600 / 1.5, 'RelTol', 1e-12);
            tc.verifyTrue(all(strcmp({out.checks.state}, 'pass')));
            tc.verifyEqual(out.headline.state, 'pass');
            % a strong key steel and a high allowed pressure: R_e/S_min governs, and the
            % row says so
            in.pall_MPa = 1000;
            in.Rmk_MPa = 2000;
            out = gbd.calc.shafthub.compute(in);
            tc.verifyEqual(checkOf(out, 'key_hub').limit, 1100 / 1.5, 'RelTol', 1e-12);
            verifySays(tc, methodOf(out, 'p_all'), {'yield', 'Re/Smin'});
            % a weaker key steel lowers both the flank and the shear limit
            in.Rmk_MPa = 200;
            out = gbd.calc.shafthub.compute(in);
            tc.verifyEqual(checkOf(out, 'key_shear').limit, 0.6 * 200 / (sqrt(3) * 1.5), 'RelTol', 1e-12);
            tc.verifyEqual(checkOf(out, 'key_hub').limit, 0.6 * 200 / 1.5, 'RelTol', 1e-12);
            % the spline keeps min(p_all, R_e/S_min): the key steel does not enter
            in = gbd.calc.defaults(S);
            in.pall_MPa = 1000;
            in.Rmk_MPa = 100;
            out = gbd.calc.shafthub.compute(in);
            tc.verifyEqual(checkOf(out, 'spline_pressure').limit, 1100 / 1.5, 'RelTol', 1e-12);
        end

        function testTeethMustBeWhole(tc)
            S = gbd.calc.shafthub.spec();
            in = gbd.calc.defaults(S);
            in.z = 20.5;
            out = gbd.calc.shafthub.compute(in);
            gbd.calc.validateOut(out, S);
            w = theWarning(tc, out, 'z', 'calc_input_integer', 'error');
            directed(tc, w, 'tam sayı', 'whole number', 21);
            tc.verifyTrue(all(strcmp({out.checks.state}, 'not_evaluated')));
            tc.verifySubstring(checkOf(out, 'spline_pressure').reason_en, 'Number of teeth');
            tc.verifyEqual(out.headline.state, 'not_evaluated');
            % a whole number written as a decimal is a whole number
            in.z = 20.0;
            tc.verifyEmpty(warningsOn(gbd.calc.shafthub.compute(in), 'z'));
        end

        function testDrawings(tc)
            % the press fit draws the stresses across the hub wall, the others the
            % pressures against their limit
            S = gbd.calc.shafthub.spec();
            f = figure('Visible', 'off');
            tc.addTeardown(@() close(f));
            titles = struct('spline', {{'Basınç ve gerilmeler', 'Pressure and stresses'}}, ...
                'key', {{'Basınç ve gerilmeler', 'Pressure and stresses'}}, ...
                'press', {{'Göbekteki gerilmeler', 'Stresses in the hub'}});
            for kind = {'spline', 'key', 'press'}
                in = gbd.calc.defaults(S);
                in.joint = kind{1};
                out = gbd.calc.shafthub.compute(in);
                tc.verifyNumElements(out.figures, 1, kind{1});
                langs = {'tr', 'en'};
                for j = 1:2
                    clf(f);
                    ax = axes(f); %#ok<LAXES> a fresh axes for each language
                    tc.verifyEqual(out.figures{1}(ax, langs{j}), titles.(kind{1}){j});
                end
            end
        end
    end
end

function p = pressInput(ES, EI, es, ei, Rz, s)
% The press-fit data of the hand cases: Ø50 in a Ø100 hub, solid steel shaft, L_F 40,
% mu 0,15, the deviations [µm] and the roughness Rz [µm] of both surfaces as given.
p = struct('DF_mm', 50, 'DAa_mm', 100, 'DIi_mm', 0, 'LF_mm', 40, 'ES_um', ES, 'EI_um', EI, ...
    'es_um', es, 'ei_um', ei, 'RzA_um', Rz, 'RzI_um', Rz, 'smooth', s, 'EA_MPa', 210000, ...
    'EI_MPa', 210000, 'nuA', 0.3, 'nuI', 0.3, 'mu', 0.15, 'alphaA', 11e-6, 'clear_rel', 1e-3);
end

function s = methodOf(out, id)
% The English method of the one result row id.
r = out.rows(strcmp({out.rows.id}, id));
assert(isscalar(r), 'methodOf: no single row %s', id);
s = r.method_en;
end

function s = sourceOf(out, id)
% The source of the one result row id.
r = out.rows(strcmp({out.rows.id}, id));
assert(isscalar(r), 'sourceOf: no single row %s', id);
s = r.source;
end

function in = setField(in, id, value)
in.(id) = value;
end

function w = theWarning(tc, out, field, code, severity)
% The one warning code on field, of severity; its action filled in both languages.
W = warningsOn(out, field);
w = W(strcmp({W.code}, code));
tc.verifySize(w, [1 1], sprintf('one warning %s on %s', code, field));
if isscalar(w)
    tc.verifyEqual(w.severity, severity, code);
    tc.verifyNotEmpty(strtrim(w.action_tr), code);
    tc.verifyNotEmpty(strtrim(w.action_en), code);
else
    w = gbd.calc.warn(code, field, severity, {'', ''}, {'', ''});
end
end

function directed(tc, w, tr, en, limit)
% The action says the direction in each language and, when limit is given, the limit
% in the number format of each language.
tc.verifySubstring(w.action_tr, tr, w.code);
tc.verifySubstring(w.action_en, en, w.code);
if ~isempty(limit)
    tc.verifySubstring(w.action_tr, gbd.ui.fmt(limit, 'tr'), w.code);
    tc.verifySubstring(w.action_en, gbd.ui.fmt(limit, 'en'), w.code);
end
end

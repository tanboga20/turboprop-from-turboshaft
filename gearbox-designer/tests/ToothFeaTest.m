classdef ToothFeaTest < matlab.unittest.TestCase
%TOOTHFEATEST The tooth root calculator (gbd.calc.toothfea): the outline of the tooth against
%   the critical section of ISO 6336-3, the finite element stress against Method B on teeth
%   whose ratio was found before with another outline and mesher (polygons of 90 sides
%   on the fillet), its convergence, the page without the toolbox, the teeth and pairs that
%   cannot be modelled with the advice that clears each, the thin rim, and the external
%   meshes of the study.

    methods (TestMethodTeardown)
        function releaseTheToolbox(~)
            gbd.calc.shared.toolbox('pde', []);
        end
    end

    methods (Test)
        function testBasics(tc)
            tc.assumeTrue(gbd.calc.shared.toolbox('pde').ok, 'the toolbox is needed');
            S = gbd.calc.toothfea.spec();
            bad = struct('field', {'z1', 'mn_mm', 'T1_Nm', 'rhofP', 'gear'}, ...
                'value', {[], 0, NaN, 0.6, '3'});
            verifyCalcBasics(tc, S, @gbd.calc.toothfea.compute, bad);
        end

        function testOutlineHoldsTheCriticalSection(tc)
            % the chord between the 30 deg tangents and the radius of the fillet there, read
            % from the drawn trochoid, are s_Fn and rho_F of ISO 6336-3:2019, (30), (31),
            % which come from closed relations; the thickness on the pitch circle is that of
            % the rack, (pi/2 + 2 x tan(alpha_n)) m_n
            for c = [23 0 0; 23 15 0; 80 0 0; 20 0 0.3; 14 0 0; 31 15 -0.2; 40 30 0.6]'
                G = pairOf(c(1), 80, c(2), c(3), 0);
                p = gbd.calc.toothfea.toothOutline(G, 1);
                Y = gbd.calc.gearpair.rootFormB(G, 1);
                what = sprintf('z %g, beta %g, x %g', c);
                tc.assertEqual(p.why, '', what);
                on = ~isnan(p.tangent);
                q = interp1(p.tangent(on), p.P(:, on).', 30);
                tc.verifyEqual(2 * q(1), Y.s_Fn, 'RelTol', 1e-4, what);
                % the radius: arc length over the turn of the tangent
                near = find(on & abs(p.tangent - 30) < 1.5);
                len = sum(vecnorm(diff(p.P(:, near), 1, 2)));
                turn = deg2rad(p.tangent(near(1)) - p.tangent(near(end)));
                tc.verifyEqual(len / turn, Y.rho_F, 'RelTol', 1e-2, what);
                % the involute at the pitch circle
                flank = p.kind == 3;
                R = vecnorm(p.P(:, flank));
                a = atan2(p.P(1, flank), p.P(2, flank));
                r = 3 * p.z_n / 2;
                tc.verifyEqual(2 * r * interp1(R, a, r), 3 * (pi / 2 + 2 * c(3) * tand(20)), 'RelTol', 1e-4, what);
                % the ends of the profile
                tc.verifyEqual(norm(p.P(:, 1)), r - 3 * (1.25 - c(3)), 'RelTol', 1e-9, what);
                tc.verifyEqual(p.P(:, end), [0; r + 3 * (1 + c(3))], 'AbsTol', 1e-9, what);
            end
        end

        function testUndercutToothIsDrawn(tc)
            % 12 teeth without shift: the trochoid ends on the involute above the base circle,
            % and the profile has no gap there
            p = gbd.calc.toothfea.toothOutline(pairOf(12, 80, 0, 0, 0), 1);
            tc.verifyEqual(p.why, '');
            tc.verifyGreaterThan(p.r_form, p.r_b);
            i = find(p.kind == 2, 1, 'last');
            tc.verifyLessThan(norm(p.P(:, i + 1) - p.P(:, i)), 0.05 * 3);
            half = p.s0 - (tan(acos(p.r_b / p.r_form)) - acos(p.r_b / p.r_form));
            tc.verifyEqual(atan2(p.P(1, i), p.P(2, i)), half, 'AbsTol', 1e-9);
        end

        function testKnownRatios(tc)
            tc.assumeTrue(gbd.calc.shared.toolbox('pde').ok, 'the toolbox is needed');
            % z, beta, x1, x2, z2, FEA/ISO of the first model
            for c = [23 0 0 0 80 1.000; 20 0 0.3 -0.3 60 0.940; 23 15 0 0 80 1.000; ...
                    40 0 0 0 80 0.991; 80 0 0 0 90 0.972]'
                G = pairOf(c(1), c(5), c(2), c(3), c(4));
                Y = gbd.calc.gearpair.rootFormB(G, 1);
                r = gbd.calc.toothfea.rootFea(G, 1, 24);
                what = sprintf('z %g, beta %g, x %g', c(1:3));
                tc.assertEqual(r.why, '', what);
                tc.verifyEqual(r.Y / (Y.Y_F / Y.f_eps * Y.Y_S), c(6), 'AbsTol', 0.01, what);
                % the largest stress on the fillet of the loaded side, a little below ISO's section
                tc.verifyGreaterThan(r.angle_deg, 30, what);
                tc.verifyLessThan(r.angle_deg, 50, what);
                tc.verifyGreaterThan(r.at(1), 0, what);
                tc.verifyGreaterThan(r.load(1), 0, what);
            end
        end

        function testConverges(tc)
            tc.assumeTrue(gbd.calc.shared.toolbox('pde').ok, 'the toolbox is needed');
            G = pairOf(23, 80, 0, 0, 0);
            r = arrayfun(@(n) gbd.calc.toothfea.rootFea(G, 1, n), [6 12 24 48]);
            tc.verifyTrue(all(diff([r.nodes]) > 100), 'each mesh is finer than the last');
            tc.verifyLessThan(abs([r(1:3).Y] / r(4).Y - 1), [0.01 0.005 0.002]);
            % the nodes of the fillet lie on the trochoid, the middle ones too: at a twentieth
            % of the 0.1 mm between two of them
            F = r(3).outline.P(:, r(3).outline.kind == 2);
            d = min(hypot(r(3).mesh.nodes(1, :).' - F(1, :), r(3).mesh.nodes(2, :).' - F(2, :)), [], 2);
            tc.verifyGreaterThan(nnz(d < 5e-3), 50);
        end

        function testLoadNextToTheFillet(tc)
            % from 0.1 m_n above the fillet on the load can be modelled, below not: there the
            % stress under the load would count as root stress
            S = gbd.calc.toothfea.spec();
            in = gbd.calc.defaults(S);
            [in.beta_deg, in.da2_mm] = deal(0, 262);
            out = gbd.calc.toothfea.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual({warningsOn(out, 'da2_mm').code}, {'toothfea_no_flank'});
            tc.verifySubstring(warningsOn(out, 'da2_mm').action_en, 'Reduce');
            tc.verifyEqual({out.checks.state}, {'not_evaluated', 'not_evaluated'});
        end

        function testNoFoldedElements(tc)
            % two teeth on which the mesher folded elements beside the load, which makes the
            % toolbox warn or its solver stop: both are solved on sound meshes
            tc.assumeTrue(gbd.calc.shared.toolbox('pde').ok, 'the toolbox is needed');
            base = gbd.calc.defaults(gbd.calc.toothfea.spec());
            sharp = base;
            [sharp.z1, sharp.z2, sharp.alphan_deg, sharp.beta_deg] = deal(8, 387, 18.0573, 0);
            [sharp.x1, sharp.x2, sharp.haP, sharp.hfP, sharp.rhofP] = deal(0.29605, 0.09294, 1.10475, 1.03428, 0.16194);
            low = base;
            [low.z1, low.x1, low.da2_mm] = deal(14, 0.3, 260);
            for in = [sharp, low]
                out = tc.verifyWarningFree(@() gbd.calc.toothfea.compute(in));
                tc.verifyEqual(checkOf(out, 'mesh_convergence').state, 'pass');
            end
        end

        function testStressesFollowTheTorque(tc)
            tc.assumeTrue(gbd.calc.shared.toolbox('pde').ok, 'the toolbox is needed');
            % sigma_F0 = F_t/(b m_n) Y; with the factors the page leaves out it is the root
            % stress of the gear pair page, and the difference does not know the torque
            in = gbd.calc.defaults(gbd.calc.toothfea.spec());
            for gear = {'1', '2'}
                in.gear = gear{1};
                out = gbd.calc.toothfea.compute(in);
                g = gbd.calc.defaults(gbd.calc.gearpair.spec());
                full = gbd.calc.gearpair.compute(g);
                sigma = 2000 * in.T1_Nm / (in.z1 * in.mn_mm / cosd(in.beta_deg)) / (in.b_mm * in.mn_mm);
                tc.verifyEqual(rowValue(out, 'sF0_iso'), sigma * rowValue(out, 'Y_iso'), 'RelTol', 1e-12);
                tc.verifyEqual(rowValue(out, 'sF0_fea'), sigma * rowValue(out, 'Y_fea'), 'RelTol', 1e-12);
                K = g.KA * g.Kgam * g.Kv * rowValue(full, 'K_Fbeta') * g.KHa;
                tc.verifyEqual(rowValue(out, 'sF0_iso') * rowValue(out, 'f_eps') * rowValue(full, 'Y_beta') * K, ...
                    rowValue(full, ['sigma_F' gear{1}]), 'RelTol', 1e-12);
                twice = in;
                twice.T1_Nm = 2 * in.T1_Nm;
                o2 = gbd.calc.toothfea.compute(twice);
                tc.verifyEqual(rowValue(o2, 'sF0_fea'), 2 * rowValue(out, 'sF0_fea'), 'RelTol', 1e-12);
                tc.verifyEqual(o2.headline.value, out.headline.value, 'RelTol', 1e-12);
                % the summary says the size of the difference and which method is lower
                word = {'lower', 'higher'};
                size = gbd.calc.shared.short(abs(out.headline.value), 10);
                tc.verifySubstring(out.summary_en, ['The FEA is ' size{2} ' % ' word{1 + (out.headline.value > 0)}]);
                tc.verifySubstring(out.summary_tr, ['FEA %' size{1} ' daha ']);
            end
        end

        function testCoarseMeshIsAFinding(tc)
            tc.assumeTrue(gbd.calc.shared.toolbox('pde').ok, 'the toolbox is needed');
            % a sharp tool on two coarse meshes: the result is shown, with the finding
            S = gbd.calc.toothfea.spec();
            in = gbd.calc.defaults(S);
            [in.z1, in.x1, in.beta_deg, in.rhofP] = deal(12, 0.5, 0, 0.1);
            out = gbd.calc.toothfea.compute(in, [2 3]);
            gbd.calc.validateOut(out, S);
            c = checkOf(out, 'mesh_convergence');
            tc.verifyEqual(c.state, 'finding');
            tc.verifyGreaterThan(c.value, c.limit);
            tc.verifyEqual(out.headline.state, 'finding');
            tc.verifyTrue(isfinite(rowValue(out, 'sF0_fea')));
            w = warningsOn(out, 'rhofP');
            tc.verifyTrue(any(strcmp({w.code}, 'toothfea_convergence')));
            % the page's own meshes settle on the same tooth
            tc.verifyEqual(checkOf(gbd.calc.toothfea.compute(in), 'mesh_convergence').state, 'pass');
        end

        function testWithoutTheToolbox(tc)
            S = gbd.calc.toothfea.spec();
            in = gbd.calc.defaults(S);
            gbd.calc.shared.toolbox('pde', false);
            out = gbd.calc.toothfea.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual({out.checks.state}, {'not_evaluated', 'not_evaluated'});
            for c = out.checks
                tc.verifySubstring(c.reason_tr, 'Partial Differential Equation Toolbox', c.id);
                tc.verifySubstring(c.reason_en, 'Partial Differential Equation Toolbox', c.id);
            end
            tc.verifyEqual(out.headline.state, 'not_evaluated');
            tc.verifyTrue(isnan(out.headline.value));
            tc.verifySubstring(out.summary_en, 'Partial Differential Equation Toolbox');
            tc.verifyEmpty(out.figures);
            ids = {out.rows.id};
            tc.verifyFalse(any(ismember({'sF0_fea', 'Y_fea', 'difference', 'angle', 'convergence', 'nodes'}, ids)));
            tc.verifyGreaterThan(rowValue(out, 'sF0_iso'), 0);
            tc.verifyTrue(all(isfinite([out.rows.value])));
            tc.verifyEmpty(out.warnings);
            % the outline is checked all the same
            in.x1 = 1.5;
            tc.verifyEqual({gbd.calc.toothfea.compute(in).warnings.code}, {'toothfea_tip'});
        end

        function testToothThatCannotBeMeshed(tc)
            % each case: a warning on the field that causes it, both checks not evaluated and
            % no exception; where the advice names a limit, the value entered as shown clears it
            S = gbd.calc.toothfea.spec();
            cases = {
                struct('z1', 8, 'x1', -0.3),            'x1',     'toothfea_no_flank', 'at least'
                struct('x1', 1.5),                      'x1',     'toothfea_tip',      ''
                struct('da1_mm', 90),                   'da1_mm', 'toothfea_tip',      'at most'
                struct('gear', '2', 'z2', 20, 'x2', 1.6), 'x2',   'toothfea_tip',      ''
                struct('rhofP', 0.5),                   'rhofP',  'toothfea_tool',     'at most'
                struct('alphan_deg', 25),               'rhofP',  'toothfea_tool',     'at most'
                struct('alphan_deg', 30, 'hfP', 1.4),   'hfP',    'toothfea_tool',     'at most'
                struct('aw_mm', 150),                   'aw_mm',  'toothfea_aw',       'above'
                struct('aw_mm', 172),                   'aw_mm',  'toothfea_eps',      'backlash at'
                struct('haP', 0.5),                     'haP',    'toothfea_eps',      ''
                struct('da1_mm', 78),                   'da1_mm', 'toothfea_eps',      'at least'
                struct('x1', -1, 'x2', -1, 'z1', 6, 'z2', 12), 'x1', 'toothfea_xsum',  ''
                };
            for i = 1:size(cases, 1)
                [set, field, code, word] = cases{i, :};
                in = gbd.calc.defaults(S);
                for f = reshape(fieldnames(set), 1, [])
                    in.(f{1}) = set.(f{1});
                end
                what = sprintf('case %d, %s on %s', i, code, field);
                out = gbd.calc.toothfea.compute(in);
                gbd.calc.validateOut(out, S);
                w = out.warnings(strcmp({out.warnings.code}, code));
                tc.assertNumElements(w, 1, what);
                tc.verifyEqual(w.field, field, what);
                tc.verifyEqual({out.checks.state}, {'not_evaluated', 'not_evaluated'}, what);
                tc.verifyEmpty(out.figures, what);
                if ~isempty(word)
                    t = regexp(w.action_en, ['(?:' word ') (-?[\d.,]*\d)'], 'tokens', 'once');
                    tc.assertNotEmpty(t, [what ': ' w.action_en]);
                    in.(field) = gbd.ui.parseNum(t{1}, 'en');
                    codes = {gbd.calc.toothfea.compute(in).warnings.code};
                    tc.verifyFalse(any(strcmp(codes, code)), [what ' cleared by ' t{1}]);
                end
            end
        end

        function testAStepThatFailsIsAWarning(tc)
            tc.assumeTrue(gbd.calc.shared.toolbox('pde').ok, 'the toolbox is needed');
            % a mesh the toolbox refuses (a negative length): its message on a field, no throw
            S = gbd.calc.toothfea.spec();
            out = gbd.calc.toothfea.compute(gbd.calc.defaults(S), [6 -1]);
            gbd.calc.validateOut(out, S);
            tc.assertEqual({out.warnings.code}, {'toothfea_mesh'});
            tc.verifyEqual(out.warnings.field, 'rhofP');
            tc.verifySubstring(out.warnings.msg_en, '“mesh”');
            tc.verifyEqual({out.checks.state}, {'not_evaluated', 'not_evaluated'});
            tc.verifyFalse(any(strcmp({out.rows.id}, 'sF0_fea')));
        end

        function testDifferenceAdvice(tc)
            tc.assumeTrue(gbd.calc.shared.toolbox('pde').ok, 'the toolbox is needed');
            S = gbd.calc.toothfea.spec();
            base = gbd.calc.defaults(S);
            % a large shift: ISO is higher, the advice is the shift, and at the least value it
            % names the two methods agree
            in = base;
            in.x1 = 0.8;
            out = gbd.calc.toothfea.compute(in);
            tc.verifyEqual(checkOf(out, 'root_difference').state, 'finding');
            tc.verifyLessThan(out.headline.value, -10);
            w = warningsOn(out, 'x1');
            tc.verifyEqual({w.code}, {'toothfea_difference'});
            tc.verifySubstring(w.msg_en, 'safe side');
            tc.verifySubstring(w.action_en, 'not below 0');
            in.x1 = 0;
            tc.verifyEqual(checkOf(gbd.calc.toothfea.compute(in), 'root_difference').state, 'pass');
            % long teeth loaded close to the root: the FEA is higher, the advice is the safety
            in = base;
            [in.z1, in.x1, in.haP, in.beta_deg] = deal(60, -0.4, 1.4, 0);
            out = gbd.calc.toothfea.compute(in);
            tc.verifyGreaterThan(out.headline.value, 10);
            w = warningsOn(out, 'mn_mm');
            tc.verifyEqual({w.code}, {'toothfea_difference'});
            ratio = regexp(w.action_en, 'by (\d\.\d+)', 'tokens', 'once');
            tc.verifyEqual(str2double(ratio{1}), rowValue(out, 'Y_iso') / rowValue(out, 'Y_fea'), 'RelTol', 2e-3);
        end

        function testNotchOutsideIsosRelation(tc)
            % a tool so sharp that q_s passes 8: no ISO value, the FEA value stays
            tc.assumeTrue(gbd.calc.shared.toolbox('pde').ok, 'the toolbox is needed');
            in = gbd.calc.defaults(gbd.calc.toothfea.spec());
            [in.x1, in.rhofP, in.z1] = deal(0.9, 0.1, 60);
            out = gbd.calc.toothfea.compute(in);
            tc.verifyTrue(isnan(rowValue(out, 'Y_iso')));
            c = checkOf(out, 'root_difference');
            tc.verifyEqual(c.state, 'not_evaluated');
            tc.verifySubstring(c.reason_en, 'qs');
            tc.verifyTrue(any(strcmp({warningsOn(out, 'rhofP').code}, 'toothfea_notch')));
        end

        function testThinRim(tc)
            % s_R/h_t below 1.2: a warning with Y_B = 1.6 ln(2.242 h_t/s_R) (h_t = 2.25 m_n =
            % 6.75 mm), at 0.5 and below without it, none from 1.2 on or for a solid gear
            w = warningsOfRim(5.4);
            tc.assertEqual({w.code}, {'toothfea_thin_rim'});
            tc.verifyEqual(w.field, 'sR_mm');
            tc.verifySubstring(w.msg_en, '0.8 tooth depths');
            tc.verifySubstring(w.msg_en, sprintf('%.3g', 1.6 * log(2.242 / 0.8)));
            tc.verifySubstring(w.action_en, 'at least 8.1 mm');
            w = warningsOfRim(3);
            tc.verifyEqual({w.code}, {'toothfea_thin_rim'});
            tc.verifySubstring(w.msg_en, 'very thin');
            tc.verifyEmpty(warningsOfRim(8.1));
            tc.verifyEmpty(warningsOfRim([]));
        end

        function testStudyMeshes(tc)
            tc.assumeTrue(gbd.calc.shared.toolbox('pde').ok, 'the toolbox is needed');
            S = gbd.calc.toothfea.spec();
            res = designCase('M1');
            sets = S.fromDesign(res);
            tc.verifyNumElements(sets, 4);              % the parallel mesh and the sun mesh
            tc.verifyNumElements(unique({sets.label_tr}), 4);
            P = gbd.arch.parts(res);
            for i = 1:numel(sets)
                in = withSet(S, sets(i));
                out = gbd.calc.toothfea.compute(in);
                gbd.calc.validateOut(out, S);
                what = sets(i).label_en;
                tc.verifyEqual(out.headline.state, 'pass', what);
                tc.verifyTrue(all(strcmp({out.checks.state}, 'pass')), what);
                tc.verifyFalse(any(strcmp({out.warnings.code}, 'toothfea_thin_rim')), what);
                tc.verifyEqual(fieldnames(sets(i).entry), fieldnames(sets(i).values), what);
                for f = reshape(fieldnames(sets(i).entry), 1, [])
                    tc.verifyTrue(any(strcmp({res.trace.id}, sets(i).entry.(f{1}))), [what ': ' f{1}]);
                end
            end
            % the rim of the planet is the design's, three modules; the other gears are solid
            rim = arrayfun(@(s) isfield(s.values, 'sR_mm'), sets);
            tc.verifyEqual(nnz(rim), 1);
            s = sets(rim).values;
            tc.verifyEqual(s.(['z' s.gear]), P.planetary(1).zp);
            tc.verifyEqual(s.sR_mm, P.planetary(1).in.rim * s.mn_mm, 'RelTol', 1e-9);
        end

        function testInternalIsRefused(tc)
            % no planet-ring mesh in the sets of any design with a ring, and no outline of one
            for code = {'M1', 'M4'}
                P = gbd.arch.parts(designCase(code{1}));
                sets = gbd.calc.toothfea.designSets(designCase(code{1}));
                tc.verifyTrue(any([P.meshes.internal]), code{1});
                tc.verifyNumElements(sets, 2 * nnz(~[P.meshes.internal]), code{1});
                z = arrayfun(@(s) s.values.z2, sets);
                tc.verifyFalse(any(z == P.planetary(1).zr), code{1});
            end
            G = pairOf(23, 80, 0, 0, 0);
            G.internal = true;
            tc.verifyError(@() gbd.calc.toothfea.toothOutline(G, 2), 'gbd:calc:toothfea:internal');
        end
    end
end

function G = pairOf(z1, z2, beta, x1, x2)
% An external pair of module 3 mm on the standard basic rack, 40 mm wide.
G = gbd.calc.gearpair.geometry(struct('z1', z1, 'z2', z2, 'mn', 3, 'alpha_n', 20, 'beta', beta, ...
    'b', 40, 'x1', x1, 'x2', x2, 'internal', false, 'haP', 1, 'hfP', 1.25, 'rhofP', 0.38, ...
    'aw', [], 'da1', [], 'da2', []));
G.hfP = 1.25;
G.rhofP = 0.38;
end

function w = warningsOfRim(sR)
% The warnings of the default pair with the rim thickness sR [mm].
in = gbd.calc.defaults(gbd.calc.toothfea.spec());
in.sR_mm = sR;
w = gbd.calc.toothfea.compute(in).warnings;
end

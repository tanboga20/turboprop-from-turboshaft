classdef CarrierFeaTest < matlab.unittest.TestCase
    %CARRIERFEATEST The planet carrier tool: the pin tilt by finite elements and by beams, what
    %   it does to the face load factor, the posts that fit between the planets, the carriers
    %   that cannot be modelled, a computer without the PDE Toolbox and the design's stages.
    %
    %   Independent values: turboprop-from-turboshaft, calc/results/step35/step35.mat
    %   (S.carrier.pin_tilt_um 25.7751 µm at 5023.82 N·m on the CAD carrier with its scallops
    %   and the propeller shaft; its result FE-08) and calc/gear_detail/gd_inputs.m,
    %   gd_meshes.m (post stiffness 497,957 N/mm of its beam model with E 206000, nu 0.3).

    methods (TestMethodTeardown)
        function release(~)
            gbd.calc.shared.toolbox('pde', []);
        end
    end

    methods (Test)
        function testBasics(tc)
            needsToolbox(tc);
            S = gbd.calc.carrierfea.spec();
            bad = struct('field', {'zs', 'b_mm', 'dpin_mm', 'T_Nm', 'Hmax_mm'}, 'value', {[], 0, NaN, -1, 1e6});
            verifyCalcBasics(tc, S, @gbd.calc.carrierfea.compute, bad);
        end

        function testFaceLoadFactor(tc)
            % by hand from the tilt: f along the line of action, f_m at the load the sizing
            % rates the teeth with, K = 1 + q or sqrt(4 q); no load level changes K without
            % a correction, and the correction f_m brings it to 1
            needsToolbox(tc);
            [out, in] = computed(struct('corr_um', 0));
            Ft = 5027e3 / (8 * 82);
            fm = rowValue(out, 'tilt') * cosd(20) * 1.25 * 1.1;
            tc.verifyEqual(rowValue(out, 'f'), fm / 1.375, 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'fm'), fm, 'RelTol', 1e-12);
            s = gbd.calc.shared.meshStiffness(gear_geometry(37, 45, 2, 0, 70, false, 20), Ft * 1.25 * 1.15 / 70);
            q = fm * s.c_gb / (2 * Ft * 1.25 * 1.15 * 1.1 / 70);
            tc.assertGreaterThan(q, 1);
            tc.verifyEqual(rowValue(out, 'KHbt_sp'), 2 * sqrt(q), 'RelTol', 1e-12);
            tc.verifyGreaterThan(rowValue(out, 'KHbt_pr'), rowValue(out, 'KHbt_sp'), 'the stiffer mesh');
            tc.verifyEqual(rowValue(out, 'share'), 100 * (rowValue(out, 'KHbt_pr') - 1) / 0.15, 'RelTol', 1e-12);
            tc.verifyEqual(checkOf(out, 'tilt_share').state, 'finding');
            w = theWarning(tc, out, 'carrierfea_share', 'corr_um');
            tc.verifySubstring(w.action_en, gbd.ui.fmt(fm, 'en', 'Significant', 2));
            less = in;                              % still above 100 N per mm of face width
            less.T_Nm = in.T_Nm / 1.4;
            tc.verifyEqual(rowValue(gbd.calc.carrierfea.compute(less), 'KHbt_sp'), rowValue(out, 'KHbt_sp'), ...
                'RelTol', 1e-6);
            % the last finite element result is kept: other loads and factors take no new one
            t = tic;
            in.corr_um = fm;
            right = gbd.calc.carrierfea.compute(in);
            tc.verifyEqual(rowValue(right, 'KHbt_sp'), 1, 'AbsTol', 1e-9);
            tc.verifyEqual(checkOf(right, 'tilt_share').state, 'pass');
            % a small rest: the branch 1 + q
            in.corr_um = 0.9 * fm;
            tc.verifyEqual(rowValue(gbd.calc.carrierfea.compute(in), 'KHbt_sp'), 1 + 0.1 * q, 'RelTol', 1e-9);
            tc.verifyLessThan(toc(t), 2);
        end

        function testPostsMatter(tc)
            needsToolbox(tc);
            [out, in] = computed(struct());
            tc.verifyGreaterThan(rowValue(out, 'tilt_no_posts'), 3 * rowValue(out, 'tilt'));
            tc.verifyEqual([rowValue(out, 'post_w'), rowValue(out, 'post_t')], ...
                [2 * 82 * sin(pi / 4) - 78 - 4, 66], 'AbsTol', 1e-9);
            % 0 leaves the posts out by choice: no finding on them, one tilt row
            in.post_w_mm = 0;
            bare = gbd.calc.carrierfea.compute(in);
            tc.verifyEqual(checkOf(bare, 'post_fit').state, 'pass');
            tc.verifyEqual(rowValue(bare, 'tilt'), rowValue(out, 'tilt_no_posts'), 'RelTol', 1e-9);
            tc.verifyFalse(any(ismember({bare.rows.id}, {'post_w', 'tilt_no_posts', 'tilt_beams_no_posts'})));
            tc.verifyEqual(checkOf(bare, 'tilt_share').state, 'finding');
            tc.verifySubstring(theWarning(tc, bare, 'carrierfea_share', 'corr_um').action_en, 'posts');
        end

        function testAgainstTheEarlierCarrier(tc)
            % the CAD carrier has eight scallops in its plates and its shaft: up to 12 % apart
            needsToolbox(tc);
            c = earlier();
            r = gbd.calc.carrierfea.carrierFea(c, 7);
            tc.verifyEqual(r.tilt_um, 25.7751, 'RelTol', 0.12);
            tc.verifyLessThan(r.tilt_um, 25.7751, 'the scallops and the shaft make it softer');
            tc.verifyGreaterThan(r.windup_deg, 0);
            % the pin axis as it is drawn: from the end at plate A, which runs ahead
            tc.verifyEqual(r.z_mm([1 end]), [0 c.b]);
            tc.verifyGreaterThan(r.ut_um(1), r.ut_um(end));
        end

        function testTheRowOfTheValidation(tc)
            % the row of data/validation.csv is what the app gives now (make_validation)
            needsToolbox(tc);
            V = gbd.validate.earlierCarrier();
            R = gbd.lib.readLibrary(fullfile(fileparts(fileparts(which('gbd.validate.run'))), '..', 'data', ...
                'validation.csv'), {'stage', 'published', 'app', 'deviation_pct', 'pass'});
            R = R(R.run == "part", :);
            tc.assertEqual(height(R), 1);
            tc.verifyEqual([R.published, R.app, R.deviation_pct], [V.published, V.app, V.deviation_pct], 'RelTol', 1e-6);
            tc.verifyEqual([R.source, R.source_en], [V.source, V.source_en]);
        end

        function testReactionBalances(tc)
            % the torque of the modelled load is that of the planet force on half a pin, and
            % the held bore of plate B takes all of it
            needsToolbox(tc);
            c = earlier();
            for w = [c.post_w, 0]
                c.post_w = w;
                r = gbd.calc.carrierfea.carrierFea(c, 12);
                tc.verifyEqual(r.torque, c.F / 2 * c.a, 'RelTol', 2e-3);
                tc.verifyEqual(r.reaction, -r.torque, 'RelTol', 1e-6);
            end
            % twice the force, twice the displacement (the page scales one result)
            c.F = 2 * c.F;
            tc.verifyEqual(gbd.calc.carrierfea.carrierFea(c, 12).tilt_um, 2 * r.tilt_um, 'RelTol', 1e-9);
        end

        function testBeamsAreStiffer(tc)
            % the plates bend in truth: the finite elements tilt more, with posts and without
            needsToolbox(tc);
            c = earlier();
            for w = [c.post_w, 0]
                c.post_w = w;
                tc.verifyGreaterThan(gbd.calc.carrierfea.carrierFea(c, 25).tilt_um, ...
                    gbd.calc.carrierfea.carrierBeams(c).tilt_um);
            end
        end

        function testBeamModel(tc)
            % the post stiffness of the earlier project, and the pin and the post by hand
            c = earlier();
            [c.E, c.nu] = deal(206e3, 0.3);
            r = gbd.calc.carrierfea.carrierBeams(c);
            tc.verifyEqual(r.k_post, 497957, 'RelTol', 1e-5);
            % the pin by hand: κ = 0.609 for the bore 20 in 38 mm (Cowper), k = 12 E I/(L³ (1 + Φ));
            % the tilt of the fitted line: u_A a (1.5 - 0.3 a² + Φ)/(1 + Φ), a = b/L = 70/82
            m = 20 / 38;
            kappa = 7.8 * (1 + m^2)^2 / (8.8 * (1 + m^2)^2 + 23.6 * m^2);
            tc.verifyEqual(kappa, 0.60896, 'AbsTol', 1e-5);
            EI = c.E * pi / 64 * (38^4 - 20^4);
            phi = 12 * EI / (kappa * c.E / 2.6 * pi / 4 * (38^2 - 20^2) * 82^2);
            tc.verifyEqual(r.k_pin, 12 * EI / (82^3 * (1 + phi)), 'RelTol', 1e-9);
            a = 70 / 82;
            tc.verifyEqual(r.tilt_um, 1000 * c.F / 2 / (r.k_pin + r.k_post) * a * (1.5 - 0.3 * a^2 + phi) / (1 + phi), ...
                'RelTol', 3e-3);         % the line is fitted to 101 points, the formula to all
            % long pins without a bore: the shear vanishes, k = 12 E I/L³
            d = c;
            [d.b, d.d_bore, d.post_w] = deal(5000, 1e-6, 0);
            L = d.b + 2 * d.gap;
            r = gbd.calc.carrierfea.carrierBeams(d);
            tc.verifyEqual(r.k_pin, 12 * d.E * pi / 64 * d.d_pin^4 / L^3, 'RelTol', 1e-3);
            tc.verifyEqual(r.k_post, 0);
            % the shear of a stubby round pin: κ = 7.8/8.8, k = κ G A/L with the bending gone
            [d.b, d.gap] = deal(0.02, 0);
            r = gbd.calc.carrierfea.carrierBeams(d);
            tc.verifyEqual(r.k_pin, 7.8 / 8.8 * d.E / 2.6 * pi / 4 * d.d_pin^2 / d.b, 'RelTol', 1e-3);
            % the deflection line starts at the shift of plate A and ends at rest at plate B
            c.gap = 0;
            r = gbd.calc.carrierfea.carrierBeams(c);
            tc.verifyEqual(r.ut_um([1 end]), [r.u_A_um 0], 'AbsTol', 1e-9);
        end

        function testPostsThatDoNotFit(tc)
            % five planets close together, posts entered too wide or too thin: no error, a
            % finding with a warning on the field, the carrier computed without posts
            needsToolbox(tc);
            cases = {
                struct('zs', 40, 'zp', 50, 'Np', 5, 'Dc_mm', 280), 'carrierfea_no_room', 'Np'
                struct('post_w_mm', 40), 'carrierfea_wide', 'post_w_mm'
                struct('post_t_mm', 70), 'carrierfea_wide', 'post_t_mm'
                struct('post_w_mm', 2), 'carrierfea_thin', 'post_w_mm'};
            for k = 1:size(cases, 1)
                set = cases{k, 1};
                set.Hmax_mm = 25;
                out = computed(set);
                tc.verifyEqual(checkOf(out, 'post_fit').state, 'finding', cases{k, 2});
                theWarning(tc, out, cases{k, 2}, cases{k, 3});
                tc.verifyGreaterThan(rowValue(out, 'tilt'), 0);
                tc.verifyFalse(any(strcmp({out.rows.id}, 'post_w')));
            end
        end

        function testPostClearsTheGears(tc)
            % the post as it is modelled, for the page's carrier and those of the designs: no
            % point of it nearer than c to the tip circles of the sun, the ring and the planets
            % (a flat outer side would leave the corners in the ring)
            needsToolbox(tc);
            S = gbd.calc.carrierfea.spec();
            ins = {gbd.calc.defaults(S)};
            for code = {'M1', 'M2', 'M4'}
                for set = gbd.calc.carrierfea.designSets(designCase(code{1}))
                    ins{end + 1} = withSet(S, set); %#ok<AGROW>
                end
            end
            gbd.calc.shared.toolbox('pde', false);          % the rows only, no run
            for k = 1:numel(ins)
                in = ins{k};
                out = gbd.calc.carrierfea.compute(in);
                a = in.m_mm * (in.zs + in.zp) / 2;
                c = struct('N', in.Np, 'a', a, 'd_pin', in.dpin_mm, 'd_bore', in.dbore_mm, 't_A', in.tA_mm, ...
                    't_B', in.tB_mm, 'gap', in.gap_mm, 'b', in.b_mm, 'R_c', in.Dc_mm / 2, 'r_A', in.dA_mm / 2, ...
                    'r_B', in.dB_mm / 2, 'post_w', rowValue(out, 'post_w'), 'post_t', rowValue(out, 'post_t'));
                s = gbd.calc.carrierfea.sectorGeometry(c);
                tip = in.m_mm * [in.zs + 2, in.zp + 2, in.zs + 2 * in.zp - 2] / 2;
                [r, th] = meshgrid(linspace(0, c.R_c, 400), linspace(0, pi / in.Np, 200));
                P = [r(:)' .* cos(th(:))'; r(:)' .* sin(th(:))'; repmat(mean(s.z(2:3)), 1, numel(r))];
                far = hypot(P(1, :) - a, P(2, :));
                P = P(:, s.solid(P) & far > in.dpin_mm / 2);
                [r, far] = deal(hypot(P(1, :), P(2, :)), hypot(P(1, :) - a, P(2, :)));
                what = sprintf('case %d', k);
                tc.assertNotEmpty(r, what);
                tc.verifyGreaterThanOrEqual(min(r), tip(1) + in.clear_mm - 1e-9, what);
                tc.verifyGreaterThanOrEqual(min(far), tip(2) + in.clear_mm - 1e-9, what);
                tc.verifyLessThanOrEqual(max(r), tip(3) - in.clear_mm + 1e-9, what);
                % and it uses the room: two steps of the grid at most are left
                step = 2 * c.R_c / 399;
                tc.verifyLessThan([min(r) - tip(1), tip(3) - max(r)], in.clear_mm + step, what);
            end
        end

        function testCarriersThatCannotBeModelled(tc)
            % a hub that meets the pin, a plate that does not enclose it, a pin with no wall,
            % larger than its planet or touching the next one: a warning on the field, the
            % rest not evaluated; no finite element run is needed
            gbd.calc.shared.toolbox('pde', false);
            cases = {
                struct('dA_mm', 130), 'carrierfea_hub', 'dA_mm'
                struct('dB_mm', 200), 'carrierfea_hub', 'dB_mm'
                struct('Dc_mm', 190), 'carrierfea_rim', 'Dc_mm'
                struct('dbore_mm', 37), 'carrierfea_bore', 'dbore_mm'
                struct('dpin_mm', 72), 'carrierfea_pin_size', 'dpin_mm'
                struct('Np', 9, 'dpin_mm', 60), 'carrierfea_pins_touch', 'Np'};
            S = gbd.calc.carrierfea.spec();
            for k = 1:size(cases, 1)
                out = computed(cases{k, 1});
                gbd.calc.validateOut(out, S);
                w = theWarning(tc, out, cases{k, 2}, cases{k, 3});
                tc.verifyEqual(w.severity, 'warning');
                tc.verifyFalse(any(startsWith({out.rows.id}, 'tilt')), cases{k, 2});
                for id = {'mesh_convergence', 'tilt_share'}
                    tc.verifyEqual(checkOf(out, id{1}).state, 'not_evaluated', cases{k, 2});
                end
                tc.verifyEmpty(out.figures);
            end
        end

        function testEdgesThatNearlyMeet(tc)
            % bores and plate edges that nearly touch the post or each other are meshed
            needsToolbox(tc);
            c = earlier();
            c.post_t = 64;                          % its inner edge at a radius of 50 mm
            sizes = [50 50 119; 49.7 50.2 114.5; 48.9 48.6 113; 51 60 116];
            tilt = zeros(1, size(sizes, 1));
            for k = 1:size(sizes, 1)
                [c.r_A, c.r_B, c.R_c] = deal(sizes(k, 1), sizes(k, 2), sizes(k, 3));
                tilt(k) = gbd.calc.carrierfea.carrierFea(c, 12).tilt_um;
            end
            tc.verifyLessThan(max(tilt) / min(tilt), 1.25);
        end

        function testCoarseMeshIsAFinding(tc)
            % two coarse meshes: the tilt differs, the result stays on the page
            needsToolbox(tc);
            out = computed(struct('Hmax_mm', 200));
            c = checkOf(out, 'mesh_convergence');
            tc.verifyEqual(c.state, 'finding');
            tc.verifyGreaterThan(c.value, c.limit);
            tc.verifyEqual(c.value, rowValue(out, 'change'));
            tc.verifyGreaterThan(rowValue(out, 'tilt'), 0);
            theWarning(tc, out, 'carrierfea_convergence', 'Hmax_mm');
            tc.verifyEqual(out.headline.state, 'finding');
            % two meshes of about as many nodes agree without showing anything
            out = computed(struct('Hmax_mm', 10));
            c = checkOf(out, 'mesh_convergence');
            tc.verifyLessThan(c.value, c.limit);
            tc.verifyEqual(c.state, 'finding');
            tc.verifySubstring(c.reason_en, 'nodes');
            % a mesh that cannot be made: no error, the beams stay
            out = computed(struct('tA_mm', 2, 'Hmax_mm', 500));
            theWarning(tc, out, 'carrierfea_mesh', 'Hmax_mm');
            tc.verifyEqual(checkOf(out, 'mesh_convergence').state, 'not_evaluated');
            tc.verifyGreaterThan(rowValue(out, 'tilt_beams'), 0);
            % an element far too small is not taken
            in = gbd.calc.defaults(gbd.calc.carrierfea.spec());
            in.Hmax_mm = 0.5;
            gbd.calc.shared.toolbox('pde', false);
            theWarning(tc, gbd.calc.carrierfea.compute(in), 'carrierfea_fine', 'Hmax_mm');
        end

        function testWithoutTheToolbox(tc)
            gbd.calc.shared.toolbox('pde', false);
            S = gbd.calc.carrierfea.spec();
            out = gbd.calc.carrierfea.compute(gbd.calc.defaults(S));
            gbd.calc.validateOut(out, S);
            tc.verifyGreaterThan(rowValue(out, 'tilt_beams'), 0);
            tc.verifyFalse(any(ismember({out.rows.id}, {'tilt', 'tilt_no_posts', 'windup', 'f', 'fm', 'KHbt_sp', ...
                'KHbt_pr', 'share', 'h', 'nodes', 'change'})));
            name = 'Partial Differential Equation Toolbox';
            for id = {'mesh_convergence', 'tilt_share'}
                c = checkOf(out, id{1});
                tc.verifyEqual(c.state, 'not_evaluated');
                tc.verifySubstring(c.reason_tr, name);
                tc.verifySubstring(c.reason_en, name);
            end
            tc.verifyEqual({out.headline.state, out.headline.value}, {'not_evaluated', NaN});
            tc.verifySubstring(out.summary_en, name);
            tc.verifyNumElements(out.figures, 1, 'the beams are drawn');
            f = figure('Visible', 'off');
            tc.addTeardown(@() close(f));
            tc.verifyNotEmpty(out.figures{1}(axes(f), 'tr'));
        end

        function testEveryPlanetaryStage(tc)
            % the carriers of M1, M2 and M4 from the design, and of the study with plain planet
            % bearings, whose pin is the journal: sizes, torque and shaft of the stage, a tilt
            % that does not depend on the mesh, and what it asks of the teeth
            needsToolbox(tc);
            S = gbd.calc.carrierfea.spec();
            runs = {designCase('M1'), designCase('M2'), designCase('M4'), plainCase('M1')};
            for k = 1:numel(runs)
                res = runs{k};
                P = gbd.arch.parts(res);
                sets = gbd.calc.carrierfea.designSets(res);
                tc.assertNumElements(sets, numel(P.planetary));
                for j = 1:numel(sets)
                    q = P.planetary(j);
                    v = sets(j).values;
                    what = sprintf('%s %s', res.arch, q.label_en);
                    tc.verifyEqual(v.dpin_mm, q.ref.brg.d_pin, what);
                    tc.verifyEqual(1000 * v.T_Nm / (q.N * q.m * (q.zs + q.zp)), q.ref.Ft_mesh, 'RelTol', 1e-9, what);
                    tc.verifyTrue(all(isfield(v, fieldnames(sets(j).entry))), what);
                    in = withSet(S, sets(j));
                    if k == 4
                        in.Hmax_mm = 10;
                    end
                    [warnings, bad] = gbd.calc.shared.checkInputs(in, S);
                    tc.verifyEmpty(bad, what);
                    tc.verifyEmpty(warnings, what);
                    t = tic;
                    out = gbd.calc.carrierfea.compute(in);
                    tc.verifyLessThan(toc(t), 60, what);
                    gbd.calc.validateOut(out, S);
                    tc.verifyEqual(checkOf(out, 'post_fit').state, 'pass', what);
                    if k < 4                    % at the element size the tool chooses
                        tc.verifyEqual(checkOf(out, 'mesh_convergence').state, 'pass', what);
                    end
                    tc.verifyGreaterThan(rowValue(out, 'ratio'), 1, what);
                    x = @(id) rowValue(out, id);
                    fprintf(['%s: tilt %.2f (beams %.2f, no posts %.2f) um, f_m %.1f um, K %.3f/%.3f, ' ...
                        'change %.2f %%, %d nodes, %.1f s\n'], what, x('tilt'), x('tilt_beams'), ...
                        x('tilt_no_posts'), x('fm'), x('KHbt_sp'), x('KHbt_pr'), x('change'), x('nodes'), toc(t));
                end
            end
            % the hub of an earlier stage is the intermediate shaft, of the last the propeller shaft
            P = gbd.arch.parts(runs{2});
            sets = gbd.calc.carrierfea.designSets(runs{2});
            d = @(key) P.shafts(strcmp({P.shafts.key}, key)).d_o;
            tc.verifyEqual([sets(1).values.dB_mm, sets(2).values.dB_mm], [d('inter'), d('prop')]);
            % a design without a planetary stage has no carrier
            tc.verifyEmpty(gbd.calc.carrierfea.designSets(designCase('M0')));
        end
    end
end

function needsToolbox(tc)
% The test runs only with the PDE Toolbox.
t = gbd.calc.shared.toolbox('pde');
tc.assumeTrue(t.ok, t.reason_en);
end

function c = earlier()
% The carrier of the earlier project (calc/gear_detail/gd_inputs.m, calc/structures/
% st_inputs.m) at 5023.82 N·m on four planets.
c = struct('N', 4, 'a', 82, 'd_pin', 38, 'd_bore', 20, 't_A', 10, 't_B', 10, 'gap', 6, 'b', 70, ...
    'R_c', 119, 'r_A', 50, 'r_B', 60, 'post_w', 32, 'post_t', 60, 'F', 5023.82e3 / 4 / 82, ...
    'E', 205000, 'nu', 0.29);
end

function [out, in] = computed(set)
% The output with the defaults and the inputs of set, and those inputs.
in = gbd.calc.defaults(gbd.calc.carrierfea.spec());
for f = reshape(fieldnames(set), 1, [])
    in.(f{1}) = set.(f{1});
end
out = gbd.calc.carrierfea.compute(in);
end

function w = theWarning(tc, out, code, field)
% The one warning code of the output, on its field, with an action in both languages.
w = out.warnings(strcmp({out.warnings.code}, code));
tc.assertNumElements(w, 1, code);
tc.verifyEqual(w.field, field, code);
tc.verifyNotEmpty(strtrim(w.action_tr), code);
tc.verifyNotEmpty(strtrim(w.action_en), code);
end

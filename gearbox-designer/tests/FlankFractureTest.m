classdef FlankFractureTest < matlab.unittest.TestCase
    %FLANKFRACTURETEST The fracture of a tooth from below its hard layer (gbd.calc.film.fracture,
    %   ISO/TS 6336-4:2019, method B): numbers of an independent program, the app's own
    %   integration of the stresses, what the document leaves out, the advice of the page and its
    %   speed. No published worked example is known, so none is compared here.

    methods (Test)

        function testAgainstAnIndependentProgram(tc)
            % the exposure at the seven points, from a program in another language written from the
            % document alone: two spur pairs and a helical one with relieved tips
            want = {[0.203 0.252 0.402 0.402 0.403 0.264 0.231], ...
                [NaN 0.342 0.340 0.339 0.339 0.337 NaN], ...
                [0.255 NaN 0.481 0.481 0.480 NaN 0.248]};
            for k = 1:3
                [m, h] = pairOf(k);
                r = gbd.calc.film.fracture(m, h);
                tc.verifyTrue(r.ok, r.why);
                j = ~isnan(want{k});
                tc.verifyEqual(r.points(j), want{k}(j), 'AbsTol', 0.003, sprintf('pair %d', k));
                tc.verifyEqual(r.A, max(r.points));
                tc.verifyEqual(r.limit, 0.8);
            end
        end

        function testAgainstTheAppsOwnIntegration(tc)
            % the half-space under the pressure of the contact shares no formula with the document
            y = [0.25 0.5 0.786 1 1.5 2 3 4];
            tc.verifyEqual(gbd.validate.shearBelow(y), [.2074 .2443 .2448 .2323 .1941 .1608 .1163 .0899], 'RelTol', 0.01);
            H = gbd.validate.teeth();
            tc.verifySize(H.fracture.rows, [10 6]);
            tc.verifyEqual(H.most(:, 3), H.most(:, 1), 'RelTol', 0.1);     % the exposure that decides
            tc.verifyEqual(H.most(:, 4), H.most(:, 2), 'RelTol', 0.15);    % and its depth
            for k = 1:10                                    % the state says what the numbers say
                off = abs(H.fracture.rows{k, 3} / H.fracture.rows{k, 2} - 1);
                tc.verifyEqual(strcmp(H.fracture.classes{k}, 'pass'), off <= 0.1, H.fracture.rows{k, 1}{2});
            end
        end

        function testWhatMakesItWorse(tc)
            % more load, a thinner layer: a greater exposure; the place lies below the half width
            [m, h] = pairOf(3);
            r = gbd.calc.film.fracture(m, h);
            tc.verifyGreaterThan(r.y, 4 * r.rho * r.p / r.P.Er);
            q = m;
            q.T1 = 1.5 * m.T1;
            tc.verifyGreaterThan(gbd.calc.film.fracture(q, h).A, r.A);
            h.CHD = 0.6;
            tc.verifyGreaterThan(gbd.calc.film.fracture(m, h).A, r.A);
        end

        function testOutsideTheDocument(tc)
            % no number where the document has none: the reason instead
            [m, h] = pairOf(1);
            for c = {'process', 'nitrided', 'process'; 'CHD', 0.2, 'depth'; 'CHD', 5, 'depth'; 'HV_core', 600, 'hardness'}.'
                q = h;
                q.(c{1}) = c{2};
                r = gbd.calc.film.fracture(m, q);
                tc.verifyFalse(r.ok);
                tc.verifyEqual(r.why, c{3});
            end
            m.internal = true;
            [m.z1, m.z2] = deal(31, 109);
            tc.verifyEqual(gbd.calc.film.fracture(m, h).why, 'ring');
        end

        function testTheAdviceHelps(tc)
            % a heavy load on a thin layer fails; the change the page names lets it pass
            in = gbd.calc.defaults(gbd.calc.film.spec());
            [in.K_rest, in.CHD_mm] = deal(2, 0.3);
            while strcmp(checkOf(gbd.calc.film.compute(in), 'flank_fracture').state, 'pass') && in.T1_Nm < 1e5
                in.T1_Nm = 1.1 * in.T1_Nm;
            end
            out = gbd.calc.film.compute(in);
            gbd.calc.validateOut(out, gbd.calc.film.spec());
            c = checkOf(out, 'flank_fracture');
            tc.verifyEqual(c.state, 'finding');
            tc.verifyGreaterThan(c.value, 0.8);
            w = out.warnings(strcmp({out.warnings.code}, 'film_fracture'));
            tc.assertNumElements(w, 1);
            tc.verifyTrue(any(strcmp(w.field, {'CHD_mm', 'b_mm', 'mn_mm'})), w.field);
            number = str2double(regexp(w.action_en, '\d+\.\d+|\d+', 'match', 'once'));
            if any(strcmp(w.field, {'CHD_mm', 'b_mm'}))
                in.(w.field) = number;
                tc.verifyEqual(checkOf(gbd.calc.film.compute(in), 'flank_fracture').state, 'pass', w.action_en);
            end
        end

        function testRingIsNotEvaluated(tc)
            % the nitrided ring lies outside both documents: its own row, with the reason
            sets = gbd.calc.film.designSets(designCase('M1'));
            for s = sets
                out = runSet(s);
                if strcmp(s.values.pair_type, 'internal')
                    for id = {'flank_fracture_ring', 'micropitting_ring'}
                        c = checkOf(out, id{1});
                        tc.verifyEqual(c.state, 'not_evaluated');
                        tc.verifySubstring(c.reason_tr, 'yalnız dıştan değen');
                        tc.verifySubstring(c.reason_en, 'external gears only');
                    end
                    tc.verifyFalse(any(strcmp({out.checks.id}, 'flank_fracture')));
                else
                    tc.verifyTrue(any(strcmp(checkOf(out, 'flank_fracture').state, {'pass', 'finding'})), s.label_en);
                    tc.verifyTrue(any(strcmp(checkOf(out, 'micropitting').state, {'pass', 'finding'})), s.label_en);
                end
            end
        end

        function testTheLayerIsThatOfThePlan(tc)
            % the depth and the hardness come from the heat treatment of the drawings
            res = designCase('M1');
            s = gbd.calc.film.designSets(res);
            depth = [];
            plan = gbd.calc.shared.designPlan(res);
            for p = plan.parts(:).'
                if isempty(p.gear) || p.gear.internal
                    continue
                end
                H = gbd.prod.heat(p, gbd.prod.grade(gbd.prod.defaultGrade(p)), struct('res', res));
                tc.assertEqual(H.process, 'carburize', p.kind);
                depth(end + 1) = H.depth_lo; %#ok<AGROW>
            end
            tc.verifyTrue(any(abs(depth - s(1).values.CHD_mm) < 1e-9));
            tc.verifyEqual(s(1).values.film_case, 'carburized');
        end

        function testFast(tc)
            [m, h] = pairOf(2);
            c = gbd.calc.film.path(m);
            gbd.calc.film.fracture(m, h, c);
            t = tic;
            for k = 1:50
                gbd.calc.film.fracture(m, h, c);
            end
            tc.verifyLessThan(toc(t) / 50, 0.02);
        end
    end
end

function [m, h] = pairOf(k)
% A pair of the independent program and its layer.
V = {39, 31, 2.25, 0, 56, 400, false, 0.5; 31, 112, 2, 15, 52, 300, true, 0.5; 60, 90, 6, 0, 100, 9000, false, 1.2};
[z1, z2, mn, beta, b, T1, relief, CHD] = V{k, :};
da = @(z) z * mn / cosd(beta) + 2 * mn;
m = struct('z1', z1, 'z2', z2, 'mn', mn, 'alpha_n', 20, 'beta', beta, 'b', b, 'x1', 0, 'x2', 0, 'internal', false, ...
    'da1', da(z1), 'da2', da(z2), 'T1', T1, 'n1', 5000, 'K', 1.6, 'K_rest', 1, 'Ra', 0.3, 'relief', relief, 'driver', 1);
h = struct('process', 'carburized', 'CHD', CHD, 'HV_surface', 700, 'HV_core', 400);
end

function out = runSet(s)
% The result of a design set, the other inputs at their defaults.
in = gbd.calc.defaults(gbd.calc.film.spec());
for f = fieldnames(s.values).'
    in.(f{1}) = s.values.(f{1});
end
out = gbd.calc.film.compute(in);
end

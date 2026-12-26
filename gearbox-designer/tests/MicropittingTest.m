classdef MicropittingTest < matlab.unittest.TestCase
    %MICROPITTINGTEST The oil film against the one micropitting needs (gbd.calc.film.micropitting,
    %   ISO/TS 6336-22:2018, method B): the published examples of AGMA 22FTM23 and NREL 2020, the
    %   limits of Annex B, one oil for the whole page, the advice of the page and its speed.

    methods (Test)

        function testPublishedExample(tc)
            % a fast wind turbine stage: the seven points at 60 °C read from the graph, and the
            % smallest ratio printed for three temperatures of the teeth
            H = gbd.validate.teeth();
            tc.verifyEqual(H.points(2, :), H.points(1, :), 'RelTol', 0.05);
            for k = 1:3
                tc.verifyEqual(H.film.rows{k, 3}, H.film.rows{k, 2}, 'RelTol', 0.05, H.film.rows{k, 1}{2});
                tc.verifyEqual(H.film.classes{k}, 'pass');
            end
        end

        function testTheExampleThatDiffersIsSaid(tc)
            % the slow test gear: the app finds a thicker film than the paper, and the page says so.
            % A program of its own, written from the document in another language, finds the same
            % as the app. Most of these gears showed micropitting, and none passes here.
            H = gbd.validate.teeth();
            ratio = cell2mat(H.film.rows(4:9, 3)) ./ cell2mat(H.film.rows(4:9, 2));
            slow = cell2mat(H.slow);
            tc.verifyEqual(slow(:, 1), [0.430; 0.292; 0.296; 0.157; 0.259; 0.190], 'RelTol', 0.01);
            tc.verifyEqual(slow(:, 2), [0.758; 0.503; 0.510; 0.262; 0.459; 0.363], 'RelTol', 0.01);
            tc.verifyLessThan(slow(:, 1:2), slow(:, [3 3]));
            tc.verifyEqual(H.film.classes(4:9), repmat({'finding'}, 1, 6));
            verifySays(tc, H.film.intro{3}, {round(min(ratio), 2), round(max(ratio), 2)});
        end

        function testLimits(tc)
            % a better test result allows a thinner film, a hotter tooth needs a thicker one no
            % more than the table says, and below 60 °C there is no limit
            m = pairOf();
            q = struct('oil', 'mil23699', 'T_oil', 90, 'class', 'low');
            L = zeros(1, 3);
            names = {'low', 'medium', 'high'};
            for k = 1:3
                q.class = names{k};
                L(k) = gbd.calc.film.micropitting(m, q).limit;
            end
            tc.verifyTrue(issorted(L, 'descend'), mat2str(L, 3));
            q.T_oil = 40;
            r = gbd.calc.film.micropitting(m, q);
            tc.verifyTrue(r.ok);
            tc.verifyEqual(r.whyLimit, 'cold');
            tc.verifyTrue(isnan(r.limit));
        end

        function testWhatMakesItWorse(tc)
            m = pairOf();
            q = struct('oil', 'mil23699', 'T_oil', 90, 'class', 'low');
            r = gbd.calc.film.micropitting(m, q);
            tc.verifyEqual(r.lam, min(r.path(1:7)), 'RelTol', 1e-12);
            tc.verifyEqual(r.lam, r.h / m.Ra, 'RelTol', 1e-12);
            tc.verifyGreaterThan(r.T_M, q.T_oil);
            for c = {'Ra', 0.6; 'n1', 5000; 'T1', 600}.'
                w = m;
                w.(c{1}) = c{2};
                tc.verifyLessThan(gbd.calc.film.micropitting(w, q).lam, r.lam, c{1});
            end
            q.T_oil = 110;
            tc.verifyLessThan(gbd.calc.film.micropitting(m, q).lam, r.lam);
        end

        function testOutsideTheDocument(tc)
            m = pairOf();
            q = struct('oil', 'mil23699', 'T_oil', 90, 'class', 'low');
            w = m;
            w.alpha_n = 28;
            tc.verifyEqual(gbd.calc.film.micropitting(w, q).why, 'angle');
            w = m;
            w.n1 = 0;
            tc.verifyEqual(gbd.calc.film.micropitting(w, q).why, 'speed');
        end

        function testTheAdviceHelps(tc)
            % rough and slow: the film is too thin; the roughness the page names lets it pass
            S = gbd.calc.film.spec();
            in = gbd.calc.defaults(S);
            in.Ra_um = 1;
            while strcmp(checkOf(gbd.calc.film.compute(in), 'micropitting').state, 'pass') && in.n1_rpm > 10
                in.n1_rpm = 0.8 * in.n1_rpm;
            end
            out = gbd.calc.film.compute(in);
            gbd.calc.validateOut(out, S);
            c = checkOf(out, 'micropitting');
            tc.verifyEqual(c.state, 'finding');
            w = out.warnings(strcmp({out.warnings.code}, 'film_micropitting'));
            tc.assertNumElements(w, 1);
            tc.assertEqual(w.field, 'Ra_um');
            number = regexp(w.action_en, '0\.\d+', 'match', 'once');
            in.Ra_um = str2double(number);
            tc.verifyEqual(checkOf(gbd.calc.film.compute(in), 'micropitting').state, 'pass', w.action_en);
        end

        function testTheAssumedClassIsSaid(tc)
            % the class of the oil is an assumption until the user changes it, and the result says so
            S = gbd.calc.film.spec();
            in = gbd.calc.defaults(S);
            tc.verifyEqual(in.mp_class, 'low');
            out = gbd.calc.film.compute(in);
            low = checkOf(out, 'micropitting').limit;
            r = out.rows(strcmp({out.rows.id}, 'mp_limit'));
            tc.assertNumElements(r, 1);
            in.mp_class = 'high';
            high = gbd.calc.film.compute(in);
            tc.verifyLessThan(checkOf(high, 'micropitting').limit, low);
            other = high.rows(strcmp({high.rows.id}, 'mp_limit'));
            tc.verifyNotEqual(r.method_tr, other.method_tr);
        end

        function testFast(tc)
            m = pairOf();
            q = struct('oil', 'mil23699', 'T_oil', 90, 'class', 'low');
            c = gbd.calc.film.path(m);
            gbd.calc.film.micropitting(m, q, c);
            t = tic;
            for k = 1:50
                gbd.calc.film.micropitting(m, q, c);
            end
            tc.verifyLessThan(toc(t) / 50, 0.02);
        end
    end
end

function m = pairOf()
% A fast helical first stage with relieved tips.
m = struct('z1', 31, 'z2', 112, 'mn', 2, 'alpha_n', 20, 'beta', 15, 'b', 52, 'x1', 0, 'x2', 0, 'internal', false, ...
    'da1', [], 'da2', [], 'T1', 300, 'n1', 20000, 'K', 1, 'K_rest', 1.6, 'Ra', 0.3, 'relief', true, 'driver', 1);
end

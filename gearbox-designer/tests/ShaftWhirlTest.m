classdef ShaftWhirlTest < matlab.unittest.TestCase
    %SHAFTWHIRLTEST The whirl of a shaft with discs that tilt (gbd.calc.shaft.whirl), and of the
    %   propeller shaft of a design (gbd.calc.shaft.propWhirl) with its rows in the full check.
    %
    %   Independent checks: the frequency equation of a simply supported Timoshenko beam; results
    %   of the open rotor program ROSS 3.1 (Timbó et al., Journal of Open Source Software 5(48),
    %   2020, 2120) for a shaft with a disc at one end and a propeller at the other; the closed
    %   form of a massless shaft, whose tip gives way by the flexibilities of Shigley 10th ed.,
    %   Table A-9.

    methods (Test)

        function testBeamAlone(tc)
            % a hollow shaft of 75/45 mm and 1 m: 173.321 and 669.056 Hz by the frequency equation
            s = shaft([0, 1000], zeros(0, 4), [0, Inf; 1000, Inf]);
            [~, ~, w] = gbd.calc.shaft.whirl(s, 0);
            tc.verifyEqual(abs(w(1:4))' / 60, [173.321, 173.321, 669.056, 669.056], 'RelTol', 2e-4);
        end

        function testAgainstRoss(tc)
            % a disc of 8.6 kg at -60 mm, bearings at 0 and 300 mm, a propeller of 76.4 kg with
            % 15 kg·m² about its axis at 550 mm
            discs = [-60, 8.6, 0.035, 0.061; 550, 76.4, 7.5, 15];
            k = [5e7, 1e8, 1e9];
            bwd = [1403.02, 1531.62, 1677.26];          % rpm
            for j = 1:3
                [f, b] = gbd.calc.shaft.whirl(shaft([-60, 550], discs, [0, k(j); 300, k(j)]));
                tc.verifyEqual(b, bwd(j), 'RelTol', 2e-4);
                tc.verifyGreaterThan(f, 2 * b);
            end
            s = shaft([-60, 550], discs, [0, 1e8; 300, 1e8]);
            [~, ~, w] = gbd.calc.shaft.whirl(s, 0);
            tc.verifyEqual(abs(w(1:4))', [2342.64, 2342.64, 7893.25, 7893.25], 'RelTol', 2e-4);
            [~, ~, w] = gbd.calc.shaft.whirl(s, 1700);
            tc.verifyEqual(w(1:4)', [-1465.06, 3577.6, -7463.66, 8740.08], 'RelTol', 2e-4);
        end

        function testClosedFormOfAMasslessShaft(tc)
            % a slender shaft, whose shear is negligible: the tip gives way by F [m/N, 1/N, 1/(N·m)]
            [L, a] = deal(3, 2.5);                      % m
            [m, Id, Ip] = deal(76.4, 7.5, 15);
            EI = 205e9 * pi / 64 * (0.075^4 - 0.045^4);
            F = [a^2 * (L + a) / 3, a * (2 * L + 3 * a) / 6; a * (2 * L + 3 * a) / 6, (L + 3 * a) / 3] / EI;
            s = shaft([0, 5500], [5500, m, Id, Ip], [0, Inf; 3000, Inf]);
            s.rho = 1e-15;
            [f, b] = gbd.calc.shaft.whirl(s);
            speed = @(J) 30 / pi / sqrt(max(real(eig(F * diag([m, J])))));
            tc.verifyEqual([f, b], [speed(Id - Ip), speed(Id + Ip)], 'RelTol', 1e-3);
            % as a point it is the app's own model of the overhung propeller
            s.discs(3:4) = 0;
            [f, b] = gbd.calc.shaft.whirl(s);
            n = gbd.calc.shaft.critical('overhung', 75, 45, 3000, m, 2500, [], struct('E', 205e3, 'rho', 7.85e-6));
            tc.verifyEqual([f, b], [n, n], 'RelTol', 1e-3);
        end

        function testEveryArrangement(tc)
            for code = {'M0', 'M1', 'M2', 'M3', 'M4'}
                res = designCase(code{1});
                r = gbd.calc.shaft.propWhirl(res);
                P = gbd.arch.parts(res);
                p = P.shafts(strcmp({P.shafts.key}, 'prop'));
                tc.verifyFalse(r.missing, code{1});
                tc.verifyEqual([r.n, r.n_lim], [p.n, p.ref.n_lim], code{1});
                tc.verifyLessThan(r.n_bwd, p.ref.n_cr, code{1});
                tc.verifyLessThan(r.n_bwd, r.n_fwd, code{1});
                inside = r.n_bwd >= r.n && r.n_bwd <= r.n_max;
                tc.verifyEqual(r.away == 0, inside, code{1});
            end
        end

        function testRowsOfTheFullCheck(tc)
            only = struct('only', {{'prop_whirl', 'prop_whirl_back'}});
            res = designCase('M1');
            r = gbd.calc.shaft.propWhirl(res);
            A = gbd.audit.run(res, only);
            a = A.rows(strcmp({A.rows.id}, 'prop_whirl'));
            b = A.rows(strcmp({A.rows.id}, 'prop_whirl_back'));
            tc.verifyEqual([a.value, a.limit], [r.n_fwd, r.n_lim], 'RelTol', 1e-12);
            tc.verifyEqual(a.state, wanted(r));
            % a heavier propeller takes the critical speed down: first the margin is not certain, then it is gone
            seen = {};
            for m = 2 .^ (1:8)
                heavy = res;
                heavy.R.in.m_prop = m * res.R.in.m_prop;
                r2 = gbd.calc.shaft.propWhirl(heavy);
                A = gbd.audit.run(heavy, struct('only', {{'prop_whirl'}}));
                tc.verifyEqual(A.rows.state, wanted(r2), sprintf('mass x %d', m));
                if strcmp(A.rows.state, 'not_evaluated')
                    tc.verifySubstring(A.rows.reason_en, 'not certain');
                    tc.verifySubstring(A.rows.reason_en, '4_PERVANE.bat');
                    tc.verifyEqual(A.rows.value, r2.n_fwd, 'RelTol', 1e-12);
                end
                seen{end + 1} = A.rows.state; %#ok<AGROW>
            end
            tc.verifyTrue(all(ismember({'not_evaluated', 'fail'}, seen)), strjoin(seen, ' '));
            tc.verifyEqual({b.state, b.cause}, {'info', 'company'});
            tc.verifyEqual(b.value, r.away, 'RelTol', 1e-12);
            % without the propeller's inertia: no value, and the reason
            res.R.in.Ip_prop = NaN;
            r = gbd.calc.shaft.propWhirl(res);
            tc.verifyTrue(r.missing);
            tc.verifyTrue(all(isnan([r.n_fwd, r.n_bwd, r.away])));
            A = gbd.audit.run(res, only);
            tc.verifyEqual({A.rows.state}, {'not_evaluated', 'not_evaluated'});
            tc.verifySubstring(A.rows(1).reason_en, 'moment of inertia');
        end

        function testBearingsAreSprings(tc)
            % the force that the rollers of a bearing give back when the shaft moves by x: each roller by its part of the way
            res = designCase('M1');
            P = gbd.arch.parts(res);
            picks = gbd.calc.bearing.designSets(res);
            r = gbd.calc.shaft.propWhirl(res);
            ends = {'prop_roller_in', 'prop_roller_out'};
            for i = 1:2
                on = strcmp({P.bearings.key}, ends{i});
                b = P.bearings(on);
                s = gbd.calc.bearing.springLaw(b, picks(on).values, res.R.in.shaft_E);
                F = max(b.F(:, 2));
                x = F / s.k;
                part = x * cos(2 * pi * (0:s.count - 1) / s.count);
                part = part(part > 0);
                Q = 35948 * s.l_w^(8 / 9) * part.^(10 / 9);                             % ISO 16281:2025, (42) and (43)
                tc.verifyEqual(sum(Q .* part / x), F, 'RelTol', 1e-9);
                tc.verifyEqual(r.k(i), s.k);
            end
            b = P.bearings(strcmp({P.bearings.key}, 'prop_QJ'));
            s = gbd.calc.bearing.springLaw(b, picks(strcmp({P.bearings.key}, 'prop_QJ')).values, res.R.in.shaft_E);
            tc.verifyEqual(s.K * (max(b.F(:, 3)) / s.k)^s.power, max(b.F(:, 3)), 'RelTol', 1e-9);
        end

    end
end

function s = shaft(x, discs, supports)
s = struct('x', x, 'd_o', 75, 'd_i', 45, 'E', 205e3, 'nu', 0.29, 'rho', 7.85e-6, 'discs', discs, 'supports', supports);
end

function w = wanted(r)
% The state of the row: below the limit it fails, and as long as the housing could take the margin away it is not certain.
words = {'fail', 'not_evaluated', 'pass'};
w = words{1 + (r.n_fwd >= r.n_lim) + (r.n_fwd >= max(r.n_lim, r.n_sure))};
end

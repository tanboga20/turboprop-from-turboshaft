classdef SliceLifeTest < matlab.unittest.TestCase
    %SLICELIFETEST The life of roller bearings with tilt, clearance and hot oil (ISO 16281:2025).
    %
    %   ISO 16281 gives no worked example. The checks are therefore: a second calculation, written
    %   here from the formulas in another way (own below: roller by roller, the balance found by
    %   halving, several positions of the rollers); the limit without tilt and clearance, where the
    %   rating of ISO 281 has to come out; the load of the most loaded roller, which has a closed
    %   integral; and what the design, its pages, its part list and its drawings do with the life.

    properties
        Study                       % the T700 study
    end

    methods (TestClassSetup)
        function design(tc)
            tc.Study = cachedRun(gbd.accept.inputsOf('study_t700'));
        end
    end

    methods (Test)

        function testRatingOfISO281IsTheLimit(tc)
            % straight rollers, no tilt, no clearance, no factor for the edges, no λν: a million
            % turns under a load as large as C. The two standards spread the load in their own
            % ways, so C comes out within 4 %; the life falls with the fourth power of the load
            % (ISO 281 has 10/3)
            b = planet();
            q = struct('F', 10000, 'share', 1, 'n', 1e6 / 60, 'tilt', 0, 'gap', 0, 'kappa', NaN, 'e_C', 0.5);
            L = own(b, q, struct('relief', false, 'edge', false, 'lambda', 1));
            tc.verifyEqual(L^(1 / 4) * q.F / b.C, 1, 'RelTol', 0.04);
            q.F = 20000;
            tc.verifyEqual(L / own(b, q, struct('relief', false, 'edge', false, 'lambda', 1)), 16, 'RelTol', 0.01);
        end

        function testHeatTakesFromTheRating(tc)
            % ISO 281: the life of roller bearings goes with C^(10/3); one factor for each load
            q = struct('F', [9000, 5000], 'share', [0.3, 0.7], 'n', 3000, 'tilt', 0.2e-3, 'gap', 0.02, 'kappa', 0.6, 'e_C', 0.5);
            a = gbd.calc.bearing.sliceLife(planet(), q);
            q.ft = [0.9, 1];
            b = gbd.calc.bearing.sliceLife(planet(), q);
            tc.verifyEqual(b.Lnm_step ./ a.Lnm_step, [0.9^(10 / 3), 1], 'RelTol', 1e-8);
            tc.verifyEqual(b.Lnm_h, 1 / sum(q.share ./ b.Lnm_step), 'RelTol', 1e-8);
        end

        function testAgreesWithASecondCalculation(tc)
            % both kinds of support, short and long rollers, with and without tilt, clearance, oil
            short = struct('D_w', 12, 'D_pw', 62.5, 'Z', 13, 'L_w', 13, 'C', 64000, 'C_u', 9000, 'load_on', 'outer');
            long = planet();
            for b = [short, long]
                for c = [0 0 NaN; 0.3e-3 0 NaN; 0 0.03 NaN; 0.2e-3 0.02 NaN; 0 0 0.6; 0.2e-3 0.02 0.6; 0.8e-3 0.04 2].'
                    q = struct('F', b.C ./ [6, 10], 'share', [0.2, 0.8], 'n', 3000, 'tilt', c(1), 'gap', c(2), ...
                        'kappa', c(3), 'e_C', 0.5);
                    L = gbd.calc.bearing.sliceLife(b, q);
                    tc.verifyTrue(L.ok);
                    tc.verifyEqual(L.Lnm_h, own(b, q), 'RelTol', 0.05, sprintf('%s %s', b.load_on, mat2str(c, 3)));
                end
            end
        end

        function testMostLoadedRoller(tc)
            % rings that only move against each other: the load of a roller goes with
            % cos^(10/9), so the largest one is F/Z over the mean of cos^(19/9) round the bearing
            b = planet();
            b.Z = 40;                       % many rollers, so that the sum is the integral
            q = struct('F', 20000, 'share', 1, 'n', 1000, 'tilt', 0, 'gap', 0, 'kappa', NaN, 'e_C', 0.5, 'relief', false);
            L = gbd.calc.bearing.sliceLife(b, q);
            J = integral(@(x) cos(x).^(19 / 9), -pi / 2, pi / 2) / (2 * pi);
            tc.verifyEqual(L.q_max * b.L_w, q.F / (b.Z * J), 'RelTol', 0.005);
            tc.verifyEqual(L.rollers, 19);     % the two at 90° do not carry
        end

        function testCaseWorkedOutByHand(tc)
            % no tilt, no clearance, straight rollers: 1 + 1.692 + 0.962 + 0.263 rollers carry, so
            % the largest load is F/3.918 = 3829 N; the slices add up to 6350 million revolutions
            b = struct('D_w', 7, 'D_pw', 44, 'Z', 16, 'L_w', 45, 'C', 120000, 'C_u', NaN, 'load_on', 'inner');
            q = struct('F', 15000, 'share', 1, 'n', 5500, 'tilt', 0, 'gap', 0, 'kappa', NaN, 'e_C', 0.5, 'relief', false);
            L = gbd.calc.bearing.sliceLife(b, q);
            tc.verifyEqual(L.q_max, 85.1, 'RelTol', 0.002);
            tc.verifyEqual(L.L10r_h, 19250, 'RelTol', 0.002);
            q.F = 0;
            tc.verifyGreaterThan(gbd.calc.bearing.sliceLife(b, q).L10r_h, 1e15);
        end

        function testTiltAndClearanceShortenTheLife(tc)
            b = planet();
            q = struct('F', 15400, 'share', 1, 'n', 5500, 'tilt', 0, 'gap', 0, 'kappa', NaN, 'e_C', 0.5);
            life = @(tilt, gap) gbd.calc.bearing.sliceLife(b, setfield(setfield(q, 'tilt', tilt), 'gap', gap)).L10r_h; %#ok<SFLD>
            tc.verifyLessThan(diff(arrayfun(@(t) life(t, 0.01), (0:5) * 2e-4)), 0);
            tc.verifyLessThan(diff(arrayfun(@(g) life(1e-4, g), (0:5) * 0.02)), 0);
            q.tilt = 3e-4;                  % straight rollers carry on their edges
            q.relief = false;
            tc.verifyLessThan(gbd.calc.bearing.sliceLife(b, q).L10r_h, 0.8 * life(3e-4, 0));
        end

        function testEffects(tc)
            b = planet();
            q = struct('F', [15400, 8000], 'share', [0.1, 0.9], 'n', 5500, 'tilt', [2.5e-4, 1.7e-4], 'gap', 0.024, ...
                'kappa', 0.5, 'e_C', 0.5, 'rest', 1e-4);
            e = gbd.calc.bearing.sliceEffects(b, q, 8000);
            life = @(q) gbd.calc.bearing.sliceLife(b, q).Lnm_h;
            tc.verifyEqual(e.life, life(q), 'RelTol', 1e-9);
            for c = {'tilt', 'tilt', 0; 'gap', 'gap', 0; 'oil', 'kappa', NaN}.'
                one = q;
                one.(c{2}) = c{3};
                tc.verifyEqual(e.without.(c{1}), life(one), 'RelTol', 1e-9, c{1});
                tc.verifyGreaterThan(e.factor.(c{1}), 1, c{1});
            end
            x = [e.factor.tilt, e.factor.gap, e.factor.oil];
            tc.verifyEqual(e.factor.(e.worst), max(x));
            tc.verifyGreaterThan(e.ideal, max([e.without.tilt, e.without.gap, e.without.oil]));
            % at the largest tilt the life is the one asked for
            most = q;
            most.tilt = q.tilt - q.rest + e.tilt_most;
            tc.verifyEqual(life(most), 8000, 'RelTol', 1e-3);
            % no tilt is small enough for a life that cannot be reached, and 4' is the most
            tc.verifyEqual(gbd.calc.bearing.sliceEffects(b, q, 1e9).tilt_most, NaN);
            e = gbd.calc.bearing.sliceEffects(b, q, 1);
            tc.verifyEqual(e.tilt_most + 1.5e-4, deg2rad(4 / 60), 'RelTol', 1e-6);
        end

        function testRollersOfACatalogueBearing(tc)
            % the published static rating comes back, and the raceways of two NU bearings of the
            % maker's page (NU 210: 59.5 and 81.5 mm, NU 308: 52 and 80 mm) within 5 %
            for c = [50 90 69500; 40 90 78000].'
                b = gbd.calc.bearing.rollerSize(c(1), c(2), 1, c(3));
                tc.verifyEqual(44 * (1 - b.D_w / b.D_pw) * b.Z * b.L_w * b.D_w, c(3), 'RelTol', 1e-9);
                tc.verifyLessThan(b.Z * b.D_w, pi * b.D_pw);
                tc.verifyEqual(b.load_on, 'outer');
            end
            b = gbd.calc.bearing.rollerSize(50, 90, 1, 69500);
            tc.verifyEqual([b.D_pw - b.D_w, b.D_pw + b.D_w], [59.5, 81.5], 'RelTol', 0.05);
            b = gbd.calc.bearing.rollerSize(40, 90, 1, 78000);
            tc.verifyEqual([b.D_pw - b.D_w, b.D_pw + b.D_w], [52, 80], 'RelTol', 0.05);
        end

        function testShareOfTheWindUp(tc)
            % the planet between the springs of its two meshes and of its bearing: the bearing
            % takes no more of the tilt of the pin than the 0.7 of gbd.arch.stage.rollerCase
            s = stageOf(tc.Study);
            c = s.ref.brg.slice;
            mesh = 2 * 17e3 * cosd(20)^2 * s.b^3 / 12;      % N mm/rad, 17 N/(mm µm) a mesh
            q = c.q;
            q.F = max(q.F);
            q.share = 1;
            wind = c.wind_up;
            x = fzero(@(x) mesh * (1 - x) * wind - moment(c.b, q, x * wind), [0, 1]);
            tc.verifyGreaterThan(x, 0.5);
            tc.verifyLessThanOrEqual(x, c.share);
        end

        function testTheDesignHoldsBothLives(tc)
            s = stageOf(tc.Study);
            g = s.ref.brg;
            in = s.in;
            tc.verifyGreaterThanOrEqual([g.L10_mission, g.L_nm], [in.L10_req, in.L10_req]);
            tc.verifyLessThan(g.L_nm, g.L10r);
            % the clearance is wider than the smallest one by the tolerances of pin and bore
            it4 = gbd.std.iso286.it(g.d_pin, 'IT4') + gbd.std.iso286.it(g.D_or, 'IT4');
            tc.verifyEqual(diff(g.slice.play_um), it4, 'AbsTol', 1e-9);
            % the checks of the step and its rows
            E = tc.Study.trace(strcmp({tc.Study.trace.id}, 'layout.bearings'));
            c = E.checks(strcmp({E.checks.quantity}, 'L_nm'));
            tc.verifyEqual(c.value, g.L_nm, 'RelTol', 1e-9);
            tc.verifyTrue(c.pass);
        end

        function testOneClearanceEverywhere(tc)
            % the life, the thermal page, the part list and the drawings read the same clearance
            res = tc.Study;
            g = stageOf(res).ref.brg;
            play = g.slice.play_um;
            T = gbd.calc.thermal.designSets(res);
            t = T(1).values.bearings;
            row = t(strcmp(t.type, 'planet'), :);
            tc.verifyEqual([row.Slo_um(1), row.Shi_um(1)], play, 'AbsTol', 0.1);
            P = gbd.cad.partPlan(res);
            r = P.parts(startsWith({P.parts.id}, 'planet_rollers'));
            tc.verifyEqual(r(1).bearing.wants.play_um, play);
            tc.verifyEqual(r(1).bearing.wants.D_w, g.D_w - play(1) / 2000, 'AbsTol', 1e-9);
            for lang = {'tr', 'en'}
                text = gbd.cad.plan.wantsText(r(1).bearing, lang{1});
                tc.verifySubstring(text{1}, gbd.ui.fmt(play(2), lang{1}, 'Significant', 2));
            end
            b = P.parts(startsWith({P.parts.id}, 'brg_'));
            for k = 1:numel(b)
                tc.verifyEqual(b(k).bearing.wants.accuracy, 'P5');
                tc.verifyEqual(b(k).bearing.wants.clearance, char(res.params.brg_class));
            end
            % the raceways of the pin and of the planet, with the tolerance the clearance counts on
            for c = {'pin', 'pin', 'h4'; 'gear', 'planet', 'H4'}.'
                p = P.parts(find(strcmp({P.parts.kind}, c{1}) & contains({P.parts.id}, c{2}), 1));
                D = gbd.cad.drw.proposals(gbd.cad.drw.seatBearings(p, P, res));
                f = D.fits(contains(string({D.fits.ruleId}), 'raceway'));
                tc.assertNotEmpty(f, c{2});
                tc.verifyEqual(char(f(1).class), c{3});
            end
        end

        function testPlanetsKeepTheirPlay(tc)
            % in the bad corner of the thermal page the planet bearing with the smallest clearance
            % still has some left: no preload. The 5 µm of the inputs are not enough for that, so
            % the app grinds it to more (gbd.size.running)
            D = gbd.calc.thermal.designSets(gbd.size.withRunning(tc.Study));
            in = gbd.calc.defaults(gbd.calc.thermal.spec());
            for f = fieldnames(D(1).values).'
                in.(f{1}) = D(1).values.(f{1});
            end
            out = gbd.calc.thermal.compute(in).data();
            T = out(2).T;
            k = cellfun(@(c, n) strcmp(c{2}, 'Clearance left in the bearings') && startsWith(n{2}, 'Planet'), ...
                T.kind, T{:, 2});
            tc.assertTrue(any(k));
            tc.verifyGreaterThan(T.worst(k), 0);
        end

        function testPlanetaryPage(tc)
            % the page finds the life of the design, and leaves it out without a clearance
            res = tc.Study;
            S = gbd.calc.planetary.spec();
            in = gbd.calc.defaults(S);
            D = gbd.calc.planetary.designSets(res);
            for f = fieldnames(D(1).values).'
                in.(f{1}) = D(1).values.(f{1});
            end
            o = gbd.calc.planetary.compute(in);
            gbd.calc.validateOut(o, S);
            g = stageOf(res).ref.brg;
            % the page takes the f_c of these rollers, the design the least one, 88: the lives differ by it,
            % with the fourth power (a slice wears with q^4.5, the bearing lives with damage^(-8/9)). The
            % carrier of this design is no steel: the page has to wind it up as far as the design does
            tc.assertTrue(isfield(res.R.in, 'carrier_E'));
            tc.verifyEqual(in.Ec_MPa, res.R.in.carrier_E);
            tc.verifyEqual(rowOf(o, 'psi'), 1000 * g.slice.tilt, 'RelTol', 1e-6);
            k = (rowOf(o, 'C') / g.C)^4;
            tc.verifyGreaterThanOrEqual(k, 1);
            tc.verifyEqual(rowOf(o, 'L10r'), g.L10r * k, 'RelTol', 1e-3);
            tc.verifyEqual(rowOf(o, 'Lnm'), g.L_nm * k, 'RelTol', 1e-3);
            tc.verifyTrue(any(strcmp({o.checks.id}, 'Lnm')));
            % the headline counts the shorter of the two lives
            in.case_tilt_mrad = 0.8;
            o = gbd.calc.planetary.compute(in);
            gbd.calc.validateOut(o, S);
            tc.verifyLessThan(o.headline.value, 1);
            tc.verifyEqual(o.headline.value, rowOf(o, 'Lnm') / in.L10req_h, 'RelTol', 1e-9);
            in.play_um = [];
            o = gbd.calc.planetary.compute(in);
            tc.verifyFalse(any(strcmp({o.rows.id}, 'Lnm')));
            tc.verifyFalse(any(strcmp({o.checks.id}, 'Lnm')));
        end

        function testBearingPage(tc)
            % one of the three inputs gives the life with tilt and clearance; the shorter life counts
            S = gbd.calc.bearing.spec();
            in = gbd.calc.defaults(S);
            in.brg_type = 'cyl_roller';
            before = gbd.calc.bearing.compute(in);
            in.gap_um = 50;
            in.shaft_tilt_mrad = 0.5;
            after = gbd.calc.bearing.compute(in);
            tc.verifyGreaterThan(numel(after.rows), numel(before.rows));
            gbd.calc.validateOut(after, S);
        end
    end
end

% ---------------------------------------------------------------- the second calculation

function b = planet()
% The rollers of the T700's planet bearing as it was before this calculation.
b = struct('D_w', 6.98625, 'D_pw', 43.63875, 'Z', 16, 'L_w', 44.8, 'C', 120247, 'C_u', 0, 'load_on', 'inner');
b.C_u = 44 * (1 - b.D_w / b.D_pw) * b.Z * b.L_w * b.D_w / 8.2;
end

function h = own(b, q, how)
% The modified life [h] by ISO 16281:2025, written a second time.
if nargin < 3
    how = struct('relief', true, 'edge', true, 'lambda', 0.83);
end
rate = 0;
for k = 1:numel(q.F)
    rate = rate + q.share(k) / sum(q.share) / lifeAt(b, q, q.F(k), how);
end
h = 1 / rate;
end

function h = lifeAt(b, q, F, how)
n = 61;
[P, x] = loadsAt(b, q, F, q.tilt(1), how, n);
if how.edge
    for k = 1:n
        P(k, :) = P(k, :) * (1 - 0.01 / log(1.985 * max(abs(x(k)), 1e-9) / b.L_w));
    end
end
r = b.D_w / b.D_pw;
c = 1.038 * ((1 - r) / (1 + r))^(143 / 108);
qi = b.C / (how.lambda * 0.378 * b.Z) * (1 + c^4.5)^(2 / 9) / n^(7 / 9);
qe = b.C / (how.lambda * 0.364 * b.Z) * (1 + c^-4.5)^(2 / 9) / n^(7 / 9);
[ei, ee] = deal(4, 4.5);
if strcmp(b.load_on, 'inner')
    [ei, ee] = deal(4.5, 4);
end
sum_ = 0;
for k = 1:n
    Mi = mean(P(k, :).^ei)^(1 / ei);
    Me = mean(P(k, :).^ee)^(1 / ee);
    d = (Mi / qi)^4.5 + (Me / qe)^4.5;
    if ~isnan(q.kappa)
        z = (1.038 * qi / qe)^4.5;
        Ps = 0.323 * b.Z * n * ((Mi^4.5 + z * Me^4.5) / (1 + z))^(2 / 9);
        d = d * aISO(q.kappa, q.e_C * b.C_u / Ps)^(-9 / 8);
    end
    sum_ = sum_ + d;
end
h = sum_^(-8 / 9) * 1e6 / (60 * q.n);
end

function a = aISO(kappa, x)
% ISO 281:2007, (34) to (36), radial roller bearings.
if kappa < 0.4
    c = [1.3993, 0.054381];
elseif kappa < 1
    c = [1.2348, 0.19087];
else
    c = [1.2348, 0.071739];
end
u = 1 - (1.5859 - c(1) / min(kappa, 4)^c(2)) * x^0.4;
a = 50;
if u > 0
    a = min(50, 0.1 * u^(-9.185));
end
end

function [P, x, where] = loadsAt(b, q, F, tilt, how, n)
% The load of n slices of the rollers at five positions of the cage, which each carry F.
x = ((1:n) - 0.5) / n * b.L_w - b.L_w / 2;
cut = zeros(1, n);
if how.relief && b.L_w <= 2.5 * b.D_w
    cut = 0.00035 * b.D_w * log(1 ./ (1 - (2 * x / b.L_w).^2));
elseif how.relief
    u = max(2 * abs(x) - b.L_w + 2.5 * b.D_w, 0) / (2.5 * b.D_w);
    cut = 0.0005 * b.D_w * log(1 ./ (1 - u.^2));
end
[P, where] = deal([]);
for start = (0:4) / 5
    ang = 2 * pi * ((0:b.Z - 1) + start) / b.Z;
    lo = 0;
    hi = 1;
    for step = 1:50
        shift = (lo + hi) / 2;
        near = shift * cos(ang) - q.gap / 2 + x.' .* tan(atan(tan(tilt) * cos(ang))) - 2 * cut.';
        L = 35948 * b.L_w^(8 / 9) / n * max(near, 0).^(10 / 9);
        if sum(L * cos(ang).') > F
            hi = shift;
        else
            lo = shift;
        end
    end
    P = [P, L]; %#ok<AGROW>
    where = [where, ang]; %#ok<AGROW>
end
end

function M = moment(b, q, tilt)
% The moment with which the bearing stands against a tilt [N mm].
how = struct('relief', true, 'edge', true, 'lambda', 0.83);
[P, x, where] = loadsAt(b, q, q.F, tilt, how, 61);
M = sum((x * P) .* cos(where)) / 5;
end

function s = stageOf(res)
A = gbd.arch.parts(res);
s = A.planetary(1);
end

function v = rowOf(o, id)
v = o.rows(strcmp({o.rows.id}, id)).value;
end

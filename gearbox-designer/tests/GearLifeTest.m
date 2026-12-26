classdef GearLifeTest < matlab.unittest.TestCase
%GEARLIFETEST The life factors of the gears over a mission (gbd.std.iso6336, gbd.arch.stage).
%   The hand calculations use numbers of their own. They read the points of the life curves
%   of ISO 6336-2:2019, Table 5 and ISO 6336-3:2019, Table 3, typed here a second time, and
%   the damage sum of ISO 6336-6:2019, Formulas (1) to (5). The tests check
%     - the points of the curves and the straight lines between them;
%     - a mission whose damage comes from one step, with every number of the way written out;
%     - the damage sum of missions on every part of the curves, summed here independently;
%     - the load cycles of the gears of a planetary stage and of a parallel one;
%     - the rating with these factors against legacy iso6336_lite with the same factors, and
%       the values at the full torque beside them;
%     - the inputs without a mission, which keep the rating at the full torque.

    properties (Constant)
        % the points of the tables: part, steel, load cycles, life factors
        Table = {
            'flank', 'case',      [1e5 5e7 1e10],  [1.6 1 0.85]
            'flank', 'nitrided',  [1e5 2e6 1e10],  [1.3 1 0.85]
            'root',  'case',      [1e3 3e6 1e10],  [2.5 1 0.85]
            'root',  'nitrided',  [1e3 3e6 1e10],  [1.6 1 0.85]}
    end

    methods (Test)
        function testCurvesGoThroughTheTables(tc)
            for row = GearLifeTest.Table.'
                [part, steel, N, Z] = row{:};
                name = [part ' ' steel];
                tc.verifyEqual(gbd.std.iso6336.lifeFactor(N, part, steel), Z, 'RelTol', 1e-12, name);
                tc.verifyEqual(gbd.std.iso6336.lifeFactor([0 N(1) / 10], part, steel), Z([1 1]), name);
                % between the points a straight line on log-log axes
                mid = sqrt(N(1:2) .* N(2:3));
                tc.verifyEqual(gbd.std.iso6336.lifeFactor(mid, part, steel), sqrt(Z(1:2) .* Z(2:3)), ...
                    'RelTol', 1e-12, name);
                % and the way back
                tc.verifyEqual(gbd.std.iso6336.lifeCycles(Z, part, steel), N, 'RelTol', 1e-9, name);
                tc.verifyEqual(gbd.std.iso6336.lifeCycles([Z(1) * 1.01, 0], part, steel), [0 Inf], name);
            end
            tc.verifyError(@() gbd.std.iso6336.lifeCurve('flank', 'bronze'), 'gbd:std:life');
        end

        function testHandCalculation(tc)
            % A gear with 2e9 load cycles in its life, a tenth of them at the full torque and
            % the rest at 36 % of it.
            %   Flank, case-carburized. The stress of the second step is sqrt(0.36) = 0.6 of
            %   the first. The last line of the curve falls from 1 at 5e7 to 0.85 at 1e10:
            %   N ~ s^-p with p = ln 200/ln(1/0.85) = 5.298317/0.162519 = 32.6012. A cycle of
            %   the second step does 0.6^32.6012 = 5.9e-8 of the damage of one of the first,
            %   so only the 2e8 cycles of the first count:
            %   Z_NT = (5e7/2e8)^(1/32.6012) = exp(-1.386294/32.6012) = 0.958369
            %   Root. The stress follows the torque, p = ln(1e10/3e6)/ln(1/0.85) =
            %   8.111728/0.162519 = 49.9125:
            %   Y_NT = (3e6/2e8)^(1/49.9125) = exp(-4.199705/49.9125) = 0.919301
            Z = gbd.std.iso6336.missionFactor(2e9, [0.1 0.9], [1 0.36], 'flank', 'case');
            Y = gbd.std.iso6336.missionFactor(2e9, [0.1 0.9], [1 0.36], 'root', 'case');
            tc.verifyEqual([Z Y], [0.958369 0.919301], 'AbsTol', 1e-6);
            tc.verifyEqual(gbd.std.iso6336.lifeCycles(Z, 'flank', 'case'), 2e8, 'RelTol', 1e-5);
            % the same gear at the full torque for its whole life
            tc.verifyEqual(gbd.std.iso6336.lifeFactor(2e9, 'flank', 'case'), 0.893015, 'AbsTol', 1e-6);
        end

        function testDamageSumIsOne(tc)
            % on every part of the curves, with steps on both sides of the knee, the damage
            % summed here from the typed tables
            missions = {1e10, [1 28 1], [1 0.5 0.3]; 3e8, [0.2 0.3 0.5], [1 0.8 0.6]; ...
                4e6, [0.5 0.5], [1 0.9]; 6e4, [0.05 0.95], [1 0.7]; 1e9, [0.001 0.999], [1.8 1]};
            for row = GearLifeTest.Table.'
                [part, steel, N, Z] = row{:};
                for m = missions.'
                    [n, t, T] = m{:};
                    a = T;
                    if strcmp(part, 'flank')
                        a = sqrt(T);
                    end
                    x = gbd.std.iso6336.missionFactor(n, t, T, part, steel);
                    name = sprintf('%s %s, %g cycles', part, steel, n);
                    if x * max(a) > Z(1) * (1 - 1e-9)          % the static value bounds it
                        tc.verifyEqual(x * max(a), Z(1), 'RelTol', 1e-9, name);
                        tc.verifyLessThanOrEqual(damage(x * a, n * t / sum(t), N, Z), 1 + 1e-6, name);
                    else
                        tc.verifyEqual(damage(x * a, n * t / sum(t), N, Z), 1, 'RelTol', 1e-9, name);
                    end
                end
            end
            % one step at the full torque is the curve itself, and a pause does no damage
            f = @(varargin) gbd.std.iso6336.missionFactor(varargin{:}, 'flank', 'case');
            tc.verifyEqual(f(1e9, 1, 1), gbd.std.iso6336.lifeFactor(1e9, 'flank', 'case'), 'RelTol', 1e-12);
            tc.verifyEqual(f(1e9, [0.5 0.5], [1 0]), f(5e8, 1, 1), 'RelTol', 1e-12);
            tc.verifyEqual(f(0, 1, 1), 1.6, 'RelTol', 1e-12);
            % many gears at once: the factor of each alone
            for row = GearLifeTest.Table.'
                [part, steel] = row{1:2};
                n = [0; 10.^(2:0.25:12).'];
                g = @(n) gbd.std.iso6336.missionFactor(n, [1 28 1], [1 0.8 0.3], part, steel);
                tc.verifyEqual(g(n), arrayfun(g, n), 'RelTol', 1e-12);
            end
            tc.verifyError(@() f(1e9, [0.5 0.5], [0 0]), 'gbd:std:mission');
            tc.verifyError(@() f(1e9, [1.5 -0.5], [1 1]), 'gbd:std:mission');
        end

        function testLoadCyclesOfEachGear(tc)
            % z_s = 30, z_p = 30, z_r = 90, four planets, the sun at 4,000 rpm: the carrier
            % turns at 1,000 rpm. In a minute a tooth of the sun meets 4 planets in each of
            % 3,000 turns, one of a planet turns 3,000 times past each mate, one of the ring
            % meets 4 planets in each of 1,000 turns of the carrier.
            in = exampleInputs();
            in.L10_req = 2000;
            life = gbd.arch.stage.planetLife(30, 30, 90, 4, 4000, in);
            tc.verifyEqual(life.n, [12000 3000 4000] * 60 * 2000, 'RelTol', 1e-12);
            tc.verifyEqual(life.steel, {'case', 'case', 'nitrided'});
            tc.verifyEqual(life.basis, 'mission');
            for k = 1:3
                tc.verifyEqual(life.Z(k), gbd.std.iso6336.missionFactor(life.n(k), in.mission(:, 1), ...
                    in.mission(:, 2), 'flank', life.steel{k}));
                tc.verifyEqual(gbd.std.iso6336.lifeFactor(life.nF(k), 'root', life.steel{k}), life.Y(k), 'RelTol', 1e-9);
            end
            % the rows of many designs are those of each alone
            many = gbd.arch.stage.planetLife([30; 39], [30; 31], [90; 101], [4; 5], [4000; 6000], in);
            one = gbd.arch.stage.planetLife(39, 31, 101, 5, 6000, in);
            tc.verifyEqual([many.Z; many.Y], [life.Z; one.Z; life.Y; one.Y], 'RelTol', 1e-12);
            % a parallel pair: the wheel turns z1/z2 as often as the pinion, and a gear with
            % two mates meets both in one turn
            one = gbd.arch.stage.parallelSize(30, 90, 500, 6000, in, 'helical', NaN, [1 1]);
            two = gbd.arch.stage.parallelSize(30, 90, 500, 6000, in, 'helical', NaN, [2 1]);
            tc.verifyEqual(one.life.n, [6000 2000] * 60 * 2000, 'RelTol', 1e-12);
            tc.verifyEqual(two.life.n, [12000 2000] * 60 * 2000, 'RelTol', 1e-12);
        end

        function testRatingTakesTheFactorOfEachGear(tc)
            in = studyInputs();
            [Ts, ns] = deal(2000, 6000);
            s = gbd.arch.stage.planetStage(39, 31, 101, 5, 2.25, 56, Ts, ns, in);
            old = planet_stage(39, 31, 101, 5, 2.25, 56, Ts, ns, in);
            tc.verifyGreaterThan([s.life.Z s.life.Y], 0.85);
            % the planet is gear 1 of the mesh with the sun, the ring gear 2 of the other
            tc.verifyEqual([s.r_sp.S_H1 s.r_sp.S_H2], [old.r_sp.S_H1 old.r_sp.S_H2] .* s.life.Z([2 1]) / 0.85, 'RelTol', 1e-12);
            tc.verifyEqual([s.S_F_sun s.S_F_planet_sp], [old.S_F_sun old.S_F_planet_sp] .* s.life.Y([1 2]) / 0.85, 'RelTol', 1e-12);
            tc.verifyEqual(s.r_pr.S_H, min(old.r_pr.S_H1 * s.life.Z(2), old.r_pr.S_H2 * s.life.Z(3)) / 0.85, 'RelTol', 1e-12);
            tc.verifyEqual([s.S_F_planet_pr s.S_F_ring], [old.S_F_planet_pr old.S_F_ring] .* s.life.Y([2 3]) / 0.85, 'RelTol', 1e-12);
            % the static check and the bearing stay
            tc.verifyEqual({s.rs_sp, s.rs_pr, s.brg}, {old.rs_sp, old.rs_pr, old.brg});
            % the value at the full torque for the whole life is that of the run without a mission
            full = gbd.arch.stage.fullRating(s.r_sp, s.life, [2 1]);
            tc.verifyEqual([full.S_H1 full.S_H2 full.S_H full.S_F1 full.S_F2], ...
                [old.r_sp.S_H1 old.r_sp.S_H2 old.r_sp.S_H old.r_sp.S_F1 old.r_sp.S_F2], 'RelTol', 1e-12);
        end

        function testLargeTeethTakeTheSizeFactor(tc)
            % above a module of 5 mm the root strength falls (ISO 6336-3:2019, Table 5: 0.99 at
            % 6 mm, 0.97 at 8 mm); the sizing takes it and the calculation step shows it
            tc.verifyEqual(gbd.calc.shared.sizeFactor([1.25 5 6 8 25 40]), [1 1 0.99 0.97 0.8 0.8], 'AbsTol', 1e-12);
            for code = {'M1', 'M3'}
                res = designCase(code{1});
                S = res.params;
                if strcmp(code{1}, 'M1')        % its planet bearings live 690 h with these teeth
                    S.L10_req_h = 500;
                    res = gbd.run(S);
                end
                % the lightest design that still fits together with a second stage of 6 mm
                [~, order] = sort(arrayfun(@(L) L.key.mass, res.R.designs));
                for k = order
                    ch = gbd.arch.choice(res, res.R.designs(k), '');
                    ch.stage(2).mn = 6;
                    own = gbd.run(S, 'Choice', ch, 'OwnSizes', false);
                    if own.ok
                        break
                    end
                end
                tc.assertTrue(own.ok, own.message_en);
                P = gbd.arch.parts(own);
                if strcmp(code{1}, 'M1')        % the sun and a planet
                    [m, tag] = deal(P.planetary, '1,sp');
                    r = m.ref.r_sp;
                else                            % the pinion of the second stage
                    m = P.meshes(find([P.meshes.mn] == 6, 1));
                    tag = '3';
                    r = m.ref.r;
                    plain = iso6336_lite(m.ref.g, m.T1, m.n1, m.f);      % without the factor
                    tc.verifyEqual([r.S_F1 r.S_F2], 0.99 * [plain.S_F1 plain.S_F2], 'RelTol', 1e-9);
                    tc.verifyEqual([r.S_H1 r.S_H2], [plain.S_H1 plain.S_H2], 'RelTol', 1e-9);
                end
                e = own.trace(strcmp({own.trace.id}, m.entry));
                v = containers.Map(e.outputs.name, e.outputs.value);
                tc.verifyEqual(v('Y_X'), 0.99, 'AbsTol', 1e-12, code{1});
                tc.verifyEqual(v(['S_F,' tag]), r.S_F1, code{1});
                for g = {e.guide_tr, e.guide_en}
                    text = strjoin(string(g{1}.design), newline);
                    tc.verifySubstring(char(text), '·Y_X/σ_F', code{1});
                end
            end
        end

        function testWithoutMissionTheRatingIsTheEarlierOne(tc)
            in = studyInputs();
            tc.verifyTrue(gbd.arch.stage.hasMission(in));
            in.origin.mission = 'given';
            tc.verifyTrue(gbd.arch.stage.hasMission(in));
            in = fullTorque(in);
            tc.verifyFalse(gbd.arch.stage.hasMission(in));
            s = gbd.arch.stage.planetStage(39, 31, 101, 5, 2.25, 56, 2000, 6000, in);
            tc.verifyEqual(s.life.basis, 'full');
            tc.verifyEqual([s.life.Z s.life.Y], 0.85 * ones(1, 6));
            old = planet_stage(39, 31, 101, 5, 2.25, 56, 2000, 6000, in);
            tc.verifyEqual(rmfield(s, 'life'), old, 'RelTol', 1e-12);
            % factors entered by hand on the page take the place of the calculated ones
            in = studyInputs();
            in.life_entered = [0.9 NaN];
            life = gbd.arch.stage.planetLife(39, 31, 101, 5, 6000, in);
            tc.verifyEqual(life.Z, [0.9 0.9 0.9]);
            tc.verifyEqual(life.nH, [NaN NaN NaN]);
            tc.verifyGreaterThan(life.Y, 0.85);
        end

        function testLoadSharingOfThreePlanets(tc)
            [N, K] = gbd.arch.stage.loadSharing();
            tc.verifyEqual([N; K], [3 4 5; 1.05 1.15 1.19]);
        end
    end
end

function D = damage(s, n, N, Z)
% The damage of the stresses s (over the endurance limit at the knee) with n cycles each, on
% the curve of straight log-log lines through the points N, Z, its last line going on.
life = exp(interp1(log(Z), log(N), log(s), 'linear', 'extrap'));
D = sum(n ./ life);
end

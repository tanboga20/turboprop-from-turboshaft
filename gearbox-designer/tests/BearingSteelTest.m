classdef BearingSteelTest < matlab.unittest.TestCase
    %BEARINGSTEELTEST What the steel of a rolling bearing does to its fatigue life, by hand:
    %   the factors 6 and 12 of NASA TM-87014, PDF p. 10-11, over the part b_m^p of them that
    %   the load rating already holds (ISO 281:2007, Tables 1 and 6), and L = a_1 L_10 max(a_ISO,
    %   a_S min(a_ISO, 1)), which counts clean steel once.

    methods (Test)
        function testFactors(tc)
            % 1.1^(10/3) = 1.37396, 1.3^3 = 2.197
            s = @(id, type) gbd.calc.bearing.steel(id, type, 2.5);
            tc.verifyEqual(s('cevm', 'cyl_roller').a, 6 / 1.37396, 'RelTol', 1e-5);
            tc.verifyEqual(s('vimvar', 'roller').a, 12 / 1.37396, 'RelTol', 1e-5);
            tc.verifyEqual(s('cevm', 'deep_groove').a, 6 / 2.197, 'RelTol', 1e-12);
            tc.verifyEqual(s('vimvar', 'four_point').a, 12 / 2.197, 'RelTol', 1e-12);
            for type = {'cyl_roller', 'QJ'}
                tc.verifyEqual(s('catalogue', type{1}).a, 1);
                tc.verifyEqual(s('own', type{1}).a, 2.5);     % as it was typed
            end
            tc.verifyError(@() s('gold', 'QJ'), 'gbd:calc:bearing:steel');
            tc.verifyError(@() s('cevm', 'QX'), 'gbd:calc:bearing:steel');
        end

        function testNoDoubleCredit(tc)
            f = @gbd.calc.bearing.steelLife;
            tc.verifyEqual(f([0.5 1 2 6], 4), [2 4 4 6]);     % poor oil takes away, good oil is no second gain
            tc.verifyEqual(f([0.1 1 50], 1), [0.1 1 50]);     % catalogue steel: a_ISO itself
            tc.verifyEqual(f([NaN 2], [4 NaN]), [NaN NaN]);   % an unknown oil or steel gives no life
        end

        function testLifeOfABearing(tc)
            % (C/P)^(10/3) = 10^(10/3) million turns at 1000 rpm, two oils
            b = struct('type', 'cyl_roller', 'C', 1e5, 'C0', 1e5, 'Pu', 12000, 'f0', NaN, 'd', 50, 'D', 90, 'n_lim', NaN);
            L = struct('spectrum', [1 1e4 0], 'n', 1000, 'Fr0', 1e4, 'Fa0', 0, 'kos', 1, 'L10req', 1000, 's0min', 1, ...
                'a1', 1, 'ec', 0.5, 'nu', 10);
            L10h = 10^(10 / 3) * 1e6 / 60000;
            for nu = [2 10 100]
                L.nu = nu;
                old = gbd.calc.bearing.life(b, L);
                M = L;
                M.a_steel = 4;
                new = gbd.calc.bearing.life(b, M);
                a = old.Lnm_h / L10h;                         % a_ISO of this oil
                tc.verifyEqual(new.Lnm_h, L10h * max(a, 4 * min(a, 1)), 'RelTol', 1e-9);
                tc.verifyEqual(new.C_req, old.C_req / 4^0.3, 'RelTol', 1e-12);
                tc.verifyEqual([new.L10h, new.s0, new.DN, new.C0_req], [old.L10h, old.s0, old.DN, old.C0_req]);
                M.a_steel = 1;
                same = gbd.calc.bearing.life(b, M);
                tc.verifyEqual([same.Lnm_h, same.C_req], [old.Lnm_h, old.C_req]);
            end
        end

        function testBearingPage(tc)
            in = gbd.calc.defaults(gbd.calc.bearing.spec());
            in.brg_mode = 'check';
            old = gbd.calc.bearing.compute(in);
            tc.verifyFalse(any(strcmp({old.rows.id}, 'a_S')));
            in.shaft_brg_steel = 'own';
            in.brg_steel_a = 3;
            new = gbd.calc.bearing.compute(in);
            v = @(o, id) o.rows(strcmp({o.rows.id}, id)).value;
            tc.verifyEqual(v(new, 'a_S'), 3);
            tc.verifyEqual(v(new, 'C_req'), v(old, 'C_req') / 3^(1 / gbd.calc.bearing.steel('own', in.brg_type, 3).p), 'RelTol', 1e-12);
            tc.verifyEqual(v(new, 's0'), v(old, 's0'));
            tc.verifyGreaterThan(v(new, 'Lnm_h') / v(old, 'Lnm_h'), 1 - 1e-12);
            tc.verifyLessThan(v(new, 'Lnm_h') / v(old, 'Lnm_h'), 3 + 1e-12);
            % the page says that the usual 8,000 h are a catalogue life
            k = strcmp({new.warnings.code}, 'bearing_steel');
            tc.verifySubstring(new.warnings(k).action_tr, '8.000');
            tc.verifyFalse(any(strcmp({old.warnings.code}, 'bearing_steel')));
            in.shaft_brg_steel = 'cevm';
            tc.verifySubstring(rowOf(gbd.calc.bearing.compute(in), 'a_S').source, 'TM-87014');
            in.brg_steel_a = [];                              % not needed for a steel of the list
            tc.verifyEqual(rowOf(gbd.calc.bearing.compute(in), 'a_S').value, gbd.calc.bearing.steel('cevm', in.brg_type).a);
        end

        function testPlanetPage(tc)
            % the basic life stays, its limit falls by the factor
            in = gbd.calc.defaults(gbd.calc.planetary.spec());
            old = checkOf(gbd.calc.planetary.compute(in), 'L10_mis');
            in.planet_steel = 'cevm';
            new = checkOf(gbd.calc.planetary.compute(in), 'L10_mis');
            tc.verifyEqual(new.value, old.value);
            tc.verifyEqual(new.limit, old.limit * 1.1^(10 / 3) / 6, 'RelTol', 1e-12);
            tc.verifySubstring(new.reason_en, 'steel of the bearing');
            tc.verifyFalse(contains(old.reason_en, 'steel of the bearing'));
        end

        function testNeedsOfADesign(tc)
            in = struct('L10_req', 8000);
            tc.verifyEqual(gbd.arch.stage.leastL10(in), 8000);
            b = struct('C_req', 1e5, 'C0_req', 2e5, 'p', 10 / 3);
            tc.verifyEqual(gbd.arch.layout.steelRating(b, in), b);
            in.a_steel = struct('roller', 4, 'ball', 2, 'planet', 5);
            tc.verifyEqual(gbd.arch.stage.leastL10(in), 1600);
            r = gbd.arch.layout.steelRating(b, in);
            tc.verifyEqual([r.C_req, r.C0_req], [1e5 / 4^0.3, 2e5], 'RelTol', 1e-12);
            b.p = 3;
            tc.verifyEqual(gbd.arch.layout.steelRating(b, in).C_req, 1e5 / 2^(1 / 3), 'RelTol', 1e-12);
        end

        function testEngines(tc)
            % the steel of the T56 is published; every other engine starts with catalogue steel, as the usual lives
            % do, and a project without the choice keeps what it was calculated with
            for id = {'study_t700', 'pt6a_1971', 't56_a1', 'ct7_9'}
                reg = gbd.params.Registry(gbd.params.definitions());
                gbd.lib.applyEngine(reg, id{1});
                S = reg.toStruct();
                want = {'catalogue', 'cevm'};
                want = want{1 + strcmp(id{1}, 't56_a1')};
                tc.verifyEqual({char(S.shaft_brg_steel), char(S.planet_steel)}, {want, want}, id{1});
                S = rmfield(S, {'shaft_brg_steel', 'planet_steel', 'brg_steel_a'});
                tc.verifyEqual(gbd.arch.steelFactors(S), struct('roller', 1, 'ball', 1, 'planet', 1), id{1});
            end
        end
    end
end

function r = rowOf(out, id)
r = out.rows(strcmp({out.rows.id}, id));
end

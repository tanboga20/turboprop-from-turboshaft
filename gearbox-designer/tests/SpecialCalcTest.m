classdef SpecialCalcTest < matlab.unittest.TestCase
    %SPECIALCALCTEST The special load cases of an aircraft gearbox (gbd.calc.special): each case
    %   against a calculation by hand, the hot hardness and life factors against their sources, the
    %   run without oil (no steady state, a longer run with less torque, its ends, the rig of NASA), no
    %   verdict without the limits of the engine and the wish of the user, and every library engine.

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    methods (Test)

        function testBasics(tc)
            S = gbd.calc.special.spec();
            bad = struct('field', {'kprop', 'kult', 'kover', 'tover_min', 'Tscuff_C', 'nover_pct', 'dry_pct', 'need_min', ...
                'teeth', 'shafting', 'carriers', 'rollers', 'joints', 'nodes'}, 'value', {[], 0, NaN, -1, 20, 50, 0, 900, [], ...
                [], [], [], [], []}, 'set', {[], [], [], [], [], [], struct('need_min', 10), [], [], [], [], [], [], ...
                struct('need_min', 10)});
            % the first stage of the example: 163 °C between the teeth in the middle, 214 °C in the
            % worst run of the overtorque
            verifyCalcBasics(tc, S, @gbd.calc.special.compute, bad, {'overtorque'});
            in = gbd.calc.defaults(S);
            [in.nover_pct, in.need_min] = deal(110, 1);
            out = gbd.calc.special.compute(in);
            gbd.calc.validateOut(out, S);
            verifyCalcStory(tc, 'calc.special', in, out);
            tc.verifyNotEmpty(out.data());
        end

        function testRingStressByHand(tc)
            % a steel ring of 100 mm at 10,000 rpm: 7850 (1047.2 · 0.1)² = 86.08 MPa; a disc with a bore
            % of 20 mm has (3.3 R² + 0.7 r²)/4 of rho omega², less
            s = gbd.calc.special.ringStress(100, 10000);
            tc.verifyEqual(s, 86.08, 'AbsTol', 0.01);
            disc = 7850 * (10000 * pi / 30)^2 * (3.3 * 0.1^2 + 0.7 * 0.02^2) / 4 / 1e6;
            tc.verifyLessThan(disc, s);
            G = partsOf();
            G.rotors = struct('part', 'x', 'r_o', 100, 'n', 10000, 'Re', 860.8, 'name', {{'x', 'x'}});
            G.carriers = G.carriers([]);
            [i, first] = gbd.calc.special.overspeed(G, 2);
            tc.verifyEqual(i(1).value, 2.5, 'RelTol', 1e-3);
            tc.verifyEqual(first.speed, sqrt(10), 'RelTol', 1e-3);
        end

        function testCarrierPinByHand(tc)
            % without posts and with a rigid other plate: a pin of 30 mm, 60 mm between the plates, three
            % planets at 100 mm, 3,000 N·m: F = 10,000 N. The clamped beam under an even load takes F L/12
            % at its ends, and the half of F that crosses to plate B adds F/2 · L/2 there
            c = carrierOf();
            r = gbd.calc.special.carrierStress(c, 1, 0);
            tc.verifyEqual(r.F, 10000, 'RelTol', 1e-12);
            M = 10000 * 60 / 12 + 5000 * 60 / 2;
            sigma = M / (pi / 32 * 30^3);
            tau = 2 * 10000 / (pi / 4 * 30^2);
            tc.verifyEqual(r.pin, hypot(sigma, sqrt(3) * tau), 'RelTol', 1e-9);
            tc.verifyEqual([r.post, r.F_c], [0 0]);
            % the plate, 10 mm thick, passes the torque to the hub of 40 mm: T/(2 pi R^2 t)
            tc.verifyEqual(r.plate, sqrt(3) * 3000e3 / (2 * pi * 40^2 * 10), 'RelTol', 1e-9);
            % stiff posts take the crossing load off the pin, only F L/12 and F/2 are left
            [c.post_w, c.post_t] = deal(500, 500);
            r = gbd.calc.special.carrierStress(c, 1, 0);
            sigma = 10000 * 60 / 12 / (pi / 32 * 30^3);
            tau = 2 * 5000 / (pi / 4 * 30^2);
            tc.verifyEqual(r.pin, hypot(sigma, sqrt(3) * tau), 'RelTol', 0.01);
            % a slim post: plates that bend and pins that lean leave it more than rigid plates do
            d = c;
            [d.post_w, d.post_t] = deal(10, 60);
            r = gbd.calc.special.carrierStress(d, 1, 0);
            k = 12 * 206000 * 60 * 10^3 / 12 / 60^3;               % a post without shear, and the pin beside it
            u = 5000 / (k + 12 * 206000 * pi / 64 * 30^4 / 60^3);
            tc.verifyGreaterThan(r.post, k * u * 60 / 2 * 6 / (60 * 10^2));
            % a planet 40 mm wide on the 60 mm: the load off the ends takes F L/8 (1 - (b/L)^2/3) there,
            % the table value of a clamped beam loaded evenly over its middle
            c.b = 40;
            r = gbd.calc.special.carrierStress(c, 1, 0);
            sigma = 10000 * 60 / 8 * (1 - (40 / 60)^2 / 3) / (pi / 32 * 30^3);
            tc.verifyEqual(r.pin, hypot(sigma, sqrt(3) * tau), 'RelTol', 0.01);
            % the centrifugal force: 1 kg at 0.1 m and 1,000 rpm
            r = gbd.calc.special.carrierStress(c, 0, 1);
            tc.verifyEqual(r.F_c, 0.1 * (1000 * pi / 30)^2, 'RelTol', 1e-12);
        end

        function testPropellerFaultFactor(tc)
            % a solid shaft of 50 mm, 2,000 N·m, no bending: tau = 16 T/(pi d³); 1.6 times the torque
            % against yielding, 2.4 times against breaking; a fixed moment does not grow in between
            G = partsOf();
            q = struct('part', 's', 'd_o', 50, 'd_i', 0, 'T', 2000, 'M_T', 0, 'M_0', 0, 'F_T', 0, 'F_0', 0, 'Re', 1100, ...
                'Rm', 1240, 'name', {{'s', 's'}});
            G.shafting = q;
            [y, b] = gbd.calc.special.propFault(G, 1.6, 1.5);
            tau = 16 * 2000e3 / (pi * 50^3);
            one = y(strcmp({y.what}, 'yield') & arrayfun(@(i) strcmp(i.name{1}, 's'), y));
            tc.verifyEqual(one.value, 1100 / (sqrt(3) * 1.6 * tau), 'RelTol', 1e-12);
            one = b(strcmp({b.what}, 'break') & arrayfun(@(i) strcmp(i.name{1}, 's'), b));
            tc.verifyEqual(one.value, 1240 / (sqrt(3) * 2.4 * tau), 'RelTol', 1e-12);
            q.M_0 = 1000;
            tc.verifyEqual(gbd.calc.special.shaftStress(q, 1.6, 1), hypot(32 * 1000e3 / (pi * 50^3), sqrt(3) * 1.6 * tau), ...
                'RelTol', 1e-12);
            % the teeth: S_F goes with 1/T, S_H with its root
            t = G.teeth(1);
            tc.verifyEqual(y(1).value, t.SH / sqrt(1.6), 'RelTol', 1e-12);
            tc.verifyEqual(y(2).value, t.SF / 1.6, 'RelTol', 1e-12);
            % twelve bolts of 100 mm² on 160 mm, 5,000 N·m: 5,208 N each, 52.1 MPa in shear
            j = struct('n', 12, 'A_s', 100, 'D_t', 160, 'T', 5000, 'F_A', 0);
            tc.verifyEqual(gbd.calc.special.jointStress(j, 1), sqrt(3) * 5000e3 / 12 / 80 / 100, 'RelTol', 1e-12);
        end

        function testOvertorqueIsAFiniteLife(tc)
            % the static factor up to 10^3 and 10^5 cycles, 1 at 3·10^6, 0.85 at 10^10, falling between
            [Z, Y] = arrayfun(@(N) gbd.calc.special.lifeFactors(N, 1.6, 2.5), [1, 1e3, 1e5, 3e6, 1e10, 1e11]);
            tc.verifyEqual(Z, [1.6 1.6 1.6 1 0.85 0.85], 'RelTol', 1e-12);
            tc.verifyEqual(Y([1 2 4 5 6]), [2.5 2.5 1 0.85 0.85], 'RelTol', 1e-12);
            tc.verifyEqual(Y(3), 2.5 * 100^(-log(2.5) / log(3000)), 'RelTol', 1e-12);
            % 15 minutes at 20,000 cycles a minute, torque times 1.44
            G = partsOf();
            [G.teeth(1).cyc_min, G.teeth(1).dTt_K, G.teeth(1).dTtmax_K, G.teeth(1).dT_K] = deal(20000, 20, 30, 40);
            x = struct('k', 1.44, 'minutes', 15, 'T_in', 100, 'T_scuff', 200, 'SH', 1.2, 'SF', 1.5, 's0', 2);
            i = gbd.calc.special.overtorque(G, x);
            [Z, Y] = gbd.calc.special.lifeFactors(3e5, G.teeth(1).Z_st, G.teeth(1).Y_st);
            tc.verifyEqual(i(1).value, G.teeth(1).SH / 1.2 * Z / G.teeth(1).Z_st, 'RelTol', 1e-12);
            tc.verifyEqual(i(1).need, 1.2);
            tc.verifyEqual(i(2).value, G.teeth(1).SF / 1.44 * Y / G.teeth(1).Y_st, 'RelTol', 1e-12);
            % the teeth get hotter with the torque, the flash with its power 0.95: the worst case
            % stands against the temperature at which one gear in ten scuffs, 80.8 % of the mean
            tc.verifyEqual(i(3).what, 'scuffing_worst');
            worst = (200 * 0.807767 - 100) / (1.44 * 30 + 1.44^0.95 * 40);
            tc.verifyEqual(i(3).value, worst, 'RelTol', 1e-5);
            x.T_scuff = 150;
            i = gbd.calc.special.overtorque(G, x);
            tc.verifyEqual(i(3).what, 'scuffing');
            tc.verifyEqual(i(3).value, 50 / (1.44 * 20 + 1.44^0.95 * 40), 'RelTol', 1e-12);
        end

        function testOneBearingLess(tc)
            % four planets, one out. A held sun gives each of the three 4/3 of its load. A floating one
            % finds the balance of its forces: with the planets at 90, 180 and 270 degrees off the gap the
            % loads p must sum to 4 and their vectors to nothing, so the one opposite the gap has 0 and the
            % two beside it 2 each. The larger of both counts
            G = partsOf();
            c = G.carriers(1);
            [c.N, c.Kg, c.a, c.T] = deal(4, 1.15, 100, 3000);
            G.carriers = c;
            [i, side] = gbd.calc.special.planetOut(G, 1);
            g = 2;
            tc.verifyEqual(side.g, g, 'RelTol', 1e-9);
            tc.verifyEqual(side.F, 3000e3 / 3 / 100 / 2 / cosd(20), 'RelTol', 1e-12);
            t = G.teeth(find([G.teeth.stage] == 1, 1));
            tc.verifyEqual(i(2).value, t.SF / g, 'RelTol', 1e-9);
            % three planets: the two that are left can balance no floating sun, it leans on its stop and
            % each takes 3/2
            G.carriers.N = 3;
            [~, side] = gbd.calc.special.planetOut(G, 1);
            tc.verifyEqual(side.g, 1.5, 'RelTol', 1e-9);
        end

        function testHotSteel(tc)
            % the values of the sources: Pyrowear 53 off the maker's chart, AISI 8620 and M50 by the
            % equations of NASA (ΔT = 100 K: 73e-5 · 100^1.7 = 1.834; 1.3e-3 · 100^1.4 = 0.820)
            [r, H] = gbd.calc.special.hotSteel('p53', 61.7, [21 204 316 538 600]);
            tc.verifyEqual(H, [61.7 58.2 54.4 38.3 NaN], 'AbsTol', 0.05);
            tc.verifyEqual(r(1), 1);
            tc.verifyTrue(all(diff(r(1:4)) < 0) && isnan(r(5)));
            [~, H] = gbd.calc.special.hotSteel('c9310', 60, 121);
            tc.verifyEqual(H, 60 - 1.834, 'AbsTol', 0.001);
            [~, H] = gbd.calc.special.hotSteel('m50', 62, [121 700]);
            tc.verifyEqual(H, [62 - 0.820, NaN], 'AbsTol', 0.001);
            [~, H] = gbd.calc.special.hotSteel('s52100', 62, 209);
            tc.verifyEqual(H, 58, 'AbsTol', 0.1);
            tc.verifyError(@() gbd.calc.special.hotSteel('x', 60, 20), 'gbd:special:steel');
        end

        function testOilLossHasNoSteadyState(tc)
            % without oil the gears only get hotter, for as long as the run is followed; the fast run is
            % the hottest, less torque lasts longer
            d = dryOf(50);
            gear = max(d.T, [], 2);
            tc.verifyTrue(all(diff(gear(d.t > 1)) > 0));
            i = d.t == 5;
            tc.verifyGreaterThan(max(d.T_fast(i, :)), max(d.T(i, :)));
            tc.verifyGreaterThan(max(d.T(i, :)), max(d.T_slow(i, :)));
            tc.verifyLessThanOrEqual(d.minutes(1), d.minutes(2));
            tc.verifyLessThanOrEqual(d.minutes(2), d.minutes(3));
            low = dryOf(25);
            tc.verifyGreaterThanOrEqual(low.minutes(2), d.minutes(2));
            tc.verifyEqual([d.events.t], sort([d.events.t]));
            % the hotter teeth only get weaker; no plain bearing here, so nothing seizes at once
            tc.verifyTrue(all(diff(d.SF) <= 0));
            tc.verifyFalse(any(strcmp({d.events.kind}, 'film')));
        end

        function testWhatEndsARunWithoutOil(tc)
            % a bearing that just carries its load cold yields as soon as it is warm, one with plenty in
            % hand does not
            d = dryOf(50, 1);
            tc.verifyTrue(any(strcmp({d.events.kind}, 'raceway')));
            tc.verifyLessThan(d.minutes(3), 1);
            d = dryOf(50, 1e3);
            tc.verifyFalse(any(strcmp({d.events.kind}, 'raceway')));
            % teeth without a gap when cold jam when the gears run hot; with ten times the usual gap
            % they do not
            d = dryOf(50, NaN, 0);
            tc.verifyTrue(any(strcmp({d.events.kind}, 'backlash')));
            d = dryOf(50, NaN, 10);
            tc.verifyFalse(any(strcmp({d.events.kind}, 'backlash')));
        end

        function testRollersGiveTheirHeatToTheRings(tc)
            % without oil a roller loses its heat where it touches the rings: it stays close to them.
            % Left alone with the air, as without a load that is known, it would run far ahead of them
            [d, M] = dryOf(100);
            alone = dryOf(100, NaN, 1, NaN);
            b = M.bearings(find(strcmp({M.bearings.type}, 'ball'), 1));
            k = find(d.t >= 10, 1);
            ahead = @(r) r.T_fast(k, b.nw) - max(r.T_fast(k, [b.ni, b.no]));
            tc.verifyGreaterThan(ahead(d), 0);
            tc.verifyLessThan(ahead(d), 40);
            tc.verifyGreaterThan(ahead(alone), 3 * ahead(d));
        end

        function testRigOfNasa(tc)
            % the spur gears NASA ran without oil at 10,000 rpm: at 59.3 N·m they failed after 9 to 43
            % minutes, at 83.6 N·m after 8 and 9 (NASA/TM-2011-217106, NASA/TM-2014-218396). The three
            % runs must span that. The heat of dry teeth goes into the steel: over the first 10 seconds
            % of the fast run at least three quarters of it are still there
            [d, heat, C] = nasaRig(59.3);
            tc.verifyLessThan(d.minutes(1), 7.9);
            tc.verifyGreaterThan(d.minutes(2), d.minutes(1));
            tc.verifyLessThan(d.minutes(2), 43);
            tc.verifyGreaterThan(d.minutes(3), 40);
            i = find(d.t * 60 == 10);
            stored = C * (d.T_fast(i, 6:9) - d.T_fast(1, 6:9)).';
            made = 2 * heat * 0.2 / d.mu * 10;
            tc.verifyLessThan(stored, made);
            tc.verifyGreaterThan(stored, 0.75 * made);
            % more torque, more heat
            hard = nasaRig(83.6);
            tc.verifyTrue(all(hard.minutes <= d.minutes));
        end

        function testMinutesAsText(tc)
            % whole minutes, never more than there are; below 3 the tenth counts
            tc.verifyEqual(gbd.calc.special.minutes(28.6), {'28', '28'});
            tc.verifyEqual(gbd.calc.special.minutes(1.29), {'1,2', '1.2'});
        end

        function testWithoutTheLimitNoVerdict(tc)
            in = gbd.calc.defaults(gbd.calc.special.spec());
            [in.nover_pct, in.need_min] = deal([]);
            out = gbd.calc.special.compute(in);
            tc.verifyFalse(any(ismember({'overspeed', 'oil_loss'}, {out.checks.id})));
            tc.verifyGreaterThan(rowValue(out, 'n_yield'), 100);
            tc.verifyTrue(isfinite(rowValue(out, 'dry_mid')));
            verifySays(tc, {out.summary_tr, out.summary_en}, {struct('tr', 'dakika', 'en', 'minutes'), ...
                struct('tr', 'yargılanmadı', 'en', 'no verdict')});
            % with the wish there is one: it passes only when the shortest run is long enough
            fast = rowValue(out, 'oil_loss');
            mid = rowValue(out, 'dry_mid');
            in.need_min = 0.9 * fast;
            tc.verifyEqual(checkOf(gbd.calc.special.compute(in), 'oil_loss').state, 'pass');
            in.need_min = (fast + mid) / 2;
            c = checkOf(gbd.calc.special.compute(in), 'oil_loss');
            tc.verifyEqual(c.state, 'finding');
            verifySays(tc, c.reason_tr, {'kesin değil'});
            in.need_min = mid + 1;
            in.Tscuff_C = 300;                  % an oil in which the teeth surely do not scuff
            out = gbd.calc.special.compute(in);
            tc.verifyEqual(checkOf(out, 'oil_loss').state, 'finding');
            % every part holds: the headline is the minutes, not a safety factor that is met
            tc.verifyEqual({out.headline.state, out.headline.unit}, {'finding', 'min'});
            tc.verifyEqual([out.headline.value, out.headline.limit], [fast, in.need_min], 'AbsTol', 1e-9);
            verifySays(tc, {out.summary_tr, out.summary_en}, {struct('tr', 'özel yüklere dayanıyor', 'en', 'withstands the special loads')});
            % a planet that is out rules nothing out: its finding does not reach the headline
            in = gbd.calc.defaults(gbd.calc.special.spec());
            in.teeth.SF(:) = 2.45;
            out = gbd.calc.special.compute(in);
            if strcmp(checkOf(out, 'planet_out').state, 'finding')
                tc.verifyEqual(out.warnings(strcmp({out.warnings.code}, 'special_planet_out')).severity, 'info');
            end
        end

        function testRedBarsAreTheOnesBelowOne(tc)
            in = gbd.calc.defaults(gbd.calc.special.spec());
            in.kprop = 5;
            out = gbd.calc.special.compute(in);
            f = figure('Visible', 'off');
            tc.addTeardown(@() close(f));
            ax = axes(f);
            out.figures{1}(ax, 'tr');
            b = findobj(ax, 'Type', 'bar');
            red = ismember(b.CData, [0.706 0.137 0.094], 'rows').';
            tc.verifyEqual(red, b.YData < 1);
            tc.verifyTrue(any(red) && ~all(red));
            % the dowels fail first, and the link leads to their table
            w = out.warnings(strcmp({out.warnings.code}, 'special_prop_fault'));
            tc.verifyEqual({w.field}, {'joints'});
            tc.verifyTrue(issorted(b.XData), 'MATLAB gives the colours from the lowest bar up');
        end

        function testPlainBearingSeizesAtOnce(tc)
            d = gbd.calc.defaults(gbd.calc.special.spec());
            d.bearings.type(strcmp(d.bearings.type, 'planet')) = {'film'};
            out = gbd.calc.special.compute(d);
            tc.verifyEqual(rowValue(out, 'dry_mid'), 0);
            tc.verifyTrue(any(strcmp({out.warnings.code}, 'special_dry_start')));
            % with minutes wanted, the warning on them says it; no second box
            d.need_min = 30;
            code = {gbd.calc.special.compute(d).warnings.code};
            tc.verifyTrue(any(strcmp(code, 'special_oil_loss')));
            tc.verifyFalse(any(strcmp(code, 'special_dry_start')));
        end

        function testFastWithoutTheNetwork(tc)
            % the full check asks for the cases of a design without the run without oil
            res = designCase('M1');
            s = gbd.calc.special.designSets(res, false);
            in = filled(s);
            tc.verifyEqual([height(in.nodes), height(in.links), height(in.oilways), height(in.pairs), height(in.bearings)], ...
                zeros(1, 5), 'the example of the page');
            t = tic;
            out = gbd.calc.special.compute(in);
            tc.verifyLessThan(toc(t), 15);         % only a runaway trips it
            tc.verifyFalse(any(strcmp({out.rows.id}, 'dry_mid')));
            tc.verifyFalse(any(strcmp({out.checks.state}, 'not_evaluated')));
        end

        function testEveryArchitecture(tc, arch)
            s = gbd.calc.special.designSets(designCase(arch));
            S = gbd.calc.special.spec();
            tc.verifyEmpty(setdiff(fieldnames(s.values), {S.inputs.id}));
            in = filled(s);
            G = gbd.calc.special.readParts(in);
            tc.verifyEmpty(G.faults, arch);
            for name = {'teeth', 'shafting', 'carriers', 'rotors', 'rollers', 'joints'}
                for q = G.(name{1})                 % every part has a name of the dictionary
                    tc.verifyNotEqual(q.name{1}, q.part, [arch ' ' q.part]);
                end
            end
            % a bearing sized for the short-time torque stands it: the rounding of its load and
            % its rating to 0.1 N refuses no design
            for q = G.rollers
                if startsWith(q.part, 'brg_') && ~startsWith(q.part, 'brg_prop')
                    tc.verifyGreaterThanOrEqual(q.C0 / (in.kover * q.P_T), in.s0min, [arch ' ' q.part]);
                end
            end
            out = gbd.calc.special.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyFalse(any(strcmp({out.checks.state}, 'not_evaluated')), arch);
            tc.verifyEqual(any(strcmp({out.checks.id}, 'planet_out')), any(strcmp(arch, {'M1', 'M2', 'M4'})));
        end

        function testLibraryEngines(tc)
            for id = {'study_t700', 'ct7_9', 't56_a1', 'pt6a_1971'}
                s = gbd.calc.special.designSets(gbd.run(gbd.accept.inputsOf(id{1})));
                out = gbd.calc.special.compute(filled(s));
                for c = out.checks
                    fprintf('@ %s | %s | %s | %.3f | %s\n', id{1}, c.id, c.state, c.value, c.reason_en);
                end
                fprintf('@ %s | dry %.1f (%.1f to %.1f) min | %s\n', id{1}, rowValue(out, 'dry_mid'), rowValue(out, 'oil_loss'), ...
                    rowValue(out, 'dry_slow'), out.rows(strcmp({out.rows.id}, 'dry_mid')).method_en);
                tc.verifyFalse(any(strcmp({out.checks.state}, 'not_evaluated')), id{1});
                % in the fault of the propeller control nothing the app sizes itself yields or breaks. The
                % dowels are those the maker of the propeller published: alone, without the friction of
                % the flange, they need not carry it, and then the page says so and names them
                for name = {'prop_fault', 'prop_fault_ultimate'}
                    c = checkOf(out, name{1});
                    tc.verifyTrue(strcmp(c.state, 'pass') || contains(c.reason_en, 'Dowels'), [id{1} ' ' name{1} ': ' c.reason_en]);
                    tc.verifyEqual(strcmp(c.state, 'pass'), c.value >= 1, id{1});
                end
                tc.verifyEqual(checkOf(out, 'overspeed').state, 'pass', id{1});
            end
        end
    end
end

function G = partsOf()
G = gbd.calc.special.readParts(gbd.calc.defaults(gbd.calc.special.spec()));
end

function c = carrierOf()
c = struct('N', 3, 'a', 100, 'T', 3000, 'Kg', 1, 'd_pin', 30, 'd_bore', 0, 'L', 60, 'b', 60, 'post_w', 0, 'post_t', 0, ...
    't', 10, 'R_o', 150, 'R_i', 40, 'm', 1, 'n', 1000);
end

function in = filled(s)
in = gbd.calc.defaults(gbd.calc.special.spec());
for f = fieldnames(s.values).'
    in.(f{1}) = s.values.(f{1});
end
end

function [d, M] = dryOf(pct, s0, gap, P)
% The example gearbox without oil at pct of its torque; s0 of every bearing and the tolerances of the
% teeth, which make their gap, times gap where they are given; P the load on every bearing [N].
in = gbd.calc.defaults(gbd.calc.special.spec());
M = gbd.calc.thermal.readTables(in);
if nargin < 2
    s0 = NaN;
end
if nargin < 4
    P = 1e4;
end
if nargin > 2
    for f = {'Es1_um', 'Ts1_um', 'Es2_um', 'Ts2_um', 'Aa_um', 'Fr1_um', 'Fr2_um'}
        for k = 1:numel(M.pairs)
            M.pairs(k).(f{1}) = gap * M.pairs(k).(f{1});
        end
    end
end
G = gbd.calc.special.readParts(in);
teeth = struct('name', {}, 'pair', {}, 'gear', {}, 'SH', {}, 'SF', {});
for t = G.teeth
    k = find(arrayfun(@(p) startsWith(t.part, [p.pair '_']), M.pairs), 1);
    f = pct / 100;
    teeth(end + 1) = struct('name', {t.name}, 'pair', k, 'gear', 1 + any([teeth.pair] == k), 'SH', t.SH / sqrt(f), ...
        'SF', t.SF / f); %#ok<AGROW>
end
d = gbd.calc.special.oilLoss(M, struct('f_T', pct / 100, 'flows', struct('oil', 'mil23699'), 'T_feed', in.Tin_C, ...
    'T_air', in.Tair_C, 'T_ref', in.Tref_C, 'class', 'C4', 'liner', in.liner_mm, 'liner_pm', in.liner_pm, ...
    'gear_steel', 'p53', 'gear_HRC', 60, 'brg_steel', 'm50', 'brg_HRC', 62, 'teeth', teeth, 's0', ...
    s0 * ones(1, numel(M.bearings)), 'P', P * ones(1, numel(M.bearings)), 'n', 3000 * ones(1, numel(M.bearings)), ...
    'Ra', 0.3, 'end_min', 60));
end

function [d, heat, C] = nasaRig(T)
% The gears of NASA's rig without oil, d of gbd.calc.special.oilLoss at T [N·m]; heat of one gear with
% oil [W]; C heat capacity of the nodes of the gears [J/K]. Two gears of 88.9 mm with 28 teeth, 6.35 mm
% wide, bore 31.8 mm, 10,000 rpm, oil at 110 °C, backlash 0.38 to 0.46 mm (the two reports, Tables 1).
% The masses and surfaces follow from the drawing; the large housing stays warm.
[z, mn, b, d1, bore, gap] = deal(28, 3.175, 6.35, 88.9, 31.8, 0.42);
body = 2 * pi / 4 * (d1^2 - bore^2);        % mm^2, both faces
flank = z * 2 * 2.25 * mn * b;
C = pi / 4 * (d1^2 - bore^2) * b * 1e-9 * 7850 * 500 * [0.2 0.8 0.2 0.8];
row = @(part, spot, C, Q) [{part, spot}, num2cell([C, Q, zeros(1, 5), nan(1, 5)])];
in = gbd.calc.defaults(gbd.calc.special.spec());
heat = 1;
for pass = 1:2                              % the friction, then the heat that goes with it
    in.nodes = like(in.nodes, [row('feed', 'whole', 1000, 0); row('air', 'whole', 0, 0); row('sump', 'whole', 1000, 0)
        row('mist', 'whole', 100, 0); row('case_shell_1', 'whole', 4e6, 0)
        row('pinion', 'teeth', C(1), heat); row('pinion', 'body', C(2), 0)
        row('gear', 'teeth', C(3), heat); row('gear', 'body', C(4), 0)]);
    in.links = like(in.links, {6, 7, 'conduction', 0.05, 0; 8, 9, 'conduction', 0.05, 0
        6, 4, 'turning_air', 0, flank; 8, 4, 'turning_air', 0, flank; 7, 4, 'turning_air', 0, body
        9, 4, 'turning_air', 0, body; 4, 5, 'thrown_oil', 0, 3e5; 5, 2, 'case_air', 0, 3e5});
    in.oilways = like(in.oilways, {1, 6, 3, 15, flank, 'all'; 1, 8, 3, 15, flank, 'all'; 1, 5, 3, 15, 3e5, 'all'});
    in.pairs = like(in.pairs, [{'stage1', 'external', 7, 9, 6, 8, 5, 5}, num2cell([z, z, mn, 20, 0, 0, 0, b, ...
        d1 + 2 * mn, d1 + 2 * mn, T, 10000, 1, -gap * 500, 0, -gap * 500, 0, 0, 0, 0])]);
    in.bearings = in.bearings([], :);
    M = gbd.calc.thermal.readTables(struct('nodes', in.nodes, 'links', in.links, 'oilways', in.oilways, ...
        'pairs', in.pairs, 'bearings', in.bearings, 'shafts', []));
    d = gbd.calc.special.oilLoss(M, struct('f_T', 1, 'flows', struct('oil', 'mil23699'), 'T_feed', 110, 'T_air', 40, ...
        'T_ref', 110, 'class', 'C3', 'liner', 0, 'liner_pm', 0, 'gear_steel', 'c9310', 'gear_HRC', 60, 'brg_steel', 'm50', ...
        'brg_HRC', 62, 'teeth', struct('name', {{'x', 'x'}}, 'pair', 1, 'gear', {1, 2}, 'SH', 2, 'SF', 8), ...
        's0', zeros(1, 0), 'P', zeros(1, 0), 'n', zeros(1, 0), 'Ra', 0.3, 'end_min', 120));
    % the loss of the teeth after Ohlendorf, half of it to each gear
    [ra, rb] = deal(d1 / 2 + mn, d1 / 2 * cosd(20));
    e = (2 * sqrt(ra^2 - rb^2) - d1 * sind(20)) / (pi * mn * cosd(20));
    heat = d.mu * T * 10000 * pi / 30 * 2 * pi / z * (1 - e + e^2 / 2) / 2;
end
end

function T = like(old, rows)
T = cell2table(rows, 'VariableNames', old.Properties.VariableNames);
end

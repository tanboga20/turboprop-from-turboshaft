classdef AgbCouplingTest < matlab.unittest.TestCase
    %AGBCOUPLINGTEST What the accessory gearbox does to the reducer (gbd.agb.coupling), its losses
    %   (gbd.agb.losses) and its branch of the torsion chain (gbd.agb.torsionBranch).
    %   Independent checks: legacy iso6336_lite, shaft_check and bearing_req, relations written
    %   out by hand, and the speeds of the train against those of the torsion model.

    properties
        res                                 % the study with five planets
        B                                   % its accessory gearbox
    end

    properties (Constant)
        SHORT = struct('quick', 12, 'careful', 3)
    end

    methods (TestClassSetup)
        function study(tc)
            tc.res = agbStudy();
            tc.B = gbd.agb.run(tc.res, listOf(tc.res), setfield(tc.SHORT, 'takeoff', 'mid')); %#ok<SFLD>
            tc.assertTrue(tc.B.found, tc.B.msg_en);
        end
    end

    methods (Test)

        function testReducerIsNotChanged(tc)
            before = resultHash(tc.res);
            Y = gbd.agb.site(tc.res);
            for k = 1:2
                gbd.agb.coupling(tc.res, Y.takeoffs(k), trainOf(tc.B));
            end
            gbd.agb.losses(trainOf(tc.B), Y.takeoffs(2), tc.B.duties, tc.res);
            tc.verifyEqual(resultHash(tc.res), before);
        end

        function testTakeoffRootWithTheGenerator(tc)
            % the box has a drive gear of its own, so the gear of the reducer on the take-off
            % keeps the load of one flank: R = 0, Y_M = 1, its S_F as it was
            c = tc.B.coupling;
            tc.verifyEqual([c.root.R, c.root.Y_M], [0 1]);
            tc.verifyEqual([c.root.S_F0, c.root.S_F], tc.res.R.best.s1.r.S_F2 * [1 1], 'RelTol', 1e-12);
            tc.verifyTrue(c.ok);
            % behind an idler shaft of M3 its path carries (P + P_acc)/2: S_F falls by
            % 1 + T/(2 T_idler), S_H by the root of it, as iso6336_lite rates it
            r = designCase('M3');
            t = gbd.agb.site(r).takeoffs(2);
            X = trainOf(tc.B);
            X.W.shafts(1).T = 0.1 * t.T;
            c = gbd.agb.coupling(r, t, X, struct('next', false));
            tc.verifyEqual(c.rise, 1.05, 'RelTol', 1e-12);
            P = gbd.arch.parts(r);
            m = P.meshes(strcmp({P.meshes.key}, 'stage1'));
            q = iso6336_lite(m.ref.g, 1.05 * m.T1, m.n1, m.f);
            tc.verifyEqual(c.root.S_F, q.S_F2, 'RelTol', 1e-9);
            tc.verifyEqual(c.checks(strcmp({c.checks.code}, 'S_H')).value, q.S_H, 'RelTol', 1e-9);
        end

        function testUpstreamTorqueIsNotRaised(tc)
            % the reducer is sized for the whole power of the engine: with a quill nothing but the
            % end of its shaft is loaded
            c = tc.B.coupling;
            tc.verifyEqual(c.rise, 1);
            tc.verifyEqual({c.checks.code}, {'power', 'S_F', 'end'});
            tc.verifyEqual([c.push.F, c.push.M], [0 0]);
            tc.verifyEmpty(c.bearings);
            s = tc.res.R.best.mid.sh;
            T = tc.B.W.shafts(1).T_lim;
            % the teeth of the quill begin outside the bore: m (z - 1) >= d_i, module 1.27 mm, and
            % reach out to m (z + 1.5)
            D = 1.27 * (ceil(s.d_i / 1.27 + 1) + 1.5);
            tau = 16e3 * T * s.d_o / (pi * (s.d_o^4 - D^4));
            tc.verifyEqual(c.checks(3).value, 1080 / sqrt(3) / tau, 'RelTol', 1e-9);
        end

        function testDriveGearOnTheInputShaft(tc)
            % a push of 900 N and 50 N·m on the input shaft: the shaft and its bearings by the
            % legacy functions
            r = tc.res;
            t = gbd.agb.site(r).takeoffs(1);
            X = trainOf(tc.B);
            X.W.shafts(1).T = 25;
            X.push = struct('M', 50, 'M_lim', 200, 'F', 900, 'F_lim', 3500, 'M_start', 0, 'T_start', 0);
            c = gbd.agb.coupling(r, t, X, struct('next', false));
            P = gbd.arch.parts(r);
            s = P.shafts(strcmp({P.shafts.key}, 'inp'));
            q = shaft_check(s.d_o, s.d_i, s.T, s.M_alt + 50, s.F_a, s.T_lim, s.M_lim + 200, s.F_a_lim, r.R.in);
            tc.verifyEqual(c.checks(strcmp({c.checks.code}, 'n_f')).value, q.n_f, 'RelTol', 1e-12);
            tc.verifyEqual(c.checks(strcmp({c.checks.code}, 'n_yield')).value, q.n_yield, 'RelTol', 1e-12);
            b = P.bearings(strcmp({P.bearings.key}, 'inp_roller'));
            more = [900 0] + 50e3 / s.crit.L;
            for k = 1:2
                F = b.F;
                F(:, 2) = F(:, 2) + more(k);
                q = bearing_req('roller', F, b.n, b.P0 + [3500 0] * [k == 1; 0] + 200e3 / s.crit.L, b.d, r.R.in);
                tc.verifyEqual([c.bearings(k).C_req, c.bearings(k).C0_req], [q.C_req, q.C0_req], 'RelTol', 1e-9);
            end
            tc.verifyEqual(c.bearings(1).C_before, b.ref.C_req, 'RelTol', 1e-9);
        end

        function testTakeoffThatFailsIsAFinding(tc)
            % twenty times the load on the input shaft: the reason in words, and the lightest other
            % design that carries it where there is one
            r = tc.res;
            t = gbd.agb.site(r).takeoffs(1);
            X = trainOf(tc.B);
            X.push = struct('M', 1000, 'M_lim', 3000, 'F', 15000, 'F_lim', 40000, 'M_start', 0, 'T_start', 0);
            c = gbd.agb.coupling(r, t, X);
            tc.verifyFalse(c.ok);
            bad = c.checks(find(~[c.checks.pass], 1));
            s = gbd.agb.reducerText(bad);
            tc.verifySubstring(s{1}, gbd.ui.fmt(bad.limit, 'tr', 'Significant', 3));
            tc.verifyTrue(~isempty(c.next) || any(strcmp(c.next_why, {'none'})));
            tc.verifyGreaterThan(c.looked, 0);
            % the torque of twenty generators is more than the shaft passes on
            X = trainOf(tc.B);
            X.W.shafts(1).T = 1.1 * t.T;
            c = gbd.agb.coupling(r, t, X);
            tc.verifyEqual({c.checks(~[c.checks.pass]).code}, {'power'});
            tc.verifyEqual(c.next_why, 'power');
            tc.verifyEmpty(c.next);
        end

        function testNextDesignCarriesTheLoad(tc)
            % M3 behind one idler shaft: the design named is heavier, holds under the same load, and
            % no lighter design of the list does
            r = designCase('M3');
            t = gbd.agb.site(r).takeoffs(2);
            X = trainOf(tc.B);
            S_H = r.R.best.s1.r.S_H;
            X.W.shafts(1).T = 2 * t.T * ((S_H / 1.2)^2 - 1) * 1.02;     % just too much for S_H
            tc.assumeLessThan(X.W.shafts(1).T, t.T);
            c = gbd.agb.coupling(r, t, X);
            tc.verifyFalse(c.ok);
            if isempty(c.next)
                tc.verifyEqual(c.next_why, 'none');
                return
            end
            tc.verifyGreaterThan(c.next.dm_kg, 0);
            other = r;
            other.R.best = r.R.designs(c.next.row);
            Y = gbd.agb.site(other);
            tc.verifyTrue(gbd.agb.coupling(other, Y.takeoffs(2), X, struct('next', false)).ok);
        end

        function testSiteOfADesignWithoutAnEngine(tc)
            % inputs typed without choosing an engine: the place says that the tunnel is unknown
            r = tc.res;
            r.params.engine_id = [];
            tc.verifyTrue(any(strcmp({gbd.agb.site(r).findings.code}, 'tunnel_unknown')));
        end

        function testFlangeMovesForward(tc)
            % in front of the reducer the propeller gives way to the box: the moment of its
            % weight about the outer bearing grows by m g (1 g) and n_z m g (limit) times the way,
            % where the user has entered no distance to the propeller
            r = designCase('M4');
            [r.params.overhang_mm, r.params.prop_cg_mm] = deal(NaN);
            in = r.R.in;
            t = gbd.agb.site(r).takeoffs(1);
            X = trainOf(tc.B);
            X.push = struct('M', 20, 'M_lim', 100, 'F', 300, 'F_lim', 1500, 'M_start', 0, 'T_start', 0);
            c = gbd.agb.coupling(r, t, X, struct('next', false));
            way = X.depth + 10 + gbd.cad.rule('running_clearance') - t.room;
            tc.verifyEqual(c.flange_mm, way, 'RelTol', 1e-12);
            P = gbd.arch.parts(r);
            s = P.shafts(strcmp({P.shafts.key}, 'prop'));
            w = in.m_prop * in.g * way / 1000;
            q = shaft_check(s.d_o, s.d_i, s.T, s.M_alt + w + 20, s.F_a, s.T_lim, s.M_lim + in.nz_gyro * w + 100, s.F_a_lim, in);
            tc.verifyEqual(c.checks(strcmp({c.checks.code}, 'n_f')).value, q.n_f, 'RelTol', 1e-9);
            tc.verifyEqual(c.checks(strcmp({c.checks.code}, 'n_ult')).value, q.n_ult, 'RelTol', 1e-9);
        end

        function testAGivenDistanceHasTheBoxInIt(tc)
            % the distance from the bearing to the propeller that the user enters is the whole
            % one: the box adds nothing where it fits in, and what is missing where it does not
            r = designCase('M4');
            t = gbd.agb.site(r).takeoffs(1);
            X = trainOf(tc.B);
            X.push = struct('M', 0, 'M_lim', 0, 'F', 0, 'F_lim', 0, 'M_start', 0, 'T_start', 0);
            for f = {'overhang_mm', 'prop_cg_mm'}
                r.params.(f{1}) = NaN;
            end
            a = gbd.agb.coupling(r, t, X, struct('next', false));
            tc.verifyFalse(a.overhang.given);
            tc.verifyEqual(a.overhang.far, r.R.in.prop_overhang + a.flange_mm, 'RelTol', 1e-12);
            tc.verifyEqual(rem(a.overhang.ask, 5), 0);
            [r.params.overhang_mm, r.R.in.prop_overhang] = deal(1000);
            b = gbd.agb.coupling(r, t, X, struct('next', false));
            tc.verifyEqual([b.overhang.in, b.overhang.far, b.overhang.given], [1000, 1000, 1]);
            for q = b.checks(ismember({b.checks.code}, {'n_f', 'n_yield', 'n_ult', 'bearing'}))
                tc.verifyEqual(q.value, q.before, 'RelTol', 1e-9, q.code);
            end
            [r.params.overhang_mm, r.R.in.prop_overhang] = deal(10);
            c = gbd.agb.coupling(r, t, X, struct('next', false));
            s = gbd.arch.parts(r).shafts;
            d = s(strcmp({s.key}, 'prop')).d_o;
            tc.verifyEqual(c.overhang.far, ceil(1.7 * 0.22 * (1.6 * d + 20) + 25) + c.flange_mm, 'RelTol', 1e-12);
        end

        function testBranchFromTheDesign(tc)
            % the torsion model turns every shaft of the box at its speed; the propeller stays last
            r = tc.res;
            r.agb = tc.B;
            tc.verifyEqual(r.agb.J, [0.012 NaN NaN NaN]);   % the generator of the T700 example
            c = gbd.calc.torsion.designChain(r);
            m = gbd.calc.torsion.assemble(c.rotors, c.links);
            tc.verifyEqual(m.motions, 1);
            old = gbd.calc.torsion.designChain(tc.res);
            nS = numel(tc.B.W.shafts);
            tc.verifyEqual(height(c.rotors), height(old.rotors) + nS + 1);
            tc.verifyEqual(height(c.links), height(old.links) + 1 + numel(tc.B.meshes) + 1);
            tc.verifyEqual(c.rotors.name{end}, 'propeller');
            tc.verifyEqual(c.links.name{end}, 'prop_shaft');
            first = height(old.rotors);
            n = abs(m.ratio(first:first + nS - 1)).' * tc.res.R.in.n_PT;
            tc.verifyEqual(n, [tc.B.W.shafts.n], 'RelTol', 1e-9);
            tc.verifyEqual(abs(m.ratio(end)), abs(gbd.calc.torsion.assemble(old.rotors, old.links).ratio(end)), 'RelTol', 1e-9);
            g = find(strcmp(c.rotors.name, 'agb_acc_1'));
            tc.verifyEqual(c.rotors.J_kgm2(g), 0.012);
            tc.verifyEqual(abs(m.ratio(g)) * 22000, tc.B.W.shafts(find([tc.B.W.shafts.acc] == 1, 1)).n, 'RelTol', 1e-9);
            % the page takes the whole chain, with a name for every part
            s = gbd.calc.torsion.designSets(r);
            tc.verifyGreaterThanOrEqual(height(s.values.rotors), height(c.rotors));
            words = gbd.ui.str('en');
            tc.verifyTrue(all(isfield(words, strcat('torsion_part_', c.rotors.name))));
            tc.verifyTrue(all(isfield(words, strcat('torsion_link_', c.links.name))));
        end

        function testInertiaOfTheDriveShaft(tc)
            % a gear filled from the rim: J = m r^2 (2 - fill)/2, added up over the drive gears
            r = tc.res;
            r.agb = tc.B;
            b = gbd.agb.torsionBranch(r, 79e9, 1);
            J = 0;
            for g = tc.B.W.gears([tc.B.W.gears.shaft] == 1)
                d = g.z * g.mn;
                fill = 0.75 - 0.30 * min(max((d - 60) / 60, 0), 1);
                m = 7.85e-6 * pi / 4 * d^2 * g.b * fill;
                J = J + m * (d / 2000)^2 * (2 - fill) / 2;
            end
            tc.verifyEqual(b.rotors{1, 2}, J, 'RelTol', 1e-9);
        end

        function testAccessoryWithoutInertia(tc)
            % its branch ends at the pad, and the branch says for which accessories
            r = tc.res;
            r.agb = tc.B;
            b = gbd.agb.torsionBranch(r, 79e9, 1);
            tc.verifyEqual(b.open, find(isnan(tc.B.J)));
            tc.verifyEqual(sum(startsWith(b.rotors(:, 1), 'agb_acc_')), sum(~isnan(tc.B.J)));
        end

        function testPowerToThePropeller(tc)
            % engine power less the accessories and the losses of both gearboxes
            l = tc.B.losses;
            D = gbd.calc.efficiency.designLosses(tc.res);
            tc.verifyEqual(l.P_engine, 895e3);
            tc.verifyEqual(l.P_reducer, D.P_loss, 'RelTol', 1e-12);
            tc.verifyEqual(l.P_prop, 895e3 - l.P_acc - l.P - D.P_loss, 'RelTol', 1e-12);
            tc.verifyEqual(l.eta, l.P_acc / (l.P_acc + l.P), 'RelTol', 1e-12);
            % the published list of the CT7-9 takes 62.8 kW of its 1,305 kW
            A = agbCase('ct7_9').A;
            tc.verifyEqual(sum([A.T] .* [A.n]) * pi / 30, 62.8e3, 'RelTol', 1e-3);
            % one mesh and one bearing again by the calculator's own functions
            oil = gbd.calc.shared.oil('mil23699', 115);
            leaf = find(arrayfun(@(e) ~any([tc.B.W.gears.parent] == e.gear) && ~any(tc.B.W.host == e.shafts(2)), tc.B.meshes), 1);
            e = tc.B.meshes(leaf);
            q = gbd.calc.efficiency.meshLoss(e.s.g, e.F * e.s.g.d1 / 2000, e.n, oil.eta, 0.3, 0.8);
            k = find(strcmp({l.items.kind}, 'mesh'));
            tc.verifyEqual(l.items(k(leaf)).P, q.P_loss, 'RelTol', 1e-9);
        end

        function testWithoutTheAccessoryGearbox(tc)
            % no accessory gearbox, or one that was not found: torsion and losses bit for bit
            r = tc.res;
            a = resultHash({gbd.calc.torsion.designChain(r), gbd.calc.efficiency.designLosses(r)});
            r.agb = [];
            tc.verifyEqual(resultHash({gbd.calc.torsion.designChain(r), gbd.calc.efficiency.designLosses(r)}), a);
            r.agb = gbd.agb.run([], []);
            tc.verifyEqual(resultHash({gbd.calc.torsion.designChain(r), gbd.calc.efficiency.designLosses(r)}), a);
        end
    end
end

function acc = listOf(res)
acc = gbd.agb.list(gbd.agb.defaults('study_t700'), res);
end

function X = trainOf(B)
% The train of a result as gbd.agb.sizeTrain gives it.
X = struct('plan', B.plan, 'W', B.W, 'meshes', B.meshes, 'planes', B.planes, 'L', B.L, 'depth', B.depth, ...
    'shafts', B.shafts, 'quill', B.quill, 'push', B.push);
end

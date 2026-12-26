classdef OilCircuitTest < matlab.unittest.TestCase
    %OILCIRCUITTEST The oil circuit (gbd.calc.lube.circuit, orifice, coldStart, oilAt).
    %
    %   Expected values: those of an independent Python solution of the oil circuit of the
    %   T700 example (tests/fixtures/oil/step32_test_cases.csv, cases TC67 to TC69) for
    %   its own circuit (oil_network.txt beside it); hand calculations for the rest.

    methods (Test)
        function testContinuousPower(tc)
            [B, op] = earlier();
            S = gbd.calc.lube.circuit(B, op);
            T = expected('TC67');
            tc.verifyEqual(S.p_manifold, T.p_m, 'RelTol', 1e-3);
            tc.verifyEqual(S.p_pump, T.p_out, 'RelTol', 1e-3);
            tc.verifyEqual(S.Q_net, T.Q_net, 'RelTol', 1e-3);
            tc.verifyEqual(S.Q_return, T.Q_prv, 'RelTol', 2e-3);     % a difference of two flows
            tc.verifyEqual(min(S.jets.p), T.p_jet_min, 'RelTol', 1e-3);
            tc.verifyEqual(height(S.jets), 32);
            for j = 1:32
                tc.verifyEqual(S.jets.Q(j), T.(sprintf('Q_jet%02d', j)), 'RelTol', 1e-3);
            end
            tc.verifyEqual([S.bypass.filter, S.bypass.cooler, S.loop], [false false true]);
            tc.verifyEqual(S.Q_relief, 0);
        end

        function testGroundIdle(tc)
            [B, op] = earlier();
            op.share = 0.6;
            S = gbd.calc.lube.circuit(B, op);
            T = expected('TC68');
            tc.verifyEqual([S.p_manifold, S.Q_net], [T.p_m, T.Q_net], 'RelTol', 1e-3);
            tc.verifyEqual(min(S.jets.Q ./ S.jets.need), T.ratio_min, 'RelTol', 1e-3);
            tc.verifyEqual(S.Q_return, 0);
        end

        function testColdStart(tc)
            [B, op] = earlier();
            [op.share, op.T_C] = deal(0.6, -40);
            T = expected('TC69');
            % 6.8 L of oil and 30 % of the 107.66 kg of that gearbox
            C = 6.8 * 1.0035 * 2 + 0.3 * 107.66 * 0.5;
            c = gbd.calc.lube.coldStart(B, op, struct('C_kJK', C, 'P_kW', 2.5));
            tc.verifyEqual(c.first.Q_relief, T.Q_relief, 'RelTol', 1e-3);
            tc.verifyEqual(c.first.p_pump, op.p_relief, 'RelTol', 1e-6);
            tc.verifyTrue(c.first.bypass.filter);
            tc.verifyFalse(c.first.loop);
            tc.verifyEqual([c.T_fed, c.t_s], [T.T_ok, T.t_ok], 'RelTol', 5e-3);
            tc.verifyGreaterThanOrEqual(diff(c.ratio), 0);
            tc.verifyEqual(c.ratio(1), 0);
            tc.verifyGreaterThan(c.ratio(end), 0.5);
            % jets that ask for ten times as much are not fed in warm oil either
            for k = 1:numel(B)
                for j = 1:numel(B(k).jets)
                    B(k).jets(j).need_Lmin = 10 * B(k).jets(j).need_Lmin;
                end
            end
            c = gbd.calc.lube.coldStart(B, op);
            tc.verifyTrue(isnan(c.T_fed) && isnan(c.t_s));
        end

        function testCentrifugalPressure(tc)
            % by hand: 1000 rpm, w = 104.72 rad/s; from 40 to 60 mm: rho w² (0.06² - 0.04²)/2
            op = struct('T_C', 100, 'K_sleeve', 0);
            jet = jetOf(0.6, 60);
            still = branchOf(jet, 500, 8);
            turning = still;
            [turning.rotating, turning.rpm, turning.r_feed_mm] = deal(true, 1000, 40);
            a = gbd.calc.lube.circuit(still, op).jets;
            b = gbd.calc.lube.circuit(turning, op).jets;
            rho = 974.9 * (1 - 7.6e-4 * 85);
            tc.verifyEqual(b.p - a.p, rho * 104.7198^2 * (0.06^2 - 0.04^2) / 2000, 'AbsTol', 0.2);
            % towards the axis the turning costs pressure
            turning.r_feed_mm = 80;
            tc.verifyLessThan(gbd.calc.lube.circuit(turning, op).jets.Q, a.Q);
        end

        function testAJetThatStandsBesideTurningOnes(tc)
            % the line of a carrier that feeds a bearing beside it as well: this jet stands still, so
            % the speed changes the flow of the other only
            op = struct('K_sleeve', 0);
            still = branchOf([jetOf(0.8, 0), jetOf(0.8, 60)], 500, 30);      % so wide that it costs no pressure
            turning = still;
            [turning.rotating, turning.rpm, turning.r_feed_mm] = deal(true, 1000, 40);
            a = gbd.calc.lube.circuit(still, op).jets;
            b = gbd.calc.lube.circuit(turning, op).jets;
            rho = 974.9 * (1 - 7.6e-4 * 85);
            tc.verifyEqual(b.p - a.p, [0; rho * 104.7198^2 * (0.06^2 - 0.04^2) / 2000], 'AbsTol', 0.2);
        end

        function testBlockedBranch(tc)
            [B, op] = earlier();
            full = gbd.calc.lube.circuit(B, op);
            B(2).bore_mm = 0;
            B(3).jets(2).d_mm = 0;
            S = gbd.calc.lube.circuit(B, op);
            tc.verifyEqual(S.Q_branch(2), 0);
            on = S.jets.branch == "3";
            tc.verifyEqual(S.jets.Q(on) > 0, [true; false; true]);
            % the valve holds the manifold, so the others keep their flow
            other = ~ismember(S.jets.branch, ["2", "3"]);
            tc.verifyEqual(S.jets.Q(other), full.jets.Q(other), 'RelTol', 1e-9);
            tc.verifyGreaterThan(S.Q_return, full.Q_return);
            % at idle the pump is the limit: the others get what the blocked ones leave
            op.share = 0.6;
            idle = gbd.calc.lube.circuit(B, op);
            tc.verifyGreaterThan(idle.p_manifold, 296.456);
        end

        function testFlowsAddUp(tc)
            [B, op] = earlier();
            for state = [1 100; 0.6 100; 0.6 -40; 0.6 0; 0.1 60; 0 100].'
                [op.share, op.T_C] = deal(state(1), state(2));
                S = gbd.calc.lube.circuit(B, op);
                tc.verifyEqual(S.Q_net + S.Q_return + S.Q_relief, S.Q_pump, 'AbsTol', 1e-9);
                tc.verifyEqual(sum(S.jets.Q) + S.Q_other, S.Q_net, 'AbsTol', 1e-6);
                tc.verifyEqual(sum(S.Q_branch) + S.Q_other, S.Q_net, 'AbsTol', 1e-6);
                tc.verifyLessThanOrEqual(S.p_pump, op.p_relief * (1 + 1e-6));
                tc.verifyTrue(all(isfinite(S.jets.Q)) && all(S.jets.Q >= 0));
            end
        end

        function testTurningJetsThatOutrunTheirTube(tc)
            % a long thin tube to jets far out on a fast carrier: they get what the tube brings
            B = branchOf([jetOf(3, 300), jetOf(3, 300)], 40000, 4);
            [B.rotating, B.rpm, B.r_feed_mm] = deal(true, 6000, 20);
            S = gbd.calc.lube.circuit(B, struct('T_C', 100));
            tc.verifyGreaterThan(S.Q_branch, 0);
            oil = gbd.calc.lube.oilAt('mil23699', 100);
            P = gbd.calc.lube.pipe(S.Q_branch, 4, 40, 0, oil.nu, oil.rho);
            tc.verifyEqual(P.regime, 'laminar');
            tc.verifyEqual(P.dp + 1.5 * oil.rho * P.v^2 / 2000, 550, 'RelTol', 1e-6);
        end

        function testOrifice(tc)
            % by hand: 0.6 L/min through 1 mm: v = 12.732 m/s; 5 mm²/s: Re 2546.5;
            % 1/Cd = 1/0.7 + 20 x 5.5/2546.5 = 1.47177; 950 kg/m³: 166.79 kPa
            [dp, Cd, Re] = gbd.calc.lube.orifice(0.6, 1, 5, 950, 0.7, 2);
            tc.verifyEqual([dp, 1 / Cd, Re], [166.79, 1.47177, 2546.5], 'RelTol', 1e-4);
            % thicker oil passes worse
            tc.verifyGreaterThan(gbd.calc.lube.orifice(0.6, 1, 50, 950, 0.7, 2), dp);
            tc.verifyEqual(gbd.calc.lube.orifice([0 0.6], [1 1], 5, 950, 0.7, 2), [0 dp]);
        end

        function testOilInTheCold(tc)
            % the data sheets: -40, 40 and 100 °C
            T = gbd.lib.readLibrary(which('oils_cold.csv'), {'T_cold', 'nu_cold'});
            tc.verifyEqual(sort(T.id), sort(gbd.calc.shared.oil().id));
            tc.verifyTrue(all(startsWith(T.source_url, 'https://')));
            tc.verifyTrue(all(~cellfun(@isempty, regexp(cellstr(T.read_date), '^\d{4}-\d{2}-\d{2}$', 'once'))));
            o = gbd.calc.lube.oilAt('mil23699', [-40 40 100]);
            tc.verifyEqual(o.nu, [7950 24.2 4.97], 'RelTol', 1e-9);
            o = gbd.calc.lube.oilAt('mil7808', [-40 40 100]);
            tc.verifyEqual(o.nu, [2400 12 3.1], 'RelTol', 1e-9);
            % from 40 °C up it is the oil of the other calculators, below it is thinner than
            % their line
            a = gbd.calc.shared.oil('mil23699', [-40 60]);
            b = gbd.calc.lube.oilAt('mil23699', [-40 60]);
            tc.verifyEqual(b.nu(2), a.nu(2));
            tc.verifyLessThan(b.nu(1), a.nu(1));
            tc.verifyEqual([b.rho, b.cp], [a.rho, a.cp]);
            tc.verifyEqual(b.eta, b.nu .* b.rho * 1e-3, 'RelTol', 1e-12);
            tc.verifyTrue(isnan(gbd.calc.lube.oilAt('water', 20).nu));
        end

        function testFast(tc)
            [B, op] = earlier();
            [op.share, op.T_C] = deal(0.6, -40);
            tc.verifyLessThan(timeit(@() gbd.calc.lube.coldStart(B, op)), 50);     % only a runaway trips it
        end
    end
end

function [B, op] = earlier()
% The oil circuit of the T700 example: branch<k> = length bore bends rotating r_feed jets,
% jet<k>_<j> = bore drilling need radius rated_flow nozzle.
text = readlines(fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'oil', 'oil_network.txt'));
V = struct();
for line = reshape(text(contains(text, '=') & ~startsWith(text, '#')), 1, [])
    part = strtrim(split(line, '='));
    V.(part(1)) = str2double(split(part(2))).';
end
for k = V.n_branch:-1:1
    b = V.(sprintf('branch%d', k));
    jets = [];
    for j = 1:b(6)
        q = V.(sprintf('jet%d_%d', k, j));
        jets = [jets, struct('d_mm', q(1), 'need_Lmin', q(3), 'nom_Lmin', q(5), ...
            'drill_mm', V.d_branch, 'drill_L_mm', q(2), 'r_mm', q(4))]; %#ok<AGROW>
    end
    B(k) = struct('id', sprintf('%d', k), 'length_mm', b(1), 'bore_mm', b(2), 'bends', b(3), ...
        'rotating', b(4) == 1, 'rpm', 1700, 'r_feed_mm', b(5), 'jets', jets);
end
oil = struct('nu40', 27.6, 'nu100', 5.1, 'rho15', 1003.5, 'alpha_rho', 7e-4, 'cp', 2000, ...
    'nu_cold', 11000, 'T_cold', -40);
op = struct('share', 1, 'T_C', 100, 'oil', oil, 'Q_pump', V.Qp100, 'p_relief', 1100, ...
    'other_mm', [V.d_pcu, V.d_leak], ...
    'cooler', struct('dp', V.cool_dp0, 'Q', V.cool_Q0, 'nu', V.cool_nu0, 'bypass', 240));
end

function T = expected(name)
R = readtable(fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'oil', 'step32_test_cases.csv'), ...
    'TextType', 'string', 'Delimiter', ',');
R = R(R.tc == name, :);
T = cell2struct(num2cell(R.expected), cellstr(R.quantity), 1);
end

function j = jetOf(d, r)
j = struct('d_mm', d, 'need_Lmin', 0.2, 'nom_Lmin', Inf, 'drill_mm', 5, 'drill_L_mm', 20, 'r_mm', r);
end

function b = branchOf(jets, L, bore)
b = struct('id', 'one', 'length_mm', L, 'bore_mm', bore, 'bends', 0, 'rotating', false, ...
    'rpm', 0, 'r_feed_mm', 0, 'jets', jets);
end

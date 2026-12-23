classdef ThermNetworkTest < matlab.unittest.TestCase
    %THERMNETWORKTEST The core of the thermal network (gbd.therm): resistances and oil streams
    %   in closed form, a single mass warming up, the energy balance of a network with links,
    %   oil and air, steady and over time, networks without heat or without a way out, the range of a result for
    %   uncertain coefficients, and the texts and sources of the coefficients and materials.

    methods (Test)

        function testCylinderWall(tc)
            % ln(60/40)/(2 pi 38 0.05)
            tc.verifyEqual(gbd.therm.wall('cylinder', 38, 40, 60, 50), 0.0339641, 'RelTol', 1e-5);
            tc.verifyEqual(gbd.therm.wall('cylinder', 38, 60, 40, 50), 0.0339641, 'RelTol', 1e-5);
            tc.verifyEqual(gbd.therm.wall('bar', 138, 200, 500), 0.2 / (138 * 500e-6), 'RelTol', 1e-12);
            tc.verifyEqual(gbd.therm.wall('film', 20, 1e6), 0.05, 'RelTol', 1e-12);
            tc.verifyEqual(gbd.therm.wall('cylinder', 38, 40, 40, 0), 0);
            tc.verifyEqual(gbd.therm.wall('film', 20, 0), Inf);
            tc.verifyError(@() gbd.therm.wall('cylinder', 38, 0, 60, 50), 'gbd:therm:wall');
            tc.verifyError(@() gbd.therm.wall('cone', 38, 1), 'gbd:therm:wall');
        end

        function testStream(tc)
            % 0.02 kg/s of 2010 J/(kg K), half of it on 0.01 m² at 3000 W/(m² K): the oil that
            % touches takes 1 - exp(-30/20.1) = 0.775198 of what it can, 15.5815 W/K
            N = oneStream(1000, 0.02 * 2010, 3000 * 0.01, 0.5);
            r = gbd.therm.solve(N);
            tc.verifyEqual(at(r, 'part') - 100, 1000 / 15.5815, 'RelTol', 1e-5);
            % all of the heat ends in the mixed oil
            tc.verifyEqual(at(r, 'out') - 100, 1000 / 40.2, 'RelTol', 1e-12);
            % however large the surface, the oil takes no more than it can carry
            for hA = [1, 100, 1e4, Inf]
                r = gbd.therm.solve(oneStream(1000, 40.2, hA, 0.5));
                tc.verifyGreaterThanOrEqual(at(r, 'part') - 100, 1000 / 20.1 * (1 - 1e-12));
            end
            tc.verifyEqual(at(r, 'part') - 100, 1000 / 20.1, 'RelTol', 1e-12);
        end

        function testOneMassStep(tc)
            % 5000 J/K, 40 W/K to 0 °C, 1000 W: 100 steps of 1 s give 25 (1 - 1.008^-100)
            N = gbd.therm.network();
            N = gbd.therm.addNode(N, 'mass', 5000, 1000);
            N = gbd.therm.addNode(N, 'air', [], [], 0);
            N = gbd.therm.addLink(N, 'mass', 'air', 40);
            r = gbd.therm.march(N, 0:100, 0);
            tc.verifyEqual(r.T(end, 1), 13.7310, 'AbsTol', 1e-4);
            tc.verifyEqual(r.T(end, 1), 25 * (1 - 1.008^-100), 'RelTol', 1e-12);
            exact = 25 * (1 - exp(-0.8));
            tc.verifyEqual(exact, 13.7668, 'AbsTol', 1e-4);
            % half the step halves the error; one endless step is the steady state
            fine = gbd.therm.march(N, 0:0.5:100, 0);
            tc.verifyEqual((exact - fine.T(end, 1)) / (exact - r.T(end, 1)), 0.5, 'AbsTol', 0.01);
            far = gbd.therm.march(N, [0 1e12], 0);
            tc.verifyEqual(far.T(end, 1), gbd.therm.solve(N).T(1), 'RelTol', 1e-9);
            % the network may change on the way: the heat is cut off after 50 s
            r = gbd.therm.march(N, 0:100, 0, @cutOff);
            tc.verifyEqual(r.T(end, 1), 25 * (1 - 1.008^-50) * 1.008^-50, 'RelTol', 1e-12);
            tc.verifyError(@() gbd.therm.march(N, [0 0], 0), 'gbd:therm:time');
        end

        function testEnergyBalance(tc)
            % a random network of 40 nodes with links, oil in a circle and air: all heat made
            % leaves it, and every node keeps what it gets
            s = RandStream('mt19937ar', 'Seed', 0);
            for trial = 1:5
                N = randomNetwork(s);
                r = gbd.therm.solve(N);
                tc.verifyLessThan(abs(r.balance), 1e-9);
                f = r.flow;
                leaves = sum([f(ismember({f.to}, {'air', 'feed'})).W]) - sum([f(ismember({f.from}, {'air', 'feed'})).W]);
                tc.verifyEqual(leaves, r.Q, 'RelTol', 1e-9);
            end
        end

        function testEnergyBalanceOverTime(tc)
            % in every step the heat made is what leaves plus what the parts keep
            s = RandStream('mt19937ar', 'Seed', 0);
            N = randomNetwork(s);
            t = [0 1 3 10 100 1000];
            r = gbd.therm.march(N, t, 20);
            [air, feed, sump] = deal(find(strcmp(N.id, 'air')), find(strcmp(N.id, 'feed')), strcmp(N.id, 'sump'));
            for k = 2:numel(t)
                T = r.T(k, :).';
                kept = sum(N.C .* (T - r.T(k - 1, :).')) / (t(k) - t(k - 1));
                W = N.link.G .* (T(N.link.from) - T(N.link.to));
                out = sum(W(N.link.to == air)) - sum(W(N.link.from == air)) ...
                    + N.stream.mcp(end) * (T(sump) - T(feed));
                tc.verifyEqual(kept + out, sum(N.Q), 'RelTol', 1e-9);
            end
        end

        function testNoLossMeansOilTemperature(tc)
            % without heat and with the air at the temperature of the oil nothing differs from it
            s = RandStream('mt19937ar', 'Seed', 0);
            N = randomNetwork(s);
            N.Q(:) = 0;
            N.T(strcmp(N.id, 'air')) = 100;
            N.T(strcmp(N.id, 'feed')) = 100;
            r = gbd.therm.solve(N);
            tc.verifyEqual(r.T, 100 * ones(size(r.T)), 'AbsTol', 1e-9);
            tc.verifyLessThan(abs(r.balance), 1e-9);
        end

        function testClosedHousingGivesAllToTheOil(tc)
            % no heat to the air: the return oil carries all of it, Q = mcp (T_sump - T_feed)
            s = RandStream('mt19937ar', 'Seed', 0);
            N = randomNetwork(s);
            toAir = N.link.to == find(strcmp(N.id, 'air')) | N.link.from == find(strcmp(N.id, 'air'));
            N.link.G(toAir) = 0;
            r = gbd.therm.solve(N);
            back = N.stream.mcp(strcmp(N.stream.id, 'return'));
            tc.verifyEqual(back * (at(r, 'sump') - 100), r.Q, 'RelTol', 1e-9);
            f = r.flow(strcmp({r.flow.kind}, 'return'));
            tc.verifyEqual(f.W, r.Q, 'RelTol', 1e-9);
        end

        function testRollersAgainstTheirRings(tc)
            % the contacts of a roller bearing, summed here roller angle by roller angle: the
            % load on half of the circle, the band of Hertz, the heat that enters steel while
            % the band passes, all rollers side by side
            [F, Z, D, L, dm, n, k, a] = deal(60000, 18, 19.5, 29.5, 140, 709, 46, 1.2e-5);
            [R, A] = gbd.therm.rollerContact(struct('count', 1, 'type', 'roller', 'Z', Z, 'D_w', D, 'L', L, 'd_m', dm, ...
                'n', n, 'F_t', F, 'F_0', 0, 'k', k, 'alpha', a), 1, 1);
            around = @(f) Z / pi * integral(f, 0, pi / 2, 'RelTol', 1e-10);        % both sides, over 2 pi
            Q = F / around(@(t) cos(t).^(19 / 9));                                % the roller at the top [N]
            tc.verifyEqual(Q, 4.085 * F / Z, 'RelTol', 1e-3);
            s = D / dm;
            v = n * pi / 30 * dm / 1000 * (1 - s^2) / 4;
            E = 206000 / (2 * (1 - 0.3^2));
            for j = 1:2
                r = D / 2 * (1 + (2 * j - 3) * s);                                  % 1/r = 2/D_w + 1/raceway inside
                b = @(t) 1e-3 * sqrt(4 * Q * cos(t).^(10 / 9) * r / (pi * E * L));  % half the width [m]
                tc.verifyEqual(A(j), 1e6 * around(@(t) 2 * b(t) * L / 1000), 'RelTol', 1e-6);
                G = around(@(t) k * L / 1000 * sqrt(2 * b(t) * v / (pi * a)));
                tc.verifyEqual(1 / R(j), G, 'RelTol', 1e-6);
            end
        end

        function testContactsFollowLoadAndSpeed(tc)
            % line contact: area with the root of the load. Ball: the ellipse of Hertz with its
            % power 2/3. No contact without load or at rest
            x = struct('count', 2, 'type', 'roller', 'Z', 15, 'D_w', 12, 'L', 14, 'd_m', 90, 'n', 4000, ...
                'F_t', 8000, 'F_0', 0, 'k', 46, 'alpha', 1.2e-5);
            for q = {'roller', 1 / 2, -1 / 4; 'ball', 2 / 3, -1 / 2}.'
                x.type = q{1};
                [R1, A1] = gbd.therm.rollerContact(x, 1, 1);
                [R2, A2] = gbd.therm.rollerContact(x, 0.5, 1);
                tc.verifyEqual(A2 ./ A1, 0.5^q{2} * [1 1], 'RelTol', 1e-9, q{1});
                tc.verifyEqual(R2 ./ R1, 0.5^q{3} * [1 1], 'RelTol', 1e-9, q{1});
                [R3, A3] = gbd.therm.rollerContact(x, 1, 0.25);
                tc.verifyEqual([R3 ./ R1, A3 ./ A1], [2 2 1 1], 'RelTol', 1e-9, q{1});
                [~, A4] = gbd.therm.rollerContact(x, 0, 1);
                [~, A5] = gbd.therm.rollerContact(x, 1, 0);
                tc.verifyEqual([A4, A5], zeros(1, 4), q{1});
            end
            % a planet at no torque still presses its rollers with its centrifugal force
            [x.type, x.F_0] = deal('planet', 500);
            [~, A1] = gbd.therm.rollerContact(x, 0, 1);
            [~, A2] = gbd.therm.rollerContact(x, 0, 0.5);
            tc.verifyEqual(A2 ./ A1, [0.5 0.5], 'RelTol', 1e-9);
        end

        function testRollersGiveHeatToTheirRings(tc)
            % the planet bearing of the helicopter case: the planet is hot from its teeth, the pin
            % is not. Where they touch, the rollers take heat from the planet and hand it to the
            % pin: the planet gets cooler, the pin warmer, the rollers come closer to the planet
            c = gbd.therm.coef();
            K = cell2struct(num2cell(c.mid), cellstr(c.id), 1);
            with = gbd.therm.helicopter(1, K).r;
            K.roller_film = 1e-6;
            without = gbd.therm.helicopter(1, K).r;
            gap = @(r) at(r, 'planet.body') - at(r, 'planet_rollers.roller');
            tc.verifyGreaterThan(gap(with), 0);
            tc.verifyLessThan(gap(with), 0.8 * gap(without));
            tc.verifyLessThan(at(with, 'planet.body'), at(without, 'planet.body'));
            tc.verifyGreaterThan(at(with, 'planet_pin'), at(without, 'planet_pin'));
            tc.verifyLessThan(abs([with.balance, without.balance]), [1e-9 1e-9]);
        end

        function testCornerIsWorseThanAnySingleChange(tc)
            % a part cooled by a jet and by its seat; one number falls with both, the other,
            % a difference of two temperatures, moves both ways
            ids = {'jet_flank', 'jet_catch', 'seat', 'case_air'};
            read = @(r) [at(r, 'part'), at(r, 'part') - at(r, 'case')];
            c = gbd.therm.corner(@seated, ids, read);
            tc.verifySize(c.at_lo, [4 2]);
            for j = 1:2
                single = c.mid(j) + [c.at_lo(:, j); c.at_hi(:, j)];
                tc.verifyGreaterThan(c.hi(j), max(single));
                tc.verifyLessThan(c.lo(j), min(single));
                tc.verifyTrue(c.lo(j) <= c.mid(j) && c.mid(j) <= c.hi(j));
                % the coefficients of the corner give it again
                x = read(gbd.therm.solve(seated(c.K_hi(j))));
                tc.verifyEqual(x(j), c.hi(j), 'RelTol', 1e-12);
                x = read(gbd.therm.solve(seated(c.K_lo(j))));
                tc.verifyEqual(x(j), c.lo(j), 'RelTol', 1e-12);
            end
            % at the ends of the range: less cooling, hotter part
            tc.verifyEqual([c.K_hi(1).jet_flank, c.K_hi(1).jet_catch, c.K_hi(1).seat], [1000, 0.5, 2000]);
            % a result that one change alone moves further than all of them together: the nearness
            % to the temperature the part has with the best jet; that change is named
            K = c.K_mid;
            K.jet_flank = gbd.therm.coef('jet_flank').hi;
            T = at(gbd.therm.solve(seated(K)), 'part');
            c = gbd.therm.corner(@seated, {'jet_flank', 'case_air'}, @(r) -abs(at(r, 'part') - T));
            tc.verifyEqual(c.hi, 0, 'AbsTol', 1e-9);
            tc.verifyEqual(c.K_hi, K);
            % a coefficient without a part in it changes nothing
            c = gbd.therm.corner(@seated, {'film_wall'}, read);
            tc.verifyEqual([c.lo; c.hi], [c.mid; c.mid], 'RelTol', 1e-12);
        end

        function testEveryCoefficientHasASource(tc)
            T = gbd.therm.coef();
            tc.verifyEqual(T.Properties.VariableNames, {'id', 'lo', 'mid', 'hi', 'unit', 'source_tr', 'source_en', ...
                'source_url', 'read_date'});
            for k = 1:height(T)
                c = gbd.therm.coef(T.id(k));
                tc.verifyTrue(c.lo > 0 && c.lo < c.mid && c.mid < c.hi, c.id);
                tc.verifyTrue(~isempty(c.name_tr) && ~isempty(c.name_en) && ~isempty(c.unit), c.id);
                checkSource(tc, c);
            end
            for id = {'carb_steel', 'nitr_steel', 'bearing_steel', 'a357'}
                m = gbd.therm.material(id{1});
                tc.verifyTrue(all([m.k, m.cp, m.alpha, m.rho] > 0), id{1});
                checkSource(tc, m);
            end
            tc.verifyEqual(gbd.therm.material('a357').rho, 2680, 'RelTol', 1e-12);
            tc.verifyError(@() gbd.therm.coef('yok'), 'gbd:therm:coef');
            tc.verifyError(@() gbd.therm.material('yok'), 'gbd:therm:material');
        end

        function testTextsReadInBothLanguages(tc)
            % the names, the operating points and the sources hold no symbol in its source form
            root = fileparts(fileparts(mfilename('fullpath')));
            D = gbd.lib.readLibrary(fullfile(root, 'data', 'strings', 'therm.csv'), {});
            T = gbd.therm.coef();
            M = gbd.lib.readLibrary(fullfile(root, 'data', 'thermal', 'materials.csv'), {});
            texts = cellstr([D.tr; D.en; T.source_tr; T.source_en; M.source_tr; M.source_en]);
            for t = texts.'
                tc.verifyEmpty(notationLeaks(t{1}), t{1});
            end
            tc.verifyEqual(cellfun(@(s) numel(strfind(s, '%s')), cellstr(D.tr)), ...
                cellfun(@(s) numel(strfind(s, '%s')), cellstr(D.en)));
        end

        function testUnknownNodeNamed(tc)
            N = oneStream(1000, 40, 30, 0.5);
            for f = {@() gbd.therm.addLink(N, 'part', 'nowhere', 1), @() gbd.therm.addLink(N, 'nowhere', 'part', 1), ...
                    @() gbd.therm.addStream(N, 's', 1, 'nowhere', '', 0, 0, 'out'), ...
                    @() gbd.therm.addStream(N, 's', 1, 'feed', 'nowhere', 1, 1, 'out'), ...
                    @() gbd.therm.addStream(N, 's', 1, 'feed', '', 0, 0, 'nowhere')}
                e = caught(f{1});
                tc.verifyEqual(e.identifier, 'gbd:therm:unknown');
                tc.verifySubstring(e.message, 'nowhere');
            end
        end

        function testNetworksThatHaveNoSolution(tc)
            % a node nothing joins to a known temperature, and oil that comes from nowhere
            N = gbd.therm.addNode(oneStream(1000, 40, 30, 0.5), 'island', 1, 5);
            e = caught(@() gbd.therm.solve(N));
            tc.verifyEqual(e.identifier, 'gbd:therm:floating');
            tc.verifySubstring(e.message, 'island');
            N = gbd.therm.addNode(oneStream(1000, 40, 30, 0.5), 'more', 1, 0);
            N = gbd.therm.addStream(N, 'too much', 50, 'out', '', 0, 0, 'more');
            e = caught(@() gbd.therm.solve(N));
            tc.verifyEqual(e.identifier, 'gbd:therm:flow');
            tc.verifySubstring(e.message, 'out');
            % numbers and names that make no node, link or stream
            tc.verifyError(@() gbd.therm.addNode(N, 'part', 1, 0), 'gbd:therm:node');
            tc.verifyError(@() gbd.therm.addNode(N, 'x', -1, 0), 'gbd:therm:node');
            tc.verifyError(@() gbd.therm.addNode(N, 'x', 1, NaN), 'gbd:therm:node');
            tc.verifyError(@() gbd.therm.addLink(N, 'part', 'out', -1), 'gbd:therm:link');
            tc.verifyError(@() gbd.therm.addLink(N, 'part', 'part', 1), 'gbd:therm:link');
            tc.verifyError(@() gbd.therm.addStream(N, 's', 1, 'feed', 'part', 1, 1.2, 'out'), 'gbd:therm:stream');
        end

    end
end

function N = oneStream(Q, mcp, hA, share)
% A part with the heat Q, cooled only by oil of 100 °C that then leaves.
N = gbd.therm.network();
N = gbd.therm.addNode(N, 'part', 100, Q);
N = gbd.therm.addNode(N, 'feed', [], [], 100);
N = gbd.therm.addNode(N, 'out', 0, 0);
N = gbd.therm.addStream(N, 'jet', mcp, 'feed', 'part', hA, share, 'out');
end

function N = seated(K)
% A hot part in a housing: a jet of oil, a seat, and the housing in the air.
N = oneStream(1000, 40, K.jet_flank * 0.01, K.jet_catch);
N = gbd.therm.addNode(N, 'case', 100, 0);
N = gbd.therm.addNode(N, 'air', [], [], 20);
N = gbd.therm.addLink(N, 'part', 'case', K.seat * 0.002, 'seat', 'seat');
N = gbd.therm.addLink(N, 'case', 'air', K.case_air * 0.5, 'air', 'case_air');
end

function N = randomNetwork(s)
% Forty parts at random: links between neighbours and to the air, oil past each of them that
% mixes in the sump and goes back to the feed.
N = gbd.therm.network();
N = gbd.therm.addNode(N, 'air', [], [], 20);
N = gbd.therm.addNode(N, 'feed', [], [], 100);
N = gbd.therm.addNode(N, 'sump', 0, 0);
total = 0;
for k = 1:40
    id = sprintf('n%d', k);
    N = gbd.therm.addNode(N, id, 100 * rand(s), 1000 * rand(s));
    if k > 1
        N = gbd.therm.addLink(N, id, sprintf('n%d', randi(s, k - 1)), 100 * rand(s));
    end
    if mod(k, 3) == 0
        N = gbd.therm.addLink(N, 'air', id, rand(s));
    end
    mcp = 50 * rand(s);
    total = total + mcp;
    N = gbd.therm.addStream(N, ['past ' id], mcp, 'feed', id, 100 * rand(s), rand(s), 'sump');
end
N = gbd.therm.addStream(N, 'return', total, 'sump', '', 0, 0, 'feed');
end

function N = cutOff(N, t, ~)
% The heat of the mass ends after 50 s.
N.Q(strcmp(N.id, 'mass')) = 1000 * (t <= 50);
end

function T = at(r, id)
T = r.T(strcmp(r.id, id));
end

function checkSource(tc, c)
% A report with its link and the day it was read, or an assumption with its reason.
for lang = {'tr', 'en'}
    s = c.(['source_' lang{1}]);
    tc.verifyNotEmpty(s, c.id);
end
if isempty(c.source_url)
    tc.verifyMatches(c.source_tr, '^uygulamanın varsayımı: .{20,}', c.id);
    tc.verifyMatches(c.source_en, '^assumption of the app: .{20,}', c.id);
    tc.verifyEmpty(c.read_date, c.id);
else
    for u = strsplit(c.source_url, ' | ')
        tc.verifyMatches(u{1}, '^https://\S+$', c.id);
    end
    tc.verifyMatches(c.read_date, '^\d{4}-\d\d-\d\d$', c.id);
end
end

function e = caught(f)
% The error a call raises.
e = MException('gbd:none', 'none');
try
    f();
catch e
end
end

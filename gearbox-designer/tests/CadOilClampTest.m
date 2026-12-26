classdef CadOilClampTest < matlab.unittest.TestCase
    %CADOILCLAMPTEST The supports of the oil tubes: how long a tube may run free
    %   (gbd.cad.oil.span), the clamps of the outer tubes (gbd.cad.oil.clamps, gbd.cad.oil.clamp)
    %   and their posts, screws and inserts in the plan. Values by hand, lengths measured along
    %   the planned middle lines, metal checked with points held against the planned features.

    properties (TestParameter)
        code = {'M0', 'M1', 'M2', 'M3', 'M4', 'pt6a_1971', 'M1s', 'M4s', 'pt6a_1971s', ...
            'kept_t56_a1', 'kept_ct7_9', 'kept_ct7_9_plain', 'kept_m601e', 'kept_twd10b', 'kept_study_t700'}
        engine = {'t56_a1', 'ct7_9', 'ct7_9_plain', 'm601e', 'twd10b', 'study_t700'}
    end

    methods (Test)
        function testFreeLengthByHand(tc)
            % tube 8/6 mm of steel, E 193 GPa, 8027 kg/m³, oil 900 kg/m³: EI = 26.527 N m²,
            % 0.20197 kg/m. At 440 Hz: sqrt(pi²/(2 pi 440) sqrt(26.527/0.20197)) = 0.20227 m,
            % with a free end sqrt(3.516/(2 pi 440) ...) = 0.12073 m. At 50 Hz it would be 0.6 m:
            % there the table counts, 18 in for a tube of 5/16 in
            [L, table, bend] = gbd.cad.oil.span(8, 6, false, 900, 440);
            tc.verifyEqual([L, table, bend], [202.2708, 457.2, 202.2708], 'RelTol', 1e-5);
            tc.verifyEqual(gbd.cad.oil.span(8, 6, true, 900, 440), 120.7280, 'RelTol', 1e-5);
            [L, ~, bend] = gbd.cad.oil.span(8, 6, false, 900, 50);
            tc.verifyEqual([L, bend], [457.2, 600.0323], 'RelTol', 1e-5);
            % a diameter between two rows takes the shorter distance, 1/4 in: 16 in
            [~, table] = gbd.cad.oil.span(7.9, 6, false, 900, 440);
            tc.verifyEqual(table, 406.4);
        end

        function testNoOuterTubeRunsTooFar(tc, code)
            [Y, ~, lube] = oilCase(tc, code);
            f_need = gbd.cad.oil.size('tube_margin') * lube.n_max / 60;
            long = false;
            for b = Y.branches
                step = vecnorm(diff(b.outer), 2, 2);
                own = Y.clamps(strcmp({Y.clamps.branch}, b.id));
                s = zeros(1, 0);
                for q = own                                % its place along the tube, on a straight piece
                    for i = 1:numel(step)
                        u = (b.outer(i + 1, :) - b.outer(i, :)) / step(i);
                        x = (q.at - b.outer(i, :)) * u.';
                        if x > q.width / 2 && x < step(i) - q.width / 2 && norm(q.at - b.outer(i, :) - x * u) < 1e-6
                            tc.verifyEqual(abs(u * q.u.'), 1, 'AbsTol', 1e-9, q.id);
                            s(end + 1) = sum(step(1:i - 1)) + x; %#ok<AGROW>
                        end
                    end
                end
                tc.verifyNumElements(s, numel(own), b.id);
                free = diff([0, sort(s), sum(step)]);
                tc.verifyEqual(b.spans_mm, free, 'AbsTol', 1e-6, b.id);
                most = gbd.cad.oil.span(b.tube_mm, b.bore_mm, false, lube.jet.rho, f_need);
                tc.verifyEqual(b.span_mm, most, 'RelTol', 1e-9, b.id);
                long = long || max(free) > most + 1e-6;
            end
            tc.verifyEqual(any(strcmp({Y.findings.code}, 'tube_clamp')), long);
            tc.verifyNotEmpty(Y.clamps);
        end

        function testTubesToANoseAreHeld(tc)
            % the highest frequency the tubes have to stay above, 660 Hz: 152 mm at most for
            % the thinnest tube that carries its oil. The tube to the front bearing takes a way along
            % which it can be held: over the wide part of the housing, then down to the nose. Where that
            % is not enough it is made wider, for a wider tube may be longer
            Y = oilCase(tc, 'pt6a_1971');
            tc.verifyFalse(any(strcmp({Y.findings.code}, 'tube_clamp')));
            b = Y.branches(strcmp({Y.branches.id}, 'brg_prop_front'));
            tc.verifyGreaterThan(b.span_mm, 151.5);
            tc.verifyLessThan(b.span_mm, 152 * sqrt(1.6) + 0.5);
            tc.verifyLessThanOrEqual(max(b.spans_mm), b.span_mm);
            own = Y.clamps(strcmp({Y.clamps.branch}, b.id));
            tc.verifyNotEmpty(own);
            tc.verifyEqual(unique({own.part}), {'housing_front'});        % the part the nose belongs to
        end

        function testTheWholeDesignsHaveNoTubeUnheld(tc, engine)
            % their tubes also run before the end walls and between the ribs of a nose
            Y = oilCase(tc, ['kept_' engine]);
            tc.verifyFalse(any(strcmp({Y.findings.code}, 'tube_clamp')));
        end

        function testTubesPassBeforeTheEndWalls(tc, code)
            % a piece that runs across the axis lies outside of every stretch of the housing whose
            % outline it passes over, with the gap to a standing part between its skin and the wall
            [Y, P] = oilCase(tc, code);
            H = P.parts(strcmp({P.parts.kind}, 'housing'));
            F = [H.features];
            F = F(startsWith({F.name}, 'Shell'));
            gap = gbd.cad.oil.size('tube_gap');
            n = 0;
            for b = Y.branches
                for i = 1:size(b.outer, 1) - 1
                    d = b.outer(i + 1, :) - b.outer(i, :);
                    if size(b.outer, 1) > 2 && abs(d(3)) < 1e-6
                        p = b.outer(i, :) + (0:0.02:1).' * d;
                        for f = F
                            q = outlinePoints(f.args.outline);
                            in = inpolygon(p(:, 1), p(:, 2), q(:, 1), q(:, 2));
                            off = max(f.args.z0 - p(1, 3), p(1, 3) - f.args.z1);
                            if any(in) && off > 0
                                tc.verifyGreaterThanOrEqual(off, b.tube_mm / 2 + gap - 1e-6, [b.id ' ' f.name]);
                                n = n + 1;
                            end
                        end
                    end
                end
            end
            tc.verifyTrue(n > 0 || strcmp(code, 'pt6a_1971s'));   % there every tube runs beside the housing
        end

        function testPostsAndRibsLeaveNoSlit(tc, code)
            % beside a rib a post keeps the gap to a standing part, or its foot stands in the rib. A
            % narrow slit down to the foot could not be cast
            P = planOf(tc, code);
            H = P.parts(strcmp({P.parts.kind}, 'housing'));
            F = [H.features];
            F = F(arrayfun(@(f) isfield(f.args, 'angle'), F));
            gap = gbd.cad.oil.size('tube_gap');
            n = 0;
            for q = P.oil.clamps
                p = q.top + (0:0.01:1).' * (q.foot - q.top);
                for f = F
                    a = f.args;
                    R = [cosd(a.angle), sind(a.angle); -sind(a.angle), cosd(a.angle)];
                    w = p(:, 1:2) * R.';                   % along the rib and beside it
                    tip = interp1(a.z(:), reshape(a.r(2:3), [], 1), p(:, 3));     % NaN before and behind the rib
                    on = w(:, 1) >= a.r(1) & w(:, 1) <= tip;
                    side = abs(w(on, 2)) - (a.t + q.D) / 2;
                    if any(side < gap - 0.05)
                        tc.verifyLessThanOrEqual(side(end), 0.05, [q.id ' ' f.name]);
                        n = n + 1;
                    end
                end
            end
            tc.verifyTrue(n > 0 || ~strcmp(code, 'kept_study_t700'));     % 18 ribs: one post stands in one
        end

        function testPostsHoldTheirScrew(tc, code)
            P = planOf(tc, code);
            H = P.oil.holes(strcmp({P.oil.holes.kind}, 'clamp'));
            tc.verifyEqual(sort({H.serves}), sort({P.oil.clamps.id}));
            for q = P.oil.clamps
                h = P.parts(strcmp({P.parts.id}, q.part));
                tc.verifyEqual(h.kind, 'housing', q.id);
                a = null(q.in).';
                t = (0:30:330).';
                ring = @(r, x) q.top + x * q.in + r * (cosd(t) * a(1, :) + sind(t) * a(2, :));
                for x = 0.5:1:q.screw.depth
                    tc.verifyFalse(any(partHolds(h, ring(q.screw.tap / 2 - 0.1, x), 0)), q.id);
                    tc.verifyTrue(all(partHolds(h, ring(q.screw.tap / 2 + 0.1, x), 0)), q.id);
                    tc.verifyTrue(all(partHolds(h, ring(q.D / 2 - 0.1, x), 0)), q.id);
                end
                % the hole is blind, and the post goes on until it stands in the wall
                tc.verifyTrue(partHolds(h, q.top + (q.screw.depth + 0.2) * q.in, 0), q.id);
                for x = [q.screw.depth + 0.5, norm(q.foot - q.top) + 0.5]
                    tc.verifyTrue(all(partHolds(h, ring(q.D / 2 - 0.1, x), 0)), q.id);
                end
                tc.verifyFalse(any(partHolds(h, ring(q.D / 4, -0.2), 0)), q.id);
            end
        end

        function testTheScrewFits(tc)
            Y = oilCase(tc, 'M1');
            s = Y.clamps(1).screw;
            c = Y.clamps(1);
            T = readtable(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'cad', 'fasteners.csv'), 'Delimiter', ';', 'TextType', 'string');
            m5 = T(T.size == "M5", :);
            tc.verifyEqual([s.d, s.P, s.s, s.head], [m5.d, m5.P, m5.s, m5.k]);
            tc.verifyEqual([m5.d, m5.P, m5.s, m5.k], [5 0.8 8 3.5]);      % ISO 4017, table 1
            tc.verifyGreaterThan(c.hole, s.d);
            tc.verifyGreaterThanOrEqual(s.L, 2 * c.band + s.insert);      % it reaches through the insert
            tc.verifyGreaterThan(s.depth, s.L - 2 * c.band);              % and does not touch the ground
            tc.verifyGreaterThanOrEqual(s.pull, s.F_M);                   % the casting holds the preload
            tc.verifyGreaterThan(s.M_A, 0);
        end

        function testClampAsAPart(tc)
            % by hand: tube 6.8 mm, cushion 1.6 mm, band 0.7937 mm: R = 5.7937 mm. The volume is
            % counted on a fine grid, the mass that of the band alone
            Y = oilCase(tc, 'M1');
            c = Y.clamps(1);
            p = gbd.cad.oil.clamp('oil_clamp_a', c);
            tc.verifyEqual(c.R, c.od / 2 + 1.6 + 0.7937, 'AbsTol', 1e-9);
            h = 0.1;
            [x, y] = meshgrid(-c.R - h / 2:h:c.reach + c.width, -c.R - h / 2:h:c.R + h);
            z = (-0.45:0.1:0.45) * c.width;
            n = arrayfun(@(z) nnz(partHolds(p, [x(:), y(:), repmat(z, numel(x), 1)], 0)), z);
            tc.verifyEqual(p.volume_mm3, mean(n) * h^2 * c.width, 'RelTol', 0.01);
            loop = pi * (c.R^2 - (c.R - 0.7937)^2);
            tab = (c.reach + c.width / 2 - c.R) * 2 * 0.7937;  % beside the round
            low = (loop + tab) * c.width - pi / 4 * c.hole^2 * 2 * 0.7937;
            tc.verifyGreaterThan(p.mass_kg, low * 8e-6);
            tc.verifyLessThan(p.mass_kg, (low + c.R * 2 * 0.7937 * c.width) * 8e-6);
            tc.verifyEqual(p.make_buy, 'buy');
            tc.verifySubstring(p.name_en, 'MS21919');
        end

        function testClampsAreInTheLists(tc, code)
            P = planOf(tc, code);
            n = numel(P.oil.clamps);
            own = P.parts(startsWith({P.parts.id}, 'oil_clamp'));
            tc.verifyEqual(sum([own.qty]), n);
            H = P.layout.hardware(startsWith({P.layout.hardware.id}, 'clamp_'));
            tc.verifyEqual({H.id}, {'clamp_screw', 'clamp_insert'});
            tc.verifyEqual([H.qty], [n n]);
            tc.verifyTrue(all([H.mass_kg] > 0));
            % an M5 x 12 screw weighs between that of its shank and that with a square head
            L = sscanf(H(1).size, 'M5 x %f');
            tc.verifyGreaterThan(H(1).mass_kg, pi / 4 * 4.5^2 * L * 7.8e-6);
            tc.verifyLessThan(H(1).mass_kg, (pi / 4 * 25 * L + 64 * 3.5) * 7.9e-6);
            for lang = {'tr', 'en'}
                T = gbd.cad.bom(P, [], lang{1});
                for p = own
                    row = find(strcmp(T.name, p.(['name_' lang{1}])), 1);
                    tc.verifyNotEmpty(row, p.id);
                    tc.verifySubstring(T.source{row}, 'MS21919');
                end
                tc.verifyEqual(nnz(contains(T.name, H(1).(['name_' lang{1}]))), 1);
            end
            % they are put on after the tubes, with the torque of the screw
            S = gbd.cad.assemblySequence(P);
            at = @(ids) find(arrayfun(@(s) any(ismember(s.parts, ids)), S));
            tubes = {P.parts(startsWith({P.parts.id}, 'oil_tube')).id};
            tc.verifyGreaterThan(min(at({own.id})), max(at(tubes)));
            R = gbd.maint.torques(P, []);
            R = R(strcmp({R.id}, 'clamp_screw'));
            tc.verifyEqual([R.count, R.torque_Nm], [n, P.oil.clamps(1).screw.M_A], 'RelTol', 1e-9);
        end

        function testNoRoomIsAFinding(tc)
            % a shaft so fast that no two clamps can stand close enough
            [~, P, lube] = oilCase(tc, 'M2');
            lube.n_max = 400 * lube.n_max;
            Y = gbd.cad.oil.system(P, lube);
            f = Y.findings(strcmp({Y.findings.code}, 'tube_clamp'));
            tc.verifyNotEmpty(f);
            for q = f
                tc.verifyFalse(contains([q.msg_tr q.msg_en], {'%s', 'NaN'}));
            end
        end

        function testTablesHaveTheirSource(tc)
            for file = {'oil_supports.csv', 'oil_clamps.csv'}
                T = readtable(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'cad', file{1}), 'Delimiter', ';', 'TextType', 'string');
                tc.verifyTrue(all(startsWith(T.source_url, 'https://')), file{1});
                tc.verifyTrue(all(strlength(T.source_tr) > 0 & strlength(T.source_en) > 0), file{1});
                tc.verifyTrue(issorted(T{:, 1}), file{1});
            end
            T = readtable(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'cad', 'oil_supports.csv'), 'Delimiter', ';');
            tc.verifyEqual(T.support_mm(abs(T.od_mm - 6.35) < 1e-9), 16 * 25.4, 'AbsTol', 1e-9);
            tc.verifyEqual(T.support_mm(abs(T.od_mm - 25.4) < 1e-9), 30.5 * 25.4, 'AbsTol', 1e-9);
        end
    end
end

function P = planOf(tc, code)
% The plan of a design case with its oil system, made once in a MATLAB session.
persistent kept
if isempty(kept)
    kept = containers.Map();
end
[Y, P, ~, res] = oilCase(tc, code);
if startsWith(code, 'kept_')
    P = gbd.cad.oil.addTo(P, Y);
    return
end
if ~isKey(kept, code)
    kept(code) = gbd.cad.partPlan(res, struct('lube', true));
end
P = kept(code);
tc.assertNotEmpty(P.oil.clamps);
end

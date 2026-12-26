classdef ProdDfmTest < matlab.unittest.TestCase
    %PRODDFMTEST The manufacturability of the parts (gbd.prod.measure, gbd.prod.dfm): each
    %   rule on both sides of its limit, the evidence it gives, and that nothing unmeasured
    %   passes.

    methods (Test)
        function testRimRatio(tc)
            % z 37, m 2: root circle 69 mm, tooth height 4.5 mm; a rim of 3 m and of 2.9 m
            c = ruleOf(gear(69 - 2 * 6), 'rim_gear');
            tc.verifyEqual(c.value, 4 / 3, 'RelTol', 1e-9);
            tc.verifyEqual(c.state, 'pass');
            c = ruleOf(gear(69 - 2 * 5.8), 'rim_gear');
            tc.verifyEqual(c.value, 5.8 / 4.5, 'RelTol', 1e-9);
            tc.verifyEqual(c.state, 'finding');
            tc.verifySubstring(c.action_tr, '5,85 mm');     % 1.3 x 4.5
            % the rim of a gear with a web, and the ring outside its root circle
            v = gbd.prod.measure(gbd.prod.manualPart('gear', struct('z', 112, 'mn', 2, 'b', 52, 'bore', 45)), 'rim_ratio');
            tc.verifyEqual(v, 3 / 2.25, 'RelTol', 1e-9);
            v = gbd.prod.measure(partOf('ring'), 'rim_ratio');
            tc.verifyEqual(v, (257 - 243) / 2 / 4.5, 'RelTol', 1e-9);
        end

        function testWidthRatio(tc)
            p = gear(40);
            tc.verifyEqual(ruleOf(p, 'width').value, 70 / 74, 'RelTol', 1e-12);
            tc.verifyEqual(ruleOf(p, 'width').state, 'pass');
            p = gbd.prod.manualPart('gear', struct('z', 37, 'mn', 2, 'b', 120, 'bore', 40));
            tc.verifyEqual(ruleOf(p, 'width').state, 'finding');
            tc.verifySubstring(ruleOf(p, 'width').action_tr, '111 mm');
        end

        function testEndoyApproach(tc)
            % the worked example: depth 0.263 in, hob 4.60 in: 1.068 in
            tc.verifyEqual(gbd.prod.hobRun(6.6802, 116.84, 200, 0), 27.127, 'AbsTol', 1e-3);
            tc.verifyEqual(gbd.prod.hobRun(4.5, 70, 78, 0), sqrt(4.5 * 65.5), 'RelTol', 1e-12);
            % a helical gear needs more; formula (3) written out
            a = gbd.prod.hobRun(4.5, 70, 78, 15);
            tc.verifyEqual(a, sqrt(4.5 * ((70 + 78 - 4.5) / cosd(15)^2 - 78)), 'RelTol', 1e-12);
            tc.verifyGreaterThan(a, gbd.prod.hobRun(4.5, 70, 78, 0));
            % a shoulder higher than the axis of the hob
            tc.verifyEqual(gbd.prod.hobRun([35 60], 70, 78, 0), [35 35], 'RelTol', 1e-12);
        end

        function testHobRun(tc)
            % a shoulder as high as the teeth: sqrt(4.5 (70 - 4.5)) + 1.016 = 18.184 mm
            opts = struct('hob_D_mm', 70);
            for c = {18.2, 'pass'; 18.1, 'finding'}.'
                p = stepped(c{1}, 78);
                r = ruleOf(p, 'hob_run', opts);
                tc.verifyEqual(r.value, c{1}, 'AbsTol', 1e-9);
                tc.verifyEqual(r.limit, 18.184, 'AbsTol', 1e-3);
                tc.verifyEqual(r.state, c{2});
                tc.verifyEqual(gbd.prod.hobClear(p, opts), strcmp(c{2}, 'pass'));
            end
            tc.verifySubstring(r.action_tr, '18,2 mm');
            tc.verifyEqual(ruleOf(p, 'shape_run').state, 'pass', 'a shaper cutter still fits');
            tc.verifyEqual(ruleOf(stepped(4, 78), 'shape_run').state, 'finding');
            % the hob of the table (m 2: 63 mm) needs less, a lower shoulder too
            tc.verifyEqual(ruleOf(stepped(18.1, 78), 'hob_run').limit, sqrt(4.5 * 58.5) + 1.016, 'RelTol', 1e-9);
            tc.verifyEqual(ruleOf(stepped(18.1, 71), 'hob_run', opts).limit, sqrt(1 * 69) + 1.016, 'RelTol', 1e-9);
            % no shoulder, no question
            for p = {stepped(18.1, 69), gear(40), partOf('pinion')}
                tc.verifyEmpty(ruleOf(p{1}, 'hob_run'));
                tc.verifyEmpty(ruleOf(p{1}, 'grind_run'));
                tc.verifyEmpty(ruleOf(p{1}, 'shape_run'));
                tc.verifyTrue(gbd.prod.hobClear(p{1}));
            end
            tc.verifyTrue(gbd.prod.hobClear(partOf('prop_shaft')), 'a part without teeth');
            % a module without a hob in the table
            p = stepped(40, 480, struct('z', 37, 'mn', 12));
            c = ruleOf(p, 'hob_run');
            tc.verifyEqual(c.state, 'not_evaluated');
            tc.verifySubstring(c.reason_tr, '12 mm');
            tc.verifyTrue(gbd.prod.hobClear(p));
        end

        function testGrindingWheelBesideAShoulder(tc)
            % the wheel of the diameter found just clears the shoulder
            for beta = [0 15]
                p = stepped(9, 78, struct('z', 37, 'mn', 2, 'beta', beta));
                [D, ~, M] = gbd.prod.measure(p, 'grind_wheel');
                tc.verifyTrue(M.applies);
                h = (78 - p.gear.df) / 2;
                tc.verifyEqual(gbd.prod.hobRun(h, D, 78, beta), 9, 'RelTol', 1e-9);
            end
            % at 9 mm: 9²/4.5 + 4.5 = 22.5 mm, below the smallest wheel
            c = ruleOf(stepped(9, 78), 'grind_run');
            tc.verifyEqual(c.value, 22.5, 'RelTol', 1e-9);
            tc.verifyEqual(c.state, 'finding');
            tc.verifyEqual(ruleOf(stepped(12, 78), 'grind_run').state, 'pass');
            % right beside a high shoulder the wheel is as small as twice the gap
            tc.verifyEqual(gbd.prod.measure(stepped(3, 90), 'grind_wheel'), 6, 'RelTol', 1e-9);
        end

        function testUndercut(tc)
            % 17.1 teeth for a spur gear at 20°, x = 1 - z/17.1 for fewer
            [z, ~, M] = gbd.prod.measure(gear(40), 'tooth_count');
            tc.verifyEqual(z, 37);
            tc.verifyEqual(M.limit, 2 / sind(20)^2, 'RelTol', 2e-3);
            few = @(z, x) gbd.prod.manualPart('gear', struct('z', z, 'mn', 4, 'b', 30, 'bore', 15, 'x', x));
            tc.verifyEqual(ruleOf(few(14, 0), 'undercut').state, 'finding');
            tc.verifySubstring(ruleOf(few(14, 0), 'undercut').action_tr, '18 diş');
            tc.verifyEqual(ruleOf(few(14, 0.2), 'undercut').state, 'pass');
        end

        function testToothTipAndCaseDepth(tc)
            it = itemOf('planet');
            c = ruleOf(it.part, 'tip');
            G = gbd.calc.gearpair.geometry(struct('z1', 37, 'z2', 37, 'mn', 2, 'alpha_n', 20, 'beta', 0, 'b', 70, ...
                'x1', 0, 'x2', 0, 'internal', false, 'haP', 1, 'hfP', 1.25, 'rhofP', 0.38, 'aw', [], 'da1', [], 'da2', []));
            tc.verifyEqual(c.value, G.s_an1 / 2, 'RelTol', 1e-9);
            tc.verifyEqual(c.state, 'pass');
            pointed = gbd.prod.manualPart('gear', struct('z', 17, 'mn', 4, 'b', 30, 'bore', 20, 'x', 0.7));
            tc.verifyEqual(ruleOf(pointed, 'tip').state, 'finding');
            % 0.7 mm on m 2 against 0.4 m
            c = ruleOf(it.part, 'case_depth');
            tc.verifyEqual({c.value, c.state}, {0.35, 'pass'});
            h = it.heat;
            h.depth_hi = 0.9;
            c = ruleOf(it.part, 'case_depth', struct(), h);
            tc.verifyEqual(c.state, 'finding');
            tc.verifySubstring(c.action_tr, '0,8 mm');
            % a nitrided gear is not asked
            tc.verifyEmpty(ruleOf(partOf('ring'), 'case_depth', struct(), itemOf('ring').heat));
        end

        function testFilletNeedsAKnownBearing(tc)
            shaft = partOf('prop_shaft');           % shoulder fillet 1 mm
            on = @(varargin) struct('bearings', struct('designation', varargin));
            % NU 208 ECP: chamfer 1.1 mm, the maker allows a fillet of 1 mm
            c = ruleOf(shaft, 'shoulder_fillet', on('NU 208 ECP'));
            tc.verifyEqual({c.value, c.limit, c.state}, {1, 1, 'pass'});
            tc.verifySubstring(c.evidence_tr, 'NU 208 ECP');
            tc.verifySubstring(c.source_tr, 'SKF');
            T = gbd.prod.data('bearing_chamfers');
            tc.verifyEqual(T.r_min_mm(T.designation == "NU 208 ECP"), 1.1);
            % NU 206 ECP allows 0.6 mm; one such bearing decides
            for list = {{'NU 206 ECP'}, {'NU 216 ECP', 'NU 206 ECP'}, {'NU 206 ECP', ''}}
                c = ruleOf(shaft, 'shoulder_fillet', on(list{1}{:}));
                tc.verifyEqual({c.limit, c.state}, {0.6, 'finding'});
            end
            % a bearing that is not selected, or not in the table
            for list = {{''}, {'NU 216 ECP', ''}, {'XY 1'}, {}}
                opts = struct();
                if ~isempty(list{1})
                    opts = on(list{1}{:});
                end
                c = ruleOf(shaft, 'shoulder_fillet', opts);
                tc.verifyEqual(c.state, 'not_evaluated');
                tc.verifyNotEmpty(c.reason_en);
            end
            tc.verifySubstring(ruleOf(shaft, 'shoulder_fillet', on('XY 1')).reason_tr, 'XY 1');
            % an aircraft roller has its fillet from its own table: 1.5 mm for the size 308
            c = ruleOf(shaft, 'shoulder_fillet', on('RUB 308'));
            tc.verifyEqual({c.limit, c.state}, {1.5, 'pass'});
            tc.verifySubstring(c.source_en, 'Timken');
            % every roller and four-point bearing of the catalogue is in the table
            B = gbd.calc.bearing.catalog();
            main = B.designation(ismember(B.type, ["cyl_roller", "four_point"]));
            tc.verifyEqual(sort(T.designation), sort(main));
            tc.verifyTrue(all(T.fillet_max_mm <= T.r_min_mm & T.fillet_max_mm > 0));
        end

        function testBearingsOnAShaft(tc)
            brg = partOf('brg_prop_roller');
            P.parts = [partOf('prop_shaft'), brg, brg];
            P.parts(3).id = 'brg_mid_roller';
            P.layout.seats = struct('part', {'prop_shaft', 'brg_prop_roller', 'brg_mid_roller'}, ...
                'on', {'housing_front', 'prop_shaft', 'mid_shaft'});
            B = gbd.prod.bearingsOn(P, 'prop_shaft');
            tc.verifyEqual({B.designation}, {'NU 216 ECP'});
            tc.verifySize(gbd.prod.bearingsOn(P, 'carrier'), [1 0]);
            c = ruleOf(partOf('prop_shaft'), 'shoulder_fillet', struct('bearings', B));
            tc.verifyEqual({c.limit, c.state}, {2, 'pass'});
        end

        function testLongPartsAndBores(tc)
            shaft = @(L, d_i) gbd.prod.manualPart('shaft', struct('d_o', 40, 'd_i', d_i, 'L', L));
            tc.verifyEqual(ruleOf(shaft(400, 0), 'slender').state, 'pass');
            c = ruleOf(shaft(401, 0), 'slender');
            tc.verifyEqual(c.state, 'finding');
            tc.verifySubstring(c.action_tr, '400 mm');
            tc.verifyEmpty(ruleOf(shaft(100, 0), 'bore_depth'));
            c = ruleOf(shaft(390, 3), 'bore_depth');
            tc.verifyEqual({c.value, c.state}, {130, 'finding'});
            tc.verifySubstring(c.action_tr, '3,9 mm');
            % the pin holes of the fixture's carrier: 107 mm deep with the play of the planets, 43 mm wide
            c = ruleOf(partOf('carrier'), 'pin_bore_reach');
            tc.verifyEqual(c.value, 107 / 43, 'RelTol', 1e-9);
            tc.verifyEqual(c.state, 'pass');
        end

        function testHousing(tc)
            p = partOf('housing_rear');
            tc.verifyEqual(ruleOf(p, 'casting_wall').state, 'pass');     % 5 mm
            thin = gbd.prod.manualPart('housing', struct('D', 300, 'L', 150, 'wall', 3));
            tc.verifyEqual(ruleOf(thin, 'casting_wall').state, 'finding');
            % M6 in the middle of the flange of the plan, 18 mm wide: 9/6 is just enough
            c = ruleOf(p, 'flange_edge');
            tc.verifyEqual({c.value, c.state}, {1.5, 'pass'});
            % one of 15 mm: 7.5/6; 18 mm would do
            p.params(strcmp({p.params.name}, 'flange_w')).value = 15;
            c = ruleOf(p, 'flange_edge');
            tc.verifyEqual({c.value, c.state}, {1.25, 'finding'});
            tc.verifySubstring(c.action_tr, '18 mm');
            tc.verifySubstring(c.evidence_tr, 'M6');
            c = ruleOf(thin, 'flange_edge');
            tc.verifyEqual(c.state, 'not_evaluated');
        end

        function testNothingUnmeasuredPasses(tc)
            % the parts without their parameters and with a heat treatment nobody knows
            seen = {};
            for it = prodFixture().items(1:7)
                p = it.part;
                h = it.heat;
                [p.params.value] = deal(NaN);
                p.surfaces(strcmp({p.surfaces.type}, 'pin_bore')) = [];
                [h.depth_lo, h.depth_hi] = deal(NaN);
                if ~isempty(p.gear)
                    [p.gear.b, p.gear.da, p.gear.x] = deal(NaN);
                end
                for c = gbd.prod.dfm(p, h, struct('mfg', it.mfg))
                    if isnan(c.value) || isnan(c.limit)
                        tc.verifyEqual(c.state, 'not_evaluated', c.id);
                        tc.verifyNotEmpty(c.reason_tr, c.id);
                        tc.verifyNotEmpty(c.reason_en, c.id);
                        tc.verifyFalse(contains([c.evidence_tr c.evidence_en], 'NaN'), c.evidence_tr);
                        seen{end + 1} = c.id; %#ok<AGROW>
                    end
                end
            end
            tc.verifyTrue(all(ismember({'width', 'tip', 'case_depth', 'end_chamfer', 'casting_wall', 'pin_bore_reach', ...
                'flange_edge', 'undercut', 'rim_gear', 'rim_ring'}, seen)), strjoin(unique(seen)));
            tc.verifyError(@() gbd.prod.measure(partOf('planet'), 'colour'), 'gbd:prod:quantity');
        end

        function testUnverifiedLimitIsMarked(tc)
            T = gbd.prod.data('dfm');
            for it = prodFixture().items(1:7)
                for c = gbd.prod.dfm(it.part, it.heat, struct('mfg', it.mfg))
                    if strcmp(c.state, 'not_evaluated')
                        continue
                    end
                    open = strcmp(gbd.prod.basis(T.source_tr(T.id == c.ruleId)), 'assumption');
                    tc.verifyEqual(strcmp(c.basis, 'assumption'), open, c.id);
                    tc.verifyEqual(contains(c.evidence_tr, 'doğrulanmamış sınır'), open, c.evidence_tr);
                    tc.verifyEqual(contains(c.evidence_en, 'unverified limit'), open, c.evidence_en);
                end
            end
            tc.verifyTrue(any(T.id == "slender"));
            tc.verifyEqual(gbd.prod.basis(T.source_tr(T.id == "slender")), 'assumption');
        end

        function testEvidenceNamesValueLimitAndSource(tc)
            c = ruleOf(partOf('planet'), 'rim_gear');
            tc.verifyEqual(c.evidence_tr, ['Planet dişli: jant 6 mm, diş yüksekliği 4,5 mm, oran 1,333. ' ...
                'Sınır en az 1,3 (NASA/TM-2001-211073, s. 4).']);
            tc.verifySubstring(c.evidence_en, 'rim 6 mm, tooth height 4.5 mm, ratio 1.333. The limit is at least 1.3 (NASA');
            % a value beside its limit is told from it
            c = ruleOf(gear(69 - 2 * 5.8499), 'rim_gear');
            tc.verifyEqual(c.state, 'finding');
            tc.verifySubstring(c.evidence_tr, 'oran 1,29998. Sınır en az 1,3 ');
            % why it matters stands behind a finding only
            tc.verifySubstring(c.evidence_tr, c.reason_tr);
            tc.verifyNotEmpty(c.reason_tr);
            tc.verifyEmpty(ruleOf(partOf('planet'), 'rim_gear').action_tr);
        end

        function testRulesOfThePlannedParts(tc)
            T = gbd.prod.data('dfm');
            tc.verifyEqual(unique(T.version), "1");
            tc.verifyTrue(all(isnan(T.limit) == (T.limit_model ~= "")), 'a limit or a model of it');
            for it = prodFixture().items
                C = gbd.prod.dfm(it.part, it.heat, struct('mfg', it.mfg));
                if strcmp(it.part.make_buy, 'buy')
                    tc.verifyEmpty(C);
                    continue
                end
                tc.verifyNotEmpty(C, it.part.id);
                tc.verifyEqual(fieldnames(C), fieldnames(gbd.prod.shape('dfm')));
                tc.verifyEqual(numel(unique({C.id})), numel(C));
                for c = C
                    for s = {c.label_tr, c.label_en, c.evidence_tr, c.evidence_en, c.reason_tr, c.action_tr, c.action_en}
                        tc.verifyEmpty(notationLeaks(s{1}), s{1});
                        tc.verifyFalse(any(contains(s{1}, {'{', '}', 'NaN'})), s{1});
                    end
                    tc.verifySubstring(c.evidence_tr, it.part.name_tr);
                    tc.verifyNotEmpty(c.source_tr);
                    tc.verifyEqual(isempty(c.action_tr), ~strcmp(c.state, 'finding'), c.id);
                    tc.verifyNotEmpty(gbd.ui.texText(c.formula, 'tr'));
                end
            end
            % the plan of these parts breaks none of the rules
            Q = prodFixture();
            found = {};
            for it = Q.items
                C = gbd.prod.dfm(it.part, it.heat, struct('mfg', it.mfg));
                found = [found, {C(strcmp({C.state}, 'finding')).id}]; %#ok<AGROW>
            end
            tc.verifyEmpty(found, strjoin(found, ', '));
        end

        function testRowsOfThePlanTakeThem(tc)
            % the table of the plan with real checks in the place of the fixture's
            Q = prodFixture();
            for k = 1:7
                it = Q.items(k);
                Q.items(k).dfm = gbd.prod.dfm(it.part, it.heat, struct('mfg', it.mfg));
                Q.items(k).route = gbd.prod.route(it.part, it.heat, it.mfg);
            end
            for lang = {'tr', 'en'}
                for name = {'dfm', 'route', 'summary', 'sources'}
                    C = gbd.prod.rows(Q, name{1}, lang{1});
                    W = gbd.prod.columns(name{1});
                    text = C(:, strcmp({W.type}, 'text') & ~strcmp({W.id}, 'formula'));
                    tc.verifyTrue(all(cellfun(@ischar, text(:))), name{1});
                    tc.verifyEmpty(notationLeaks(strjoin(cellfun(@(s) reshape(s, 1, []), text(:).', ...
                        'UniformOutput', false), ' | ')), name{1});
                end
            end
        end
    end
end

function p = gear(bore)
% A disc of 37 teeth, m 2, b 70, with a bore.
p = gbd.prod.manualPart('gear', struct('z', 37, 'mn', 2, 'b', 70, 'bore', bore));
end

function p = stepped(gap, D, G)
% A gear cut on a shaft that is thinner than its root circle, with a shoulder of the
% diameter D at the distance gap behind the teeth.
if nargin < 3
    G = struct('z', 37, 'mn', 2);
end
G.alpha_n = 20;
G.b = 70;
if isfield(G, 'beta') && G.beta ~= 0
    G.hand = 'right';
end
r = 20;
xy = [0 0; r 0; r 90 + gap; D / 2, 90 + gap; D / 2, 130 + gap; 0 130 + gap];
next = circshift(xy, -1);
for k = size(xy, 1):-1:1
    S.profile(k) = struct('type', 'line', 'p', [xy(k, :); next(k, :)], 'c', [], 'ccw', false);
end
S.z0 = 20;
p = gbd.cad.part.gear('pinion', G, [], struct('shaft', S));
end

function it = itemOf(id)
Q = prodFixture();
it = Q.items(arrayfun(@(i) strcmp(i.part.id, id), Q.items));
end

function p = partOf(id)
p = itemOf(id).part;
end

function c = ruleOf(part, id, opts, h)
% The answer to one rule, empty when it is not asked; the heat treatment of the planet.
if nargin < 3
    opts = struct();
end
if nargin < 4
    h = itemOf('planet').heat;
end
C = gbd.prod.dfm(part, h, opts);
c = C(strcmp({C.id}, id));
end

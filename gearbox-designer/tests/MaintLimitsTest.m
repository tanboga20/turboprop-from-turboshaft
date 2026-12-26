classdef MaintLimitsTest < matlab.unittest.TestCase
    %MAINTLIMITSTEST What a mechanic measures and sets: the wear limits with their reasons, the
    %   tightening torques, the vibration frequencies, the bearings and the tools of a design.

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    methods (Test)
        % ---- wear
        function testAllowedToothWear(tc)
            % S_F goes with s^2: from 1.8 to 1.5 the tooth may lose 1 - sqrt(1.5/1.8)
            tc.verifyEqual(100 * gbd.maint.wear('tooth', 1.8, 1.5), 8.7129, 'AbsTol', 5e-5);
            tc.verifyEqual(1.8 * (1 - gbd.maint.wear('tooth', 1.8, 1.5))^2, 1.5, 'RelTol', 1e-12);
            tc.verifyEqual(gbd.maint.wear('tooth', [1.5 1.4], 1.5), [0 0]);
            tc.verifyError(@() gbd.maint.wear('teeth', 1.8, 1.5), 'gbd:maint:wear');
        end

        function testWearNeverPassesTheCase(tc)
            % s 4 mm, 10 % by the root; a layer of 0.5 mm of which the load needs 0.3 mm
            loss = @(varargin) gbd.maint.wear('flank', 4, 0.10, varargin{:});
            tc.verifyEqual(loss(1, 0.5, 0.3, 0.03), 0.17, 'AbsTol', 1e-12, 'the layer counts');
            tc.verifyEqual(loss(2, 0.5, 0.3, 0.03), 0.37, 'AbsTol', 1e-12, 'both flanks of a planet');
            tc.verifyEqual(loss(2, 0.9, 0.3, 0.03), 0.40, 'AbsTol', 1e-12, 'the root counts');
            tc.verifyEqual(loss(1, 0.3, 0.3, 0.03), 0, 'nothing to lose');
            tc.verifyEqual(loss(1, NaN, 0.3, 0.03), 0.40, 'AbsTol', 1e-12, 'no hard layer');
            % the teeth of the study: the thickest new tooth worn to the limit keeps its layer
            res = designCase('M1');
            P = gbd.cad.partPlan(res);
            W = gbd.maint.wear(res, struct('plan', P));
            for id = {'pinion', 'gear', 'sun', 'planet', 'ring'}
                p = P.parts(strcmp({P.parts.id}, id{1}));
                h = gbd.prod.heat(p, gbd.prod.grade(gbd.prod.defaultGrade(p)), struct('res', res));
                need = h.checks(strcmp({h.checks.id}, 'depth_load')).limit;
                w = W(startsWith({W.id}, 'tooth_') & endsWith({W.id}, ['_' id{1}]));
                flanks = 1 + strcmp(id{1}, 'planet');
                worn = (w.new_hi - w.limit) / flanks;
                if strcmp(w.basis, 'computed')
                    tc.verifyLessThanOrEqual(worn, h.depth_lo - need + 1e-9, id{1});
                end
            end
        end

        function testRootSafetyAtTheLimit(tc)
            % a tooth at its limit still has the tooth root safety asked for
            res = designCase('M1');
            W = gbd.maint.wear(res);
            for m = gbd.arch.parts(res).meshes
                s = pi * m.mn / 2;
                z = [m.z1, m.z2];
                for side = 1:2
                    w = W(startsWith({W.id}, ['tooth_' m.entry '_']) & contains({W.label_en}, sprintf('(%d teeth)', z(side))));
                    lost = w.new_lo - w.limit;
                    S = m.ref.r.(sprintf('S_F%d', side)) * ((s - lost) / s)^2;
                    tc.verifyGreaterThanOrEqual(S, m.SF_min - 1e-9, w.id);
                end
            end
        end

        function testLimitOrder(tc, arch)
            res = designCase(arch);
            W = gbd.maint.wear(res);
            tc.verifyEqual(numel(unique({W.id})), numel(W));
            A = gbd.arch.parts(res);
            has = @(kind) nnz(strcmp({W.kind}, kind));
            tc.verifyEqual(has('tooth'), 2 * sum(cellfun(@isempty, {A.meshes.tag})) + 3 * numel(A.planetary));
            tc.verifyEqual(has('backlash'), numel(A.meshes));
            tc.verifyGreaterThan([has('seat_shaft'), has('seat_housing'), has('runout'), has('jet')], 0);
            tc.verifyEqual(has('pin_bore'), numel(A.planetary));
            for w = W
                tc.verifyLessThanOrEqual(w.new_lo, w.new_hi, w.id);
                if strcmp(w.basis, 'none')
                    tc.verifyEqual(w.limit, NaN, w.id);
                elseif strcmp(w.sense, 'max')
                    tc.verifyGreaterThanOrEqual(w.limit, w.new_hi, w.id);
                else
                    tc.verifyLessThanOrEqual(w.limit, w.new_lo, w.id);
                end
                for f = {'what', 'reason', 'act', 'source', 'label'}
                    tc.verifyNotEmpty(w.([f{1} '_tr']), [w.id ' ' f{1}]);
                    tc.verifyNotEmpty(w.([f{1} '_en']), [w.id ' ' f{1}]);
                end
            end
        end

        function testBacklashGrowsByTheWearOfBothTeeth(tc)
            res = designCase('M1');
            W = gbd.maint.wear(res);
            of = @(id) W(strcmp({W.id}, id));
            [a, b] = deal(of('tooth_stage1_pinion'), of('tooth_stage1_gear'));
            j = of('backlash_stage1');
            tc.verifyEqual(j.limit - j.new_hi, cosd(20) * (a.new_lo - a.limit + b.new_lo - b.limit), 'AbsTol', 1e-12);
            % the new backlash is that of the tolerance stack page
            s = gbd.calc.stack.designSets(res);
            S = gbd.calc.stack.spec();
            in = cell2struct({S.inputs.default}, {S.inputs.id}, 2);
            for f = reshape(fieldnames(s(1).values), 1, [])
                in.(f{1}) = s(1).values.(f{1});
            end
            rows = gbd.calc.stack.compute(in).rows;
            tc.verifyTrue(any(abs([rows.value] - j.new_hi) < 1e-9), 'the worst case of the chain');
        end

        function testSeatOfAShaftStaysTight(tc)
            % temperatures given by hand: the shaft 30 K colder than the ring takes tightness away
            res = designCase('M1');
            P = gbd.cad.partPlan(res);
            seat = @(W) W(find(startsWith({W.id}, 'seat_pinion_'), 1));
            W = gbd.maint.wear(res, struct('plan', P));
            w = seat(W);
            tc.verifyEqual({w.limit, w.basis}, {w.new_lo, 'drawing'}, 'no temperatures, no room for wear');
            tc.verifySubstring(w.reason_en, 'temperatures of the parts could not be calculated');
            d = sscanf(w.id, 'seat_pinion_%d');
            alpha = [gbd.mat.physics(P.parts(1)).alpha, gbd.therm.material('bearing_steel').alpha];
            for T = [100 100; 70 100; 130 100].'
                w = seat(gbd.maint.wear(res, struct('plan', P, 'temps', temps(P, T(1), T(2)))));
                change = 1000 * d * (alpha(1) * (T(1) - 20) - alpha(2) * (T(2) - 20));
                least = d - change / 1000;          % the thinnest shaft that holds the widest ring
                tc.verifyEqual(w.limit, min(least, w.new_lo), 'AbsTol', 1e-9, sprintf('%d °C', T(1)));
                tc.verifyEqual(strcmp(w.basis, 'computed'), least < w.new_lo);
            end
        end

        function testSeatInALiner(tc)
            % the bore of the steel liner is the seat: what the housing does in the heat does not
            % count, and the hole behind the liner is not on the list
            res = designCase('M1');
            P = gbd.cad.partPlan(res);
            W = gbd.maint.wear(res, struct('plan', P, 'temps', temps(P, 120, 120)));
            W = W(strcmp({W.kind}, 'seat_housing'));
            tc.assertNotEmpty(W);
            brg = [P.parts(strcmp({P.parts.kind}, 'bearing') & ~startsWith({P.parts.id}, 'planet_')).bearing];
            d = arrayfun(@(w) sscanf(w.id, 'seat_housing_%d'), W);
            tc.verifyEqual(unique(d), unique(round([brg.D])));
            tc.verifyTrue(all(contains({W.label_tr}, 'gömlek')) && all(contains({W.act_en}, 'new one')));
            tc.verifyEqual([W.limit], [W.new_hi]);
            % the seats that hold their ring: the smallest one is not wider than the largest ring
            tight = W(~contains({W.id}, '_G'));
            tc.assertNotEmpty(tight);
            ring = gbd.calc.fits.ring(d(find(~contains({W.id}, '_G'), 1)), 'outside', 'P5');
            gap = 1000 * (tight(1).new_hi - round(tight(1).new_lo)) - ring.lower;
            tc.verifySubstring(tight(1).reason_en, sprintf('%s µm wider', gbd.ui.fmt(gap, 'en', 'Significant', 2)));
            verifyWords(tc, W);
        end

        function testSeatInTheHousing(tc)
            res = designCase('M1');
            P = gbd.cad.partPlan(res, struct('liners', false));
            % the seats that hold their ring: the smallest one is not wider than the largest ring
            tight = @(W) W(strcmp({W.kind}, 'seat_housing') & ~contains({W.id}, '_G'));
            % hot aluminium lets the ring go: the new size is the limit, and the text says by how much
            hot = tight(gbd.maint.wear(res, struct('plan', P, 'temps', temps(P, 120, 120))));
            tc.assertNotEmpty(hot);
            tc.verifyEqual([hot.limit], [hot.new_hi]);
            tc.verifySubstring(hot(1).reason_en, 'wider than the ring');
            % in the cold the housing holds the ring; only then is there something to wear
            cold = tight(gbd.maint.wear(res, struct('plan', P, 'temps', temps(P, -40, -40))));
            tc.verifyTrue(all([cold.limit] >= [cold.new_hi]));
            tc.verifyEqual({cold.basis}, repmat({'computed'}, 1, numel(cold)));
        end

        function testPinStaysPressedIn(tc)
            res = designCase('M1');
            W = gbd.maint.wear(res);
            w = W(strcmp({W.kind}, 'pin_bore'));
            d = round(mean([w.new_lo w.new_hi]), 4);
            [~, least] = gbd.std.iso286.limits(d, 's6');
            tc.verifyEqual(w.limit, w.new_lo + least / 1000, 'AbsTol', 1e-9);
            tc.verifyEqual({w.basis, w.count}, {'computed', res.R.best.t.N});
        end

        function testPlainBearingClearance(tc)
            % at the limit every check of the calculator passes, a little beyond one fails
            res = plainCase('M2');
            W = gbd.maint.wear(res);
            w = W(strcmp({W.kind}, 'plain'));
            tc.verifyEqual(numel(w), numel(gbd.arch.parts(res).planetary));
            S = gbd.calc.plainbearing.spec();
            sets = gbd.calc.plainbearing.designSets(res);
            for k = 1:numel(w)
                in = cell2struct({S.inputs.default}, {S.inputs.id}, 2);
                for f = reshape(fieldnames(sets(k).values), 1, [])
                    in.(f{1}) = sets(k).values.(f{1});
                end
                tc.verifyEqual(w(k).new_hi, in.psi_pm * in.D_mm, 'RelTol', 1e-12);
                in.psi_pm = w(k).limit / in.D_mm;
                tc.verifyTrue(all(strcmp({gbd.calc.plainbearing.compute(in).checks.state}, 'pass')), w(k).id);
                in.psi_pm = in.psi_pm + 0.01;
                if in.psi_pm < 5
                    tc.verifyFalse(all(strcmp({gbd.calc.plainbearing.compute(in).checks.state}, 'pass')), w(k).id);
                end
            end
            tc.verifyFalse(any(strcmp({gbd.maint.wear(designCase('M2')).kind}, 'plain')));
        end

        function testToothThicknessNobodyPublished(tc)
            % An engine whose tolerances are not known: the rows of the teeth stay, say why they
            % have no number, and take a limit of the user's own.
            res = designCase('M1');
            res.params.engine_id = 'pt6a_1971';
            W = gbd.maint.wear(res);
            teeth = W(ismember({W.kind}, {'tooth', 'backlash'}));
            tc.verifyEqual({teeth.id}, idsOf(gbd.maint.wear(designCase('M1'))));
            tc.verifyTrue(all(strcmp({teeth.basis}, 'none')));
            tc.verifyTrue(all(isnan([teeth.new_lo, teeth.new_hi, teeth.limit])));
            tc.verifyFalse(any(cellfun(@isempty, {teeth.reason_tr, teeth.reason_en})));
            [new, limit] = gbd.maint.limitText(teeth(1));
            tc.verifyEqual([new; limit], repmat({'yayımlanmamış', 'not published'}, 2, 1));
            spline = W(find(strcmp({W.kind}, 'spline'), 1));       % its wear is not calculated
            [~, limit] = gbd.maint.limitText(spline);
            tc.verifyEqual(limit, {'hesaplanmadı', 'not calculated'});
            V = gbd.maint.wear(res, struct('limits', struct(teeth(1).id, 2)));
            v = V(strcmp({V.id}, teeth(1).id));
            tc.verifyEqual({v.limit, v.basis}, {2, 'input'});
            tc.verifyNotEmpty(gbd.maint.plan(res).wear);
        end

        function testOwnLimitOnlyWhereNoneIsCalculated(tc)
            res = designCase('M1');
            W = gbd.maint.wear(res);
            id = W(find(strcmp({W.basis}, 'none'), 1)).id;
            own = struct(id, 0.05, 'tooth_stage1_pinion', 1);
            V = gbd.maint.wear(res, struct('limits', own));
            v = V(strcmp({V.id}, id));
            tc.verifyEqual({v.limit, v.basis}, {0.05, 'input'});
            tc.verifyEqual(V(strcmp({V.id}, 'tooth_stage1_pinion')).limit, ...
                W(strcmp({W.id}, 'tooth_stage1_pinion')).limit, 'a calculated limit stays');
            for bad = {-1, 0, NaN, 'x'}
                V = gbd.maint.wear(res, struct('limits', struct(id, bad{1})));
                v = V(strcmp({V.id}, id));
                tc.verifyEqual({v.limit, v.basis}, {NaN, 'none'});
            end
            tc.verifyEmpty(gbd.maint.wear([]));
        end

        % ---- torques
        function testTorquesAreThoseOfTheCalculator(tc)
            P = gbd.cad.partPlan(designCase('M1'));
            S = gbd.calc.bolt.spec();
            in = cell2struct({S.inputs.default}, {S.inputs.id}, 2);
            T = gbd.maint.torques(P);
            t = T(strcmp({T.id}, 'joint_bolt'));
            h = P.layout.hardware(strcmp({P.layout.hardware.id}, 'joint_bolt'));
            [in.thread, in.strength_class] = deal(h.thread, ['c' strrep(h.class, '.', '_')]);
            tc.verifyEqual({t.size, t.count, t.class, t.basis}, {h.thread, h.qty, h.class, 'computed'});
            tc.verifyEqual(t.torque_Nm, gbd.calc.bolt.compute(in).headline.value);
            % the user's own calculation for this thread goes first, another thread does not count
            in.strength_class = 'c12_9';
            mine = struct('in', in, 'out', gbd.calc.bolt.compute(in));
            t = joint(gbd.maint.torques(P, mine));
            tc.verifyEqual({t.torque_Nm, t.class, t.basis}, {mine.out.headline.value, '12.9', 'user'});
            mine.in.thread = 'M12';
            tc.verifyEqual(joint(gbd.maint.torques(P, mine)).basis, 'computed');
            % the screws of the rings before the liners: as the assembly tightens them, and wired
            for h = P.layout.hardware(startsWith({P.layout.hardware.id}, 'hold_screw'))
                t = T(strcmp({T.id}, h.id));
                tc.verifyEqual({t.size, t.count, t.class, t.basis}, {h.thread, h.qty, h.class, 'computed'});
                hold = [P.layout.liners.hold];
                hold = arrayfun(@(q) q.screw, hold);
                hold = hold(strcmp({hold.thread}, h.thread) & strcmp({hold.class}, h.class));
                tc.verifyEqual(t.torque_Nm, hold(1).M_A, 'RelTol', 1e-9, h.id);
                tc.verifySubstring(t.how_en, 'lockwire');
            end
            % what the design does not hold has no torque, and says who gives it
            for t = T(strcmp({T.basis}, 'none'))
                tc.verifyEqual(t.torque_Nm, NaN, t.id);
                tc.verifySubstring(t.reason_en, 'Not calculated', t.id);
            end
            tc.verifyEqual(T(strcmp({T.id}, 'chip')).examples.lo_Nm, 5.1);
        end

        % ---- vibration
        function testMeshFrequenciesOfTheStudy(tc)
            % by hand from the tooth numbers: a mesh passes z·n/60 times a second, a planet
            % stage with a fixed ring z_r·n_c/60 with n_c = n_s/(1 + z_r/z_s)
            F = gbd.maint.monitoring(designCase('M1'));
            t = designCase('M1').R.best.t;
            of = @(id) F(strcmp({F.id}, id));
            tc.verifyEqual(of('mesh_stage1').hz, t.z1 * 22000 / 60, 'RelTol', 1e-9);
            n2 = 22000 * t.z1 / t.z2;
            tc.verifyEqual(of('mesh_stage1').side_hz, [22000, n2] / 60, 'RelTol', 1e-9);
            carrier = n2 / (1 + t.zr / t.zs);
            tc.verifyEqual(of('mesh_stage2').hz, t.zr * carrier / 60, 'RelTol', 1e-9);
            tc.verifyEqual(of('pass_stage2').hz, t.N * carrier / 60, 'RelTol', 1e-9);
            tc.verifyEqual(of('mesh_stage2').side_hz, t.N * carrier / 60, 'RelTol', 1e-9);
            tc.verifyEqual(of('planet_stage2').hz, t.zr / t.zp * carrier / 60, 'RelTol', 1e-9);
            tc.verifySubstring(of('mesh_stage2').mean_en, sprintf('%d teeth', t.zr));
            % the bearing of a planet: 16 rollers; every one passes the outer race once per
            % turn of the cage against it
            b = gbd.arch.parts(designCase('M1')).planetary.ref.brg;
            f = of('planet_stage2').hz;
            tc.verifyEqual(of('planet_outer_stage2').hz + of('planet_inner_stage2').hz, b.Z * f, 'RelTol', 1e-12);
            tc.verifyEqual(of('planet_outer_stage2').hz, b.Z * (f - of('planet_cage_stage2').hz), 'RelTol', 1e-12);
        end

        function testRepresentativeBearingHasNoDefectFrequencies(tc)
            res = designCase('M1');
            for brg = {[], gbd.maint.bearings(res)}
                F = gbd.maint.monitoring(res, brg{1});
                F = F(strcmp({F.kind}, 'bearing'));
                tc.verifyEqual([F.hz], NaN(1, numel(F)));
                tc.verifyFalse(any(cellfun(@isempty, {F.reason_tr})));
            end
            tc.verifyTrue(any(contains({F.reason_en}, 'catalogue does not give')));
            tc.verifyEmpty(gbd.maint.monitoring([]));
        end

        function testFrequenciesOfEveryArchitecture(tc, arch)
            res = designCase(arch);
            A = gbd.arch.parts(res);
            F = gbd.maint.monitoring(res);
            tc.verifyEqual(numel(unique({F.id})), numel(F));
            known = F(~strcmp({F.kind}, 'bearing'));
            tc.verifyTrue(all([known.hz] > 0));
            tc.verifyEqual(nnz(strcmp({F.kind}, 'shaft')), numel(A.shafts));
            tc.verifyEqual(nnz(strcmp({F.kind}, 'mesh')), nnz(cellfun(@isempty, {A.meshes.tag})) + numel(A.planetary));
        end

        % ---- bearings and tools
        function testBearingsOfTheDesign(tc)
            res = designCase('M1');
            B = gbd.maint.bearings(res);
            tc.verifyNotEmpty(B);
            tc.verifyFalse(any([B.own]));
            tc.verifyEqual(numel(unique({B.position})), numel(B));
            L = gbd.maint.life(res, B);
            chosen = strcmp({L.items.basis}, 'selected');
            tc.verifyEqual(nnz(chosen), numel(B));
            tc.verifyGreaterThanOrEqual([L.items(chosen).L10_h], res.R.in.L10_req * (1 - 1e-9));
            tc.verifyGreaterThan(L.L10_h, gbd.maint.life(res).L10_h);
            % the user's own bearing stands in place of the one picked
            own = rmfield(B(1), 'own');
            own.designation = 'X 1';
            C = gbd.maint.bearings(res, own);
            c = C(strcmp({C.position}, B(1).position));
            tc.verifyEqual({c.designation, c.own, numel(C)}, {'X 1', true, numel(B)});
            tc.verifyEmpty(gbd.maint.bearings([]));
        end

        function testToolsHaveTheSizeOfTheDesign(tc)
            res = designCase('M1');
            P = gbd.cad.partPlan(res);
            [J, W, B] = deal(gbd.maint.tasks(res), gbd.maint.wear(res, struct('plan', P)), gbd.maint.torques(P));
            T = gbd.maint.toolsFor(J, W, B, P);
            used = arrayfun(@(t) {{t.tools.id}}, J);
            tc.verifyEqual(sort({T.id}), unique([used{:}]));
            of = @(id) T(strcmp({T.id}, id));
            tc.verifySubstring(of('hoist').size_en, sprintf('%d kg', ceil(P.mass.cad_kg)));
            tc.verifySubstring(of('torque_wrench').size_en, gbd.ui.fmt(joint(B).torque_Nm, 'en', 'Significant', 3));
            tc.verifySubstring(of('puller').size_en, '120 °C');
            tc.verifyTrue(ismember('oil_change', of('drain_pan').jobs));
            tc.verifyEmpty(of('sample_kit').size_tr);
        end

        % ---- texts
        function testTextsReadInBothLanguages(tc)
            for res = {designCase('M1'), plainCase('M2'), designCase('M3')}
                P = gbd.cad.partPlan(res{1});
                [J, B] = deal(gbd.maint.tasks(res{1}), gbd.maint.torques(P));
                W = gbd.maint.wear(res{1}, struct('plan', P, 'temps', temps(P, 120, 120)));
                verifyWords(tc, W);
                verifyWords(tc, B);
                verifyWords(tc, gbd.maint.monitoring(res{1}, gbd.maint.bearings(res{1})));
                verifyWords(tc, gbd.maint.toolsFor(J, W, B, P));
            end
        end
    end
end

% ---------------------------------------------------------------- helpers

function t = joint(T)
t = T(strcmp({T.id}, 'joint_bolt'));
end

function X = temps(P, part, ring)
% One operating point: every shaft and the housing at the temperature part, the rings at ring.
node = {};
T = [];
brg = P.parts(strcmp({P.parts.kind}, 'bearing') & ~startsWith({P.parts.id}, 'planet_'));
shafts = {P.parts(ismember({P.parts.kind}, {'shaft', 'gear'})).id};
for b = brg
    node = [node, strcat(shafts, '@', b.id), {[strrep(b.id, 'brg_', 'boss_')], [b.id '.inner'], [b.id '.outer']}]; %#ok<AGROW>
    T = [T, repmat(part, 1, numel(shafts) + 1), ring, ring]; %#ok<AGROW>
end
X = struct('state', 'test', 'name_tr', 'Deneme', 'name_en', 'Trial', 'node', {node(:)}, 'mid', T(:));
end

function verifyWords(tc, S)
% Every text of a struct array: both languages, no symbol in source form, no format sign left.
for f = reshape(fieldnames(S), 1, [])
    lang = regexp(f{1}, '(?<=_)(tr|en)$', 'match', 'once');
    if isempty(lang)
        continue
    end
    other = strrep(f{1}, ['_' lang], strrep(['_' lang], lang, char(setdiff({'tr', 'en'}, lang))));
    for s = S
        t = s.(f{1});
        tc.verifyEqual(isempty(t), isempty(s.(other)), [f{1} ' ' t]);
        tc.verifyEmpty(notationLeaks(t), t);
        tc.verifyEmpty(rawIds(t, lang), t);
        tc.verifyFalse(contains(t, {'%s', '%%', '  ', 'NaN'}), t);
        if strcmp(lang, 'en')
            tc.verifyEmpty(regexp(t, '[ığşİĞŞ]', 'once'), t);
        end
    end
end
end

function ids = idsOf(W)
ids = {W(ismember({W.kind}, {'tooth', 'backlash'})).id};
end

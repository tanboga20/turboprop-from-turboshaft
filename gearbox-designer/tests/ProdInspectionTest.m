classdef ProdInspectionTest < matlab.unittest.TestCase
    %PRODINSPECTIONTEST The inspection plan of the parts of the test plan (prodFixture): the
    %   limits of the teeth, the hardness and the sizes, the place of each check in the route
    %   and what the plan says where a limit is missing.

    methods (Test)
        function testGearLimits(tc)
            % the planet, z 37, mn 2, b 70: class 4 without a choice, the slopes and the pitch +-
            I = plan('planet');
            t = gbd.std.iso1328.flank(74, 2, 70, 4);
            names = {'f_{p}', 'F_{p}', 'f_{f\alpha}', 'f_{H\alpha}', 'F_{\alpha}', 'f_{f\beta}', 'f_{H\beta}', ...
                'F_{\beta}', 'F_{r}'};
            fields = fieldnames(t).';
            for k = 1:numel(names)
                s = I(strcmp({I.symbol}, names{k}));
                tc.verifyNumElements(s, 1, names{k});
                tc.verifyEqual(s.hi, t.(fields{k}), names{k});
                lo = NaN;
                if any(k == [1 4 7])
                    lo = -s.hi;
                end
                tc.verifyEqual(s.lo, lo, names{k});
            end
            tc.verifyTrue(contains(I(strcmp({I.ruleId}, 'teeth_profile_total')).sample_en, '4 teeth'));
            % the ring by its reference diameter 238
            J = plan('ring', struct('accuracy', 5));
            tc.verifyEqual(J(strcmp({J.symbol}, 'F_{p}')).hi, 22);
            % the design gives no tolerance of the thickness, and the plan says so
            s = I(strcmp({I.ruleId}, 'teeth_thickness'));
            tc.verifyEqual(s.state, 'not_evaluated');
            tc.verifySubstring(s.reason_tr, 'Dişli çifti');
        end

        function testHardnessLimits(tc)
            % the limits are those of the heat treatment; the coupon is not ground, so its depth
            % is the one before grinding
            I = plan('planet');
            s = I(strcmp({I.ruleId}, 'depth_case'));
            tc.verifyEqual([s.lo s.hi], [0.65 0.85]);
            tc.verifySubstring(s.reason_tr, '0,15 mm');
            tc.verifySubstring(s.reason_en, '0.5–0.7 mm');
            tc.verifySubstring(s.method_en, '550 HV');
            s = I(strcmp({I.ruleId}, 'hardness_surface_case'));
            tc.verifyEqual([s.lo s.hi], [58 63]);
            s = I(strcmp({I.ruleId}, 'hardness_core_case'));
            tc.verifyEqual([s.lo s.hi], [30 NaN]);
            % a nitrided depth has a limit once the heat treatment says to which hardness
            J = plan('ring');
            s = J(strcmp({J.ruleId}, 'depth_nitrided'));
            tc.verifyEqual({s.state, s.lo}, {'not_evaluated', NaN});
            tc.verifySubstring(s.reason_en, 'to which hardness');
            it = item('ring');
            it.heat.limit_HV = [430 470];
            J = gbd.prod.inspection(it.part, it.heat, it.route, []);
            s = J(strcmp({J.ruleId}, 'depth_nitrided'));
            tc.verifyEqual([s.lo s.hi], [0.5 0.7]);
            tc.verifySubstring(s.method_en, 'the limit is 430–470 HV');
            % a value the material table lacks is missing, not passed
            s = J(strcmp({J.ruleId}, 'hardness_surface_nitrided'));
            tc.verifyEqual(s.state, 'not_evaluated');
            % the tensile strength needs the grade
            J = plan('housing_rear');
            tc.verifyEqual(J(strcmp({J.ruleId}, 'tensile_t6')).state, 'not_evaluated');
            it = item('housing_rear');
            J = plan('housing_rear', struct('grade', it.grade));
            tc.verifyEqual(J(strcmp({J.ruleId}, 'tensile_t6')).lo, 310);
        end

        function testLimitsOfTheHeatTreatment(tc)
            % with the catalogue and the heat treatment of the app: the depths and the limit
            % hardness are theirs, the hardness the least their checks ask for. A nitrided depth
            % ends 50 HV above the core (ISO 18203:2026, 3.3), which is a band as the core is one
            cases = {'planet', 'depth_case', '550 HV', 800; 'pinion', 'depth_case', '550 HV', 800
                'planet_pin', 'depth_case', '550 HV', 840; 'ring', 'depth_nitrided', '430–470 HV', 900};
            for c = cases.'
                it = item(c{1});
                g = gbd.prod.grade(it.grade.id);
                h = gbd.prod.heat(it.part, g);
                I = gbd.prod.inspection(it.part, h, it.route, [], struct('grade', g));
                s = I(strcmp({I.ruleId}, c{2}));
                tc.verifyEqual([s.lo s.hi], [h.before_lo h.before_hi], c{1});
                tc.verifySubstring(s.method_tr, c{3});
                tc.verifySubstring(s.method_en, c{3});
                s = I(startsWith({I.ruleId}, 'hardness_surface'));
                least = h.checks(strcmp({h.checks.id}, 'surface_hardness'));
                tc.verifyEqual({s.lo, s.unit}, {least.limit, 'HV'}, c{1});
                tc.verifyEqual(s.hi, c{4}, 'too hard is brittle');
                hard = I(strcmp({I.group}, 'hardness'));
                tc.verifyEqual(unique({hard.state}), {'planned'}, c{1});
            end
            % a pin hard all through: the least of its raceway, not the one value of the sheet
            it = item('planet_pin');
            g = gbd.prod.grade('52100');
            h = gbd.prod.heat(it.part, g);
            I = gbd.prod.inspection(it.part, h, it.route, [], struct('grade', g));
            s = I(strcmp({I.ruleId}, 'hardness_core_through'));
            tc.verifyEqual([s.lo s.hi], [gbd.prod.hrcToHv(58) 840]);
            % the shaft keeps the band of its grade, the casting its strength
            it = item('prop_shaft');
            g = gbd.prod.grade('4340');
            I = gbd.prod.inspection(it.part, gbd.prod.heat(it.part, g), it.route, [], struct('grade', g));
            s = I(strcmp({I.ruleId}, 'hardness_core_through'));
            tc.verifyEqual({s.lo, s.hi, s.unit}, {38, 42, 'HRC'});
            tc.verifyEqual(I(strcmp({I.ruleId}, 'tensile_through')).lo, 1240);
        end

        function testHardnessLimitsInOneUnit(tc)
            % both limits and the band of the steel in the unit of the line
            it = item('planet');
            g = gbd.prod.grade('P53');
            h = gbd.prod.heat(it.part, g);
            I = gbd.prod.inspection(it.part, h, it.route, [], struct('grade', g));
            s = I(strcmp({I.ruleId}, 'hardness_surface_case'));
            tc.verifyEqual({s.lo, s.hi, s.unit}, {660, 800, 'HV'});
            tc.verifySubstring(s.reason_en, '733–746 HV (61.5–62 HRC)');
            tc.verifySubstring(s.reason_tr, 'gevrektir');
            s = I(strcmp({I.ruleId}, 'hardness_core_case'));
            tc.verifyEqual({s.lo, s.hi, s.unit}, {30, 44, 'HRC'});
            tc.verifySubstring(s.reason_en, '34–37 HRC');
            % every limit has room for the steel the app proposes
            for k = {'P53', 'surface_hardness'; '9310', 'surface_hardness'; '18CrNiMo7-6', 'surface_hardness'}.'
                h = gbd.prod.heat(it.part, gbd.prod.grade(k{1}));
                for f = {'case_HRC', 'core_HRC'}
                    L = gbd.prod.hardnessLimits(h, f{1});
                    x = L.band;
                    if strcmp(L.unit, 'HV')
                        x = gbd.prod.hrcToHv(x);
                    end
                    tc.verifyTrue(L.lo <= x(1) && x(2) <= L.hi, [k{1} ' ' f{1}]);
                end
            end
            % the route asks for the same hardness as the inspection plan
            r = gbd.prod.route(it.part, h, 'forged');
            gate = r.ops(strcmp({r.ops.op}, 'temper')).gate_en;
            tc.verifySubstring(gate, '660–800 HV');
            tc.verifySubstring(gate, '30–44 HRC');
        end

        function testWhiteLayerIsMeasured(tc)
            I = plan('ring');
            s = I(strcmp({I.ruleId}, 'white_layer'));
            tc.verifyEqual({s.state, s.hi, s.unit, s.after_op}, {'planned', 0.01, 'mm', 'nitride'});
            % the same limit as in the route
            r = gbd.prod.route(item('ring').part, item('ring').heat, 'forged');
            tc.verifySubstring(r.ops(strcmp({r.ops.op}, 'nitride')).gate_en, '0.010 mm');
            tc.verifyFalse(any(strcmp({plan('planet').ruleId}, 'white_layer')));
        end

        function testSourcesAreNamedOnce(tc)
            % a part with several frames: the measuring text once in each line
            it = item('prop_shaft');
            T = proposals('prop_shaft');
            T.frames = [T.frames, T.frames, T.frames];
            I = gbd.prod.inspection(it.part, it.heat, it.route, T);
            s = I(strcmp({I.group}, 'gdt') & strcmp({I.state}, 'planned'));
            tc.verifyGreaterThan(numel(s), 3);
            t = gbd.calc.shared.say('inspection_source_measure');
            tc.verifyEqual(unique(count({s.source_tr}, t{1})), 1);
            tc.verifyEqual(unique(count({s.source_en}, t{2})), 1);
            % a hole has D, a shaft d (ISO 286)
            I = plan('carrier');
            tc.verifyEqual(unique({I(startsWith({I.ruleId}, 'size_bore')).symbol}), {'D'});
            I = plan('prop_shaft');
            tc.verifyEqual(unique({I(startsWith({I.ruleId}, 'size_shaft')).symbol}), {'d'});
        end

        function testNitridedRingHasNoTemperEtch(tc)
            burn = @(I) nnz(strcmp({I.ruleId}, 'ndt_burn'));
            tc.verifyEqual(burn(plan('ring')), 0);
            for id = {'planet', 'pinion', 'planet_pin'}
                I = plan(id{1});
                tc.verifyEqual(burn(I), 1, id{1});
                tc.verifyEqual(I(strcmp({I.ruleId}, 'ndt_burn')).after_op, 'temper_etch');
            end
            tc.verifyEqual(burn(plan('prop_shaft')), 0, 'a shaft without a hard layer');
        end

        function testTestsThatSuitTheMaterial(tc)
            % magnetic particles on steel, X-ray and penetrant on the casting, ultrasonic on the blank
            of = @(id) {plan(id).ruleId};
            tc.verifyTrue(all(ismember({'ndt_xray', 'ndt_penetrant'}, of('housing_rear'))));
            tc.verifyFalse(ismember('ndt_magnetic', of('housing_rear')));
            for id = {'planet', 'ring', 'planet_pin', 'prop_shaft', 'carrier'}
                r = of(id{1});
                tc.verifyTrue(ismember('ndt_magnetic', r), id{1});
                tc.verifyEqual(nnz(startsWith(r, 'ndt_ultrasonic')), 1, id{1});
            end
            I = plan('carrier');
            tc.verifyEqual(I(startsWith({I.ruleId}, 'ndt_ultrasonic')).after_op, 'ultrasonic');
            I = plan('planet');
            tc.verifyEqual(I(startsWith({I.ruleId}, 'ndt_ultrasonic')).after_op, 'forge');
        end

        function testCoarserClassIsAFinding(tc)
            class = @(I) I(strcmp({I.ruleId}, 'teeth_class'));
            tc.verifyEqual(class(plan('planet')).state, 'planned');
            tc.verifyEqual(class(plan('planet', struct('accuracy', 3))).state, 'planned');
            s = class(plan('planet', struct('accuracy', 6)));
            tc.verifyEqual({s.state, s.hi}, {'finding', 6});
            tc.verifySubstring(s.reason_tr, '4. sınıf');
            tc.verifySubstring(s.reason_en, 'about class 4');
            % the class of the drawing counts without a choice; another choice is a finding
            it = item('planet');
            T = proposals('planet');
            T.classes = struct('kind', 'gear_class', 'class', '3', 'surfaceId', 'teeth');
            s = class(gbd.prod.inspection(it.part, it.heat, it.route, T));
            tc.verifyEqual({s.state, s.hi}, {'planned', 3});
            s = class(gbd.prod.inspection(it.part, it.heat, it.route, T, struct('accuracy', 4)));
            tc.verifyEqual(s.state, 'finding');
            tc.verifySubstring(s.reason_en, 'The drawing says class 3');
            % a class the standard does not have gives no limits and no error
            for A = {12, 4.5, NaN}
                I = plan('planet', struct('accuracy', A{1}));
                teeth = I(startsWith({I.ruleId}, 'teeth_'));
                tc.verifyEqual(unique({teeth.state}), {'not_evaluated'});
                tc.verifyTrue(all(isnan([teeth.hi])));
            end
        end

        function testEveryFrameIsInspected(tc)
            % a line per frame, fit and roughness of the drawing, with its value
            for it = made()
                T = proposals(it.part.id);
                I = plan(it.part.id);
                planned = I(strcmp({I.state}, 'planned'));
                frames = planned(strcmp({planned.group}, 'gdt'));
                F = T.frames;                            % the run-out of the teeth is F_r, measured once
                teeth = {'-'};
                if any(strcmp({it.part.surfaces.type}, 'gear_teeth'))
                    teeth = {it.part.surfaces(strcmp({it.part.surfaces.type}, 'gear_teeth')).id};
                end
                if ~isempty(F)
                    on = cellfun(@(k) any(strcmp(strsplit(k, '/'), teeth)), {F.key});
                    F = F(~(strcmp({F.characteristic}, 'circular_runout') & on));
                end
                tc.verifyNumElements(frames, numel(F), it.part.id);
                tc.verifyEqual(sort([frames.hi]), sort([F.value_mm]), it.part.id);
                tc.verifyEqual(nnz(strcmp({planned.group}, 'surface')), numel(T.surfaces), it.part.id);
                tc.verifyEqual(nnz(startsWith({planned.ruleId}, 'size_')), numel(T.fits), it.part.id);
                if ~isempty(T.noRule)
                    tc.verifyEqual(nnz(strcmp({I.ruleId}, 'drawing')), 1, it.part.id);
                end
            end
            % the instrument is that of the characteristic; the reason that of the drawing rule
            I = plan('prop_shaft');
            s = I(strcmp({I.group}, 'gdt') & [I.hi] == 0.012);
            tc.verifyEqual(s.method_en, gbd.ui.str('gdt_measure_total_runout', 'en'));
            tc.verifyEqual(s.reason_en, 'The surface must run true about the axis A.');
            tc.verifySubstring(s.name_en, 'to datum A');
        end

        function testMomentAndMethodSuitThePart(tc)
            % the seats of a housing are measured after they are bored, not when the liners are
            % in; a gear with a bore turns on a mandrel, as it has no journals
            P = gbd.cad.partPlan(designCase('M1'));
            Q = gbd.prod.plan(P, struct('proposals', gbd.prod.drawings(P, [])));
            of = @(id) Q.items(arrayfun(@(i) strcmp(i.part.id, id), Q.items)).inspection;
            I = of('housing_mid');
            I = I(strcmp({I.group}, 'gdt') & strcmp({I.state}, 'planned'));
            tc.assertNotEmpty(I);
            tc.verifyEqual(unique({I.after_op}), {'line_bore'});
            for id = {'gear', 'planet'}
                I = of(id{1});
                I = I(strcmp({I.group}, 'gdt') & contains({I.name_en}, 'run-out'));
                tc.assertNotEmpty(I, id{1});
                for i = I
                    kind = lower(regexp(i.name_en, 'circular|total', 'match', 'once', 'ignorecase'));
                    tc.verifyEqual(i.method_en, gbd.ui.str(['inspection_' kind '_bore'], 'en'), [id{1} ' ' i.name_en]);
                end
                tc.verifyFalse(any(startsWith({I.name_en}, 'Teeth')), id{1});
            end
        end

        function testFitLimits(tc)
            % the two journals of 80 mm: k5 is +15/+2 µm in the step 50 to 80 mm
            I = plan('prop_shaft');
            s = I(strcmp({I.spec}, 'ISO 286 k5'));
            tc.verifyNumElements(s, 2);
            [up, low] = gbd.std.iso286.limits(80, 'k5');
            tc.verifyEqual([s(1).lo s(1).hi], 80 + [low up] / 1000, 'AbsTol', 1e-12);
            tc.verifyEqual([low up], [2 15]);
            tc.verifyNotEqual(s(1).name_tr, s(2).name_tr, 'two seats have two names');
            tc.verifySubstring(s(1).method_en, 'micrometer');
            % a class ISO 286 does not have at the diameter
            it = item('prop_shaft');
            T = proposals('prop_shaft');
            T.fits(1).class = 'j9';
            I = gbd.prod.inspection(it.part, it.heat, it.route, T);
            s = I(strcmp({I.spec}, 'ISO 286 j9'));
            tc.verifyEqual(s.state, 'not_evaluated');
            tc.verifySubstring(s.reason_en, 'j9');
        end

        function testSeatWithoutAFitIsNamed(tc)
            % the drawing gives no fit where the bearing is not known: the seat has a frame, so
            % it is no surface without a rule, yet its diameter has no limit
            it = item('prop_shaft');
            T = proposals('prop_shaft');
            tc.verifyFalse(any(strcmp({plan('prop_shaft').ruleId}, 'drawing_fits')));
            T.fits(2) = [];
            I = gbd.prod.inspection(it.part, it.heat, it.route, T);
            s = I(strcmp({I.ruleId}, 'drawing_fits'));
            tc.verifyEqual({s.state, s.group}, {'not_evaluated', 'size'});
            tc.verifySubstring(s.reason_tr, 'rulman muylusu 2');
            tc.verifyFalse(contains(s.reason_tr, 'rulman muylusu 1'));
            tc.verifySubstring(s.reason_en, 'bearing journal 2');
        end

        function testWithoutDrawingProposals(tc)
            % one line says what is missing; the rest of the plan stays
            for it = made()
                I = gbd.prod.inspection(it.part, it.heat, it.route, []);
                s = I(strcmp({I.ruleId}, 'drawing'));
                tc.verifyNumElements(s, 1, it.part.id);
                tc.verifyEqual(s.state, 'not_evaluated');
                tc.verifySubstring(s.reason_tr, 'Teknik resim önerileri yok');
                tc.verifyFalse(any(ismember({I.group}, {'surface', 'size'})), it.part.id);
                tc.verifyGreaterThan(numel(I), 2, it.part.id);
            end
        end

        function testInspectionsFollowTheirOperation(tc)
            for it = [made(), item('brg_prop_roller')]
                I = plan(it.part.id);
                [found, at] = ismember({I.after_op}, {it.route.ops.op});
                tc.verifyTrue(all(found), it.part.id);
                tc.verifyTrue(issorted(at), it.part.id);
                tc.verifyEqual([I.no], 10 * (1:numel(I)), it.part.id);
            end
            % an operation the route lacks: the check comes last and says so
            it = item('planet');
            r = it.route;
            r.ops(strcmp({r.ops.op}, 'temper_etch')) = [];
            I = gbd.prod.inspection(it.part, it.heat, r, []);
            s = I(strcmp({I.ruleId}, 'ndt_burn'));
            tc.verifyEqual({s.after_op, s.state}, {'mark', 'planned'});
            tc.verifySubstring(s.reason_tr, 'Rotada “Menevişleme dağlaması” yok');
            % no route at all
            r.ops(:) = [];
            I = gbd.prod.inspection(it.part, it.heat, r, []);
            tc.verifyEqual(unique({I.after_op}), {''});
        end

        function testBoughtBearing(tc)
            % the 80 x 140 roller bearing in class P5: 0/-9 and 0/-11 µm, its inner ring runs
            % out by at most 5 µm (ISO 492:2023, Table 8)
            I = plan('brg_prop_roller');
            tc.verifyEqual({I.after_op}, {'incoming', 'incoming', 'incoming', 'incoming'});
            s = I(strcmp({I.symbol}, 'd'));
            tc.verifyEqual([s.lo s.hi], [79.991 80], 'AbsTol', 1e-9);
            s = I(strcmp({I.symbol}, 'D'));
            tc.verifyEqual([s.lo s.hi], [139.989 140], 'AbsTol', 1e-9);
            s = I(strcmp({I.symbol}, 'K_{ia}'));
            tc.verifyEqual({s.lo, s.hi, s.unit}, {NaN, 5, 'µm'});
            tc.verifySubstring(s.reason_en, 'class P5');
            K = arrayfun(@gbd.std.iso492.innerRunout, [0 10 30 30.1 80 120 180 250 251]);
            tc.verifyEqual(K, [NaN 4 4 5 5 6 8 10 NaN]);
            % a bearing nobody selected has no limits
            it = item('brg_prop_roller');
            p = it.part;
            p.bearing.source = 'representative';
            I = gbd.prod.inspection(p, [], it.route, []);
            s = I(strcmp({I.symbol}, 'd'));
            tc.verifyEqual({s.state, s.lo}, {'not_evaluated', NaN});
            tc.verifySubstring(s.reason_en, 'Select the bearings');
        end

        function testBalance(tc)
            % G 6.3 (ISO 21940-11:2016, Table 1): e = 9549 G/n, U = e m
            res = designCase('M1');
            P = gbd.cad.partPlan(res);
            S = gbd.arch.parts(res).shafts;
            k = res.R.in.n_cont_max;
            speeds = {'pinion', S(1).n; 'carrier', S(3).n; 'prop_shaft', S(3).n};
            Q = gbd.prod.plan(P, [], res);
            for c = speeds.'
                it = Q.items(arrayfun(@(x) strcmp(x.part.id, c{1}), Q.items));
                tc.verifyTrue(any(strcmp({it.route.ops.op}, 'balance')), c{1});
                s = it.inspection(strcmp({it.inspection.ruleId}, 'balance'));
                tc.verifyEqual({s.state, s.after_op, s.unit}, {'planned', 'balance', 'g·mm'}, c{1});
                tc.verifyEqual(s.hi, 9549 * 6.3 * it.part.mass_kg / (c{2} * k), 'RelTol', 6e-3, c{1});
                B = gbd.prod.balance(it.part, res, gbd.prod.bearingsOn(P, c{1}));
                tc.verifyEqual([B.n, B.G], [c{2} * k, 6.3], 'RelTol', 1e-12, c{1});
                tc.verifyEqual(B.e_um, 9549 * 6.3 / B.n, 'RelTol', 1e-4, c{1});
            end
            % the ring of its bearing shifts the axis of the pinion, and the line says by how much
            it = Q.items(arrayfun(@(x) strcmp(x.part.id, 'pinion'), Q.items));
            s = it.inspection(strcmp({it.inspection.ruleId}, 'balance'));
            tc.verifySubstring(s.reason_en, 'The axis shifts by half of that');
            tc.verifyFalse(contains(s.reason_en, 'in its own bearings'));
            % at a speed where the ring alone takes more than the grade allows
            fast = res;
            fast.R.in.n_cont_max = 3;
            on = gbd.prod.bearingsOn(P, 'pinion');
            I = gbd.prod.inspection(it.part, it.heat, it.route, [], struct('res', fast, 'bearings', on));
            s = I(strcmp({I.ruleId}, 'balance'));
            tc.verifySubstring(s.reason_en, 'Balance the part mounted in its own bearings');
            % without a design the speed is not known, and a planet has no such line
            s = plan('prop_shaft');
            s = s(strcmp({s.ruleId}, 'balance'));
            tc.verifyEqual({s.state, s.hi}, {'not_evaluated', NaN});
            tc.verifySubstring(s.reason_tr, 'Motor ve görev');
            tc.verifyFalse(any(strcmp({plan('planet').ruleId}, 'balance')));
        end

        function testEveryLineIsComplete(tc)
            % the fields of the structure, both languages, a source, and a reason for every line
            Q = prodFixture();
            for k = 1:numel(Q.items)
                it = Q.items(k);
                I = plan(it.part.id);
                tc.verifyEqual(sort(fieldnames(I)), sort(fieldnames(gbd.prod.shape('inspection'))));
                for s = I
                    what = [it.part.id ' ' s.ruleId];
                    tc.verifyTrue(ismember(s.state, {'planned', 'finding', 'not_evaluated'}), what);
                    for f = {'name', 'reason'}
                        tc.verifyNotEmpty(s.([f{1} '_tr']), what);
                        tc.verifyNotEmpty(s.([f{1} '_en']), what);
                    end
                    if ~startsWith(s.ruleId, 'drawing')
                        for f = {'method', 'sample', 'source'}
                            tc.verifyNotEmpty(s.([f{1} '_tr']), what);
                            tc.verifyNotEmpty(s.([f{1} '_en']), what);
                        end
                    end
                    for f = {'name', 'reason', 'method', 'sample', 'source'}
                        for l = {'_tr', '_en'}
                            tc.verifyEmpty(notationLeaks(s.([f{1} l{1}])), what);
                            tc.verifyFalse(contains(s.([f{1} l{1}]), {'%', 'NaN', '..'}), what);
                        end
                    end
                end
                Q.items(k).inspection = I;
            end
            for lang = {'tr', 'en'}
                C = gbd.prod.rows(Q, 'inspection', lang{1});
                tc.verifySize(C, [numel([Q.items.inspection]), numel(gbd.prod.columns('inspection'))]);
            end
        end

        function testRulesCoverEveryKind(tc)
            % a fit, a frame or a roughness of any kind of part has its rule, exactly one
            R = gbd.prod.data('inspection');
            F = struct('kind', '', 'make', 'make', 'mfg', 'forged', 'heat', 'none', 'teeth', 'none', 'helical', false, ...
                'deep_bore', false, 'flange', false, 'hob_clear', true, 'surfaces', {{}});
            for kind = {'gear', 'ring', 'shaft', 'pin', 'carrier', 'housing'}
                F.kind = kind{1};
                F.teeth = 'none';
                if any(strcmp(kind{1}, {'gear', 'ring'}))
                    F.teeth = 'external';
                end
                for m = ["fit:shaft", "fit:hole", "frame", "Ra"]
                    n = nnz(arrayfun(@(w) gbd.prod.matches(w, F), R.when(R.tol_model == m)));
                    tc.verifyEqual(n, 1, [kind{1} ' ' char(m)]);
                end
            end
        end

        function testPartByHand(tc)
            % a part without a design or a plan: the blank from the route, else from the rules
            p = gbd.prod.manualPart('gear', struct('z', 30, 'mn', 3, 'b', 30, 'bore', 40));
            r = struct('ops', gbd.prod.shape('ops'), 'skipped', gbd.prod.shape('skipped'), 'checks', gbd.calc.check(), 'version', '1');
            I = gbd.prod.inspection(p, [], r, []);
            tc.verifyTrue(ismember('teeth_pitch', {I.ruleId}));
            I = gbd.prod.inspection(p, [], r, [], struct('mfg', 'bar'));
            tc.verifyTrue(ismember('ndt_ultrasonic_bar', {I.ruleId}));
        end
    end
end

function it = item(id)
Q = prodFixture();
it = Q.items(arrayfun(@(i) strcmp(i.part.id, id), Q.items));
end

function items = made()
% The parts of the plan that are made.
Q = prodFixture();
items = Q.items(arrayfun(@(i) strcmp(i.part.make_buy, 'make'), Q.items));
end

function T = proposals(id)
maps = prodFixture().settings.proposals;
T = [];
if isKey(maps, id)
    T = maps(id);
end
end

function I = plan(id, opts)
it = item(id);
if nargin < 2
    opts = struct();
end
I = gbd.prod.inspection(it.part, it.heat, it.route, proposals(id), opts);
end

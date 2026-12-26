classdef AgbSiteTest < matlab.unittest.TestCase
    %AGBSITETEST Where a reduction gearbox can drive its accessories from (gbd.agb.site,
    %   gbd.agb.takeoffCheck), on one design of every architecture (designCase).
    %   Independent checks: the 3-D view (gbd.viz.drawM0 to drawM4), whose bodies carry their
    %   axes and speeds; the part plans (gbd.cad.partPlan); legacy gear and shaft ratings;
    %   relations written out by hand.

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    methods (Test)

        function testTakeoffsOfEveryArchitecture(tc, arch)
            % ids, faces, whether an accessory fits on the end, the default face
            want = struct( ...
                'M0', {{{'in', 'prop'}, {'rear', 'rear'}, [false true], 'rear'}}, ...
                'M1', {{{'in', 'mid'}, {'rear', 'rear'}, [false true], 'rear'}}, ...
                'M2', {{{'prop', 'in'}, {'front', 'rear'}, [false false], 'front'}}, ...
                'M3', {{{'in', 'idler_a', 'idler_b', 'prop'}, repmat({'rear'}, 1, 4), [false true true true], 'rear'}}, ...
                'M4', {{{'prop', 'in'}, {'front', 'rear'}, [false false], 'front'}});
            res = designCase(arch);
            before = resultHash(res.R);
            Y = gbd.agb.site(res);
            tc.verifyEqual(resultHash(res.R), before);
            tc.verifyTrue(Y.ok);
            tc.verifyEqual(Y.arch, arch);
            tc.verifyEqual({{Y.takeoffs.id}, {Y.takeoffs.side}, [Y.takeoffs.direct], Y.mount}, want.(arch));
            tc.verifyEqual([Y.takeoffs.floating], strcmp({Y.takeoffs.part}, 'quill'));
            P = gbd.arch.parts(res);
            for t = Y.takeoffs
                s = P.shafts(strcmp({P.shafts.key}, t.part));
                tc.verifyEqual(t.d_o, s.d_o, t.id);
                tc.verifyEqual(t.T, s.T, 'RelTol', 0.01, t.id);   % the part's follows the speed asked for
                share = 1 / (1 + startsWith(t.id, 'idler'));      % two idlers, half the power each
                tc.verifyEqual(t.T * t.n, share * res.R.in.T_PT * res.R.in.n_PT, 'RelTol', 1e-12, t.id);
            end
            tc.verifyEqual({Y.keep.side}, {'rear', 'front'});
        end

        function testSpeedsAndDirections(tc, arch)
            % the bodies of the 3-D view: speeds relative to the input shaft, axes [y z]
            res = designCase(arch);
            Y = gbd.agb.site(res);
            [m, close_] = bodies(res); %#ok<ASGLU>
            where = struct('in', 'input', 'prop', 'output');
            for t = Y.takeoffs
                if isfield(where, t.id)
                    b = m(strcmp({m.role}, where.(t.id)));
                elseif strcmp(t.id, 'mid')
                    b = m(strcmp({m.part}, 'gear'));
                else
                    b = m(strcmp({m.part}, 'idler_gear'));
                    b = b(1 + strcmp(t.id, 'idler_b'));
                end
                tc.verifyEqual(t.rot * t.n, b(1).speed * res.R.in.n_PT, 'RelTol', 1e-12, t.id);
                tc.verifyEqual(t.xy, b(1).centre, 'AbsTol', 1e-9, t.id);
            end
        end

        function testStudyMidShaft(tc)
            res = designCase('M1');
            t = res.R.best.t;
            Y = gbd.agb.site(res);
            mid = Y.takeoffs(2);
            tc.verifyEqual(mid.n, 22000 / t.u1, 'RelTol', 1e-12);
            tc.verifyEqual(mid.n, res.R.best.mid.n, 'RelTol', 1e-12);
            tc.verifyEqual(mid.rot, -1);
            tc.verifyEqual(mid.xy, [0 0]);
            tc.verifyTrue(mid.direct);
            tc.verifySubstring(Y.published_tr, 'ara mil');
        end

        function testPositionsAreThoseOfTheParts(tc)
            for arch = {'M0', 'M1', 'M2', 'M4'}
                res = designCase(arch{1});
                Y = gbd.agb.site(res);
                P = gbd.cad.partPlan(res);
                a = P.layout.axes;
                tc.verifyEqual(xyOf(Y, 'prop', 'mid'), a(strcmp({a.name}, 'output')).xy, 'AbsTol', 1e-9);
                k = strcmp({a.name}, 'input');
                if any(k)
                    tc.verifyEqual(xyOf(Y, 'in'), a(k).xy, 'AbsTol', 1e-9);
                end
                w = P.layout.walls;
                tc.verifyEqual(Y.face.rear, 0);
                tc.verifyEqual(Y.face.front, w(strcmp({w.name}, 'front')).z, 'AbsTol', 1e-9);
                tc.verifyEqual(Y.face.front - Y.nose.length, w(strcmp({w.name}, 'inner')).z + 2.5, 'AbsTol', 1e-9);
                % the nose holds the bearings of the propeller shaft, the bosses those that
                % stand out of the rear face
                p = P.parts(startsWith({P.parts.id}, 'brg_'));
                front = p(strcmp({p.id}, 'brg_prop_roller'));
                tc.verifyGreaterThan(Y.nose.D, front.bearing.D);
                z = arrayfun(@(x) min(arrayfun(@(i) i.t(3), x.instances)), p);
                for h = [P.layout.liners.hold]          % a ring before a liner, with its screws
                    if h.side < 0
                        z(end + 1) = gbd.cad.plan.holdFree(h); %#ok<AGROW>
                    end
                end
                deep = 0;
                if ~isempty(Y.bosses)
                    deep = min(Y.bosses(:, 4));
                end
                tc.verifyEqual(deep, min([0, z]), 'AbsTol', 1e-9);
                for t = Y.takeoffs(strcmp({Y.takeoffs.side}, 'rear'))
                    tc.verifyLessThanOrEqual(t.z, 0);
                end
            end
        end

        function testTheBoxKeepsClearOfTheRings(tc)
            % the ring that keeps a liner stands before the bearing, the heads of its screws
            % before the ring; the propeller flange is as far away as the plan has it
            for arch = {'M1', 'M2', 'M4'}
                res = designCase(arch{1});
                P = gbd.cad.partPlan(res);
                rings = P.parts(startsWith({P.parts.id}, 'retainer_'));
                n = 0;
                for t = gbd.agb.site(res).takeoffs
                    out = 2 * strcmp(t.side, 'front') - 1;
                    for p = rings
                        q = p.instances(1).t;
                        if norm(q(1:2) - t.xy) > 1e-6 || sign(q(3) - 50) ~= out
                            continue
                        end
                        n = n + 1;
                        thick = p.params(strcmp({p.params.name}, 'L')).value;
                        tc.verifyGreaterThan(t.ahead, thick + gbd.cad.rule('hold_free'), [arch{1} ' ' t.id]);
                        face = q(3) + thick * (out < 0);
                        tc.verifyEqual(t.z, face + out * t.ahead, 'AbsTol', 1e-9, [arch{1} ' ' t.id]);
                    end
                    if out > 0
                        s = P.parts(strcmp({P.parts.id}, 'prop_shaft'));
                        z = s.instances(1).t(3) + s.surfaces(strcmp({s.surfaces.type}, 'flange_face')).z1;
                        z = z - s.params(strcmp({s.params.name}, 'flange_t')).value;
                        tc.verifyEqual(t.z + t.room, z, 'AbsTol', 1e-9, arch{1});
                    else
                        tc.verifyEqual(t.room, Inf);
                    end
                end
                tc.verifyGreaterThan(n, 0, arch{1});
            end
        end

        function testDriveOfTheTakeoffs(tc)
            % a shaft that ends at the face gets a quill, one that runs on carries the gear
            % itself, a floating one runs through a sleeve
            want = struct('M0', {{'shaft', 'own'}}, 'M1', {{'shaft', 'own'}}, 'M2', {{'shaft', 'sleeve'}}, ...
                'M3', {{'shaft', 'own', 'own', 'own'}}, 'M4', {{'shaft', 'sleeve'}});
            for arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
                Y = gbd.agb.site(designCase(arch{1}));
                tc.verifyEqual({Y.takeoffs.drive}, want.(arch{1}), arch{1});
            end
        end

        function testGearsOfTheTakeoffs(tc)
            % the gear an accessory gear can mesh with: its load by hand, which flank is free
            res = designCase('M1');
            [t, s1] = deal(res.R.best.t, res.R.best.s1);
            Y = gbd.agb.site(res);
            [in, mid] = deal(Y.takeoffs(1).gears, Y.takeoffs(2).gears);
            tc.verifyEqual([in.z, mid.z], [t.z1, t.z2]);
            tc.verifyEqual([in.driven, mid.driven], [false true]);
            tc.verifyEqual(mid.d, t.z2 * s1.mn / cosd(mid.beta), 'RelTol', 1e-12);
            tc.verifyEqual(mid.w, 2000 * Y.takeoffs(2).T / (mid.d * s1.b), 'RelTol', 1e-9);
            tc.verifyEqual([in.S_F, mid.S_F], [s1.r.S_F1, s1.r.S_F2]);
            tc.verifyGreaterThan(mid.Y_S, 1.5);
            tc.verifyLessThan(mid.Y_S, 2.5);
            idler = gbd.agb.site(designCase('M3')).takeoffs(2).gears;
            tc.verifyEqual([idler.driven], [true false]);
            tc.verifyEmpty(gbd.agb.site(designCase('M4')).takeoffs(1).gears);
        end

        function testKeepOutCircles(tc)
            res = designCase('M1');
            L = res.R.best;
            Y = gbd.agb.site(res, struct('tunnel_mm', 70));
            tc.verifyEqual(Y.keep(1).xy, [0 L.s1.g.a]);
            tc.verifyEqual(Y.keep(1).r, 70);
            tc.verifyEqual(Y.keep(2).xy, [0 0]);
            tc.verifyEqual(Y.keep(2).r, L.prop.sh.d_o + 10);   % flange diameter 2 d_o
            tc.verifyEqual(Y.outline, [0 0 L.env.D_z; 0 L.s1.g.a L.env.D_z]);
            tc.verifyEqual(size(gbd.agb.site(designCase('M4')).outline), [1 3]);
        end

        function testUnknownTunnelIsSaid(tc)
            % the T700 example has the radius of the T700 example, any other engine none
            res = designCase('M1');
            tc.verifyEqual(gbd.agb.site(res).keep(1).r, 70);
            tc.verifyEmpty(gbd.agb.site(res).findings);
            res.params.engine_id = 'ct7_9';
            Y = gbd.agb.site(res);
            tc.verifyEqual({Y.findings.code}, {'tunnel_unknown'});
            tc.verifyEqual(Y.keep(1).r, res.R.best.inp.sh.d_o / 2 + 10);
            tc.verifySubstring(Y.findings.msg_tr, 'Motorun ön yüzünün ölçüleri bilinmiyor.');
            tc.verifySubstring(Y.findings.msg_en, [gbd.ui.fmt(Y.keep(1).r, 'en') ' mm']);
            tc.verifyEmpty(gbd.agb.site(res, struct('tunnel_mm', 70)).findings);
        end

        function testPlacesOfTheEngines(tc)
            res = designCase('M2');
            res.params.engine_id = 'pt6a_1971';
            Y = gbd.agb.site(res, struct('tunnel_mm', 70));
            tc.verifyEqual({Y.findings.code}, {'floating', 'front_room', 'bevel'});
            tc.verifySubstring(Y.published_en, 'propeller shaft');
            for id = {'t56_a1', 'ct7_9', 'study_t700'}
                res.params.engine_id = id{1};
                Y = gbd.agb.site(res);
                tc.verifyTrue(endsWith(Y.published_tr, '.') && endsWith(Y.published_en, '.'));
                tc.verifyFalse(ismember('bevel', {Y.findings.code}));
            end
            res.params.engine_id = 'custom';
            tc.verifyEmpty(gbd.agb.site(res).published_en);
        end

        function testNoDesignGivesNoSite(tc)
            res = designCase('M1');
            res.ok = false;
            for x = {res, []}
                Y = gbd.agb.site(x{1});
                tc.verifyFalse(Y.ok);
                tc.verifyEmpty(Y.takeoffs);
                tc.verifyEqual({Y.findings.code}, {'no_design'});
            end
        end

        function testTakeoffRoot(tc)
            % the generator of the study on the gear of the intermediate shaft, by hand:
            % w = 2000 46.89/(114 10/cos 15) for 57 teeth of m 2, 10 mm wide
            res = designCase('M1');
            before = resultHash(res.R);
            mid = gbd.agb.site(res).takeoffs(2);
            w = 2000 * 46.89 * cosd(15) / (114 * 10);
            c = gbd.agb.takeoffCheck(res, mid, struct('w', w));
            g = mid.gears;
            R = -1.2 * w / g.w;
            M = 0.8 - 0.15 * g.Y_S;
            Y_M = 1 / (1 - R * (1 - M) / (1 + M));
            tc.verifyLessThan(Y_M, 1);
            tc.verifyEqual([c.root.R, c.root.Y_M, c.root.S_F], [R, Y_M, res.R.best.s1.r.S_F2 * Y_M], 'RelTol', 1e-12);
            Y_free = 1 / (1 + 1.2 * g.w / w * (1 - M) / (1 + M));
            tc.verifyEqual(c.root.S_F_acc, res.R.best.s1.r.S_F2 * g.w / w * Y_free, 'RelTol', 1e-12);
            tc.verifyGreaterThan(c.root.S_F_acc, c.root.S_F);
            tc.verifyEqual(c.root.ok, c.root.S_F >= 1.5);
            tc.verifyEqual(c.rise, 1);
            tc.verifyEmpty(c.mesh);
            % equal loads on both flanks: an idler, R = -1.2, both flanks alike
            e = gbd.agb.takeoffCheck(res, mid, struct('w', g.w)).root;
            tc.verifyEqual([e.R, e.Y_M], [-1.2, gbd.agb.secondFlank(-1.2, g.Y_S)], 'RelTol', 1e-12);
            tc.verifyEqual(e.S_F_acc, e.S_F, 'RelTol', 1e-12);
            tc.verifyEqual(c.ok, c.root.ok && c.shaft.ok);
            tc.verifyEqual(resultHash(res.R), before);
            % the input pinion gives power with the flank its mesh already loads
            in = gbd.agb.site(res).takeoffs(1);
            c = gbd.agb.takeoffCheck(res, in, struct('w', w));
            tc.verifyEqual([c.root.Y_M, c.root.S_F], [1, res.R.best.s1.r.S_F1]);
            % a tooth load far above that of the main mesh fails
            c = gbd.agb.takeoffCheck(res, mid, struct('w', 20 * g.w));
            tc.verifyFalse(c.root.ok);
            tc.verifyFalse(c.ok);
        end

        function testIdlerTakeoffRaisesItsStage(tc)
            % a tenth of the power behind one of the two idlers of M3: the output gear takes
            % the same power from both, so that path carries (1 + 0.1)/2 of it. The mesh is
            % rated again by iso6336_lite at 1.1 times its torque
            res = designCase('M3');
            t = gbd.agb.site(res).takeoffs(2);
            tc.verifyEqual(t.T * t.n, res.R.in.T_PT * res.R.in.n_PT / 2, 'RelTol', 1e-12);
            c = gbd.agb.takeoffCheck(res, t, struct('T', 0.2 * t.T));
            tc.verifyEqual(c.rise, 1.1, 'RelTol', 1e-12);
            P = gbd.arch.parts(res);
            m = P.meshes(strcmp({P.meshes.key}, 'stage1'));
            r = iso6336_lite(m.ref.g, 1.1 * m.T1, m.n1, m.f);
            tc.verifyEqual([c.mesh.S_H, c.mesh.S_F_mate, c.root.S_F], [r.S_H, r.S_F1, r.S_F2], 'RelTol', 1e-9);
            tc.verifyEqual(c.mesh.ok, r.S_H >= 1.2 && r.S_F1 >= 1.5);
            s = P.shafts(strcmp({P.shafts.key}, 'idler'));
            own = shaft_check(s.d_o, s.d_i, s.T, 1.1 * s.M_alt, 1.1 * s.F_a, s.T_lim, 1.1 * s.M_lim, 1.1 * s.F_a_lim, res.R.in);
            tc.verifyEqual([c.shaft.n_f, c.shaft.n_yield], [own.n_f, own.n_yield], 'RelTol', 1e-12);
            % the input shaft feeds both paths: nothing rises
            tc.verifyEqual(gbd.agb.takeoffCheck(res, gbd.agb.site(res).takeoffs(1), struct('T', 50)).rise, 1);
        end

        function testTakeoffShaft(tc, arch)
            % nothing extra: the section of the design; its strength by hand with 200 N·m more;
            % a moment it cannot carry fails
            res = designCase(arch);
            in = res.R.in;
            P = gbd.arch.parts(res);
            for t = gbd.agb.site(res).takeoffs
                c = gbd.agb.takeoffCheck(res, t, struct());
                tc.verifyTrue(c.ok, t.id);
                if t.floating
                    tc.verifyEmpty(c.shaft);
                    tc.verifyFalse(gbd.agb.takeoffCheck(res, t, struct('M', 1)).ok);
                    continue
                end
                s = P.shafts(strcmp({P.shafts.key}, t.part));
                tc.verifyEqual([c.shaft.n_f, c.shaft.n_yield, c.shaft.n_ult], c.shaft.before);
                tc.verifyEqual(c.shaft.n_f, s.ref.sh.n_f, 'RelTol', 1e-9);
                c = gbd.agb.takeoffCheck(res, t, struct('M', 200, 'M_lim', 300));
                W = pi / 32 * (s.d_o^4 - s.d_i^4) / s.d_o;
                A = pi / 4 * (s.d_o^2 - s.d_i^2);
                stress = hypot((s.M_lim + 300) * 1e3 / W + s.F_a_lim / A, sqrt(3) * s.T_lim * 1e3 / (2 * W));
                tc.verifyEqual(c.shaft.n_yield, in.shaft_sy / stress, 'RelTol', 1e-9, t.id);
                tc.verifyLessThan(c.shaft.n_f, c.shaft.before(1));
                tc.verifyFalse(gbd.agb.takeoffCheck(res, t, struct('M', 1e6)).ok);
            end
        end

        function testTextsInBothLanguages(tc)
            T = readtable(fullfile(fileparts(which('gbd_setup')), 'data', 'strings', 'agbsite.csv'), ...
                'Delimiter', ';', 'TextType', 'char', 'Encoding', 'UTF-8');
            tc.verifyEqual(cellfun(@(s) count(s, '%s'), T.tr), cellfun(@(s) count(s, '%s'), T.en));
            for arch = {'M1', 'M2'}
                for w = gbd.agb.site(designCase(arch{1})).findings
                    tc.verifyFalse(any(contains({w.msg_tr, w.msg_en, w.action_tr, w.action_en}, '%')));
                end
            end
        end
    end
end

function [m, closer] = bodies(res)
% The moving bodies of the 3-D view of the design (gbd.arch.catalog, draw).
C = gbd.arch.catalog();
fig = figure('Visible', 'off');
closer = onCleanup(@() close(fig));
p = C(strcmp({C.code}, res.arch)).draw(axes(fig), res.R.best);
m = p.motion;
end

function xy = xyOf(Y, varargin)
% The axis of the first take-off with one of the ids.
k = find(ismember({Y.takeoffs.id}, varargin), 1);
xy = Y.takeoffs(k).xy;
end

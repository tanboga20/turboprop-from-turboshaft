classdef MaterialEffectTest < matlab.unittest.TestCase
    % What the material of a part changes in the temperatures, the fits and the drawing (gbd.mat.physics).

    methods (Test)
        function testValuesOfTheGrades(tc)
            % the numbers of the documents reach the calculation; a missing one is named
            m = gbd.mat.physics('WE43');
            tc.verifyEqual([m.k, m.cp, m.alpha, m.rho], [51, 966, 26.7e-6, 1840], 'RelTol', 1e-9);
            tc.verifyEqual(m.limit, 172 / 1.25, 'RelTol', 1e-9);                    % yield strength over the casting factor
            tc.verifyLessThan(m.E, 0.65 * gbd.mat.physics('A357').E);
            tc.verifyEqual(gbd.mat.physics('A357').k, 152.3);            % MIL-HDBK-5J, 88 Btu/(h ft °F)
            tc.verifyEqual(gbd.mat.physics('TI64').k, 7.6, 'AbsTol', 0.5);
            for p = gbd.mat.inputs()
                for id = p.grades
                    m = gbd.mat.physics(id{1});
                    tc.verifyTrue(all(isfinite([m.k, m.cp, m.alpha, m.E, m.nu, m.rho])), id{1});
                    tc.verifyEqual(isempty(m.like), isempty(m.filled), id{1});     % what is borrowed is named
                end
            end
            tc.verifyError(@() gbd.mat.physics('no such grade'), 'gbd:therm:material');
        end

        function testALinerInMagnesiumNeedsATighterFit(tc)
            % by hand: hot, magnesium leaves the steel by (26.7 - 11.9)e-6 a kelvin, aluminium by (21.5 - 11.9)e-6;
            % the least fit less that and the 5 µm of the surfaces is what holds
            D = 100;
            for x = {'A357', 21.5e-6; 'WE43', 26.7e-6}.'
                cast = gbd.mat.physics(x{1});
                s = gbd.cad.plan.linerSize(D, 5, [], cast);
                tc.assertTrue(s.ok, x{1});
                tc.verifyEqual(s.hold, s.fit(1) - 5 - 1e3 * s.D_out * (x{2} - 11.9e-6) * 100, 'AbsTol', 1e-6, x{1});
                tc.verifyGreaterThanOrEqual(s.hold, 10);
                tc.verifyLessThanOrEqual(s.sigma, cast.limit);
                fit.(x{1}) = s.fit(1);
            end
            tc.verifyGreaterThan(fit.WE43, fit.A357 + 40);
            % a casting that yields early finds none, and nothing is bent to give it one
            weak = gbd.mat.physics('WE43');
            weak.limit = 40;
            tc.verifyFalse(gbd.cad.plan.linerSize(D, 5, [], weak).ok);
        end

        function testTheBossesOfTheAccessoryGearbox(tc)
            % A357 keeps the rules of MIL-HDBK-5J; another alloy brings its own yield strength
            [a, m] = deal(gbd.agb.boss('A357'), gbd.agb.boss('WE43'));
            tc.verifyEqual(gbd.agb.boss(), a);
            tc.verifyEqual(m.yield, 172);
            tc.verifyEqual(m.bearing / m.yield, a.bearing / a.yield, 'RelTol', 1e-12);
            tc.verifyLessThan(m.E, a.E);
            tc.verifySubstring(m.from, 'WE43');
        end

        function testTheDrawingFollowsTheAlloys(tc)
            % the study in WE43 and Ti-6Al-4V: thicker plates, tighter liners, the density of each alloy
            res = designCase('M1');
            P = gbd.cad.partPlan(res);
            Q = gbd.cad.partPlan(light(res));
            t = @(P) paramOf(P.parts(strcmp({P.parts.kind}, 'carrier')), 'plate_t');
            tc.verifyEqual(t(Q), ceil(gbd.mat.plateFactor('TI64') * 0.25 * faceOf(res) - 1e-9));
            tc.verifyGreaterThan(t(Q), t(P));
            tc.verifyTrue(all([Q.layout.liners.ok]));
            for k = 1:numel(P.layout.liners)
                tc.verifyGreaterThan(Q.layout.liners(k).fit_um(1), P.layout.liners(k).fit_um(1), Q.layout.liners(k).part);
            end
            h = Q.parts(strcmp({Q.parts.kind}, 'housing'));
            tc.verifyEqual([h.mass_kg] ./ [h.volume_mm3], repmat(1.84e-6, 1, numel(h)), 'RelTol', 1e-6);
            tc.verifyEqual({Q.findings.code}, {P.findings.code});           % the alloys bring no new finding
        end

        function testARingIsOnlyWiderWhereItsTeethAskForIt(tc)
            % the study as M1: with the steel it has, the ring is rated as the design rated it
            res = designCase('M1');
            used = gbd.mat.of(res.R.in, 'ring');
            m = gbd.arch.parts(res).meshes;
            m = m(strcmp({m.tag}, 'pr'));
            tc.assertNotEmpty(m);
            tc.verifyEqual(gbd.mat.ringWidth(res, used), 1);
            % the same design with stricter limits: the width that is missing, by hand
            hard = res;
            [hard.R.in.SH_min, hard.R.in.SF_min] = deal(1, 10);
            SF = min(arrayfun(@(x) min(x.ref.r.S_F2, x.ref.rs.S_F2), m));
            tc.verifyEqual(gbd.mat.ringWidth(hard, used), 10 / SF, 'RelTol', 1e-9);
            [hard.R.in.SH_min, hard.R.in.SF_min] = deal(5, 0.1);
            SH = min(arrayfun(@(x) min(x.ref.r.S_H, x.ref.rs.S_H), m));
            tc.verifyEqual(gbd.mat.ringWidth(hard, used), (5 / SH)^2, 'RelTol', 1e-9);
            % a carburized steel carries more than a nitrided one, so it never asks for more width
            tc.verifyLessThan(gbd.mat.ringWidth(hard, 'P53'), gbd.mat.ringWidth(hard, 'N13'));
        end

        function testTheTemperaturesFollowTheAlloys(tc)
            % the study in both sets of alloys: the heat balance closes, titanium keeps the heat of the planets
            % in, and the magnesium housing moves the gears further apart when it is warm
            res = designCase('M1');
            [a, b] = deal(warm(res), warm(light(res)));
            for s = [a, b]
                tc.verifyTrue(s.converged);
                tc.verifyLessThan(abs(s.balance_pct), 0.01);
            end
            tc.verifyNotEqual(b.mid, a.mid);
            mesh = struct('z1', 30, 'z2', 90, 'mn', 3, 'alpha_n', 20, 'beta', 0, 'x1', 0, 'x2', 0, 'internal', false, ...
                'alpha1', 11.9e-6, 'alpha2', 11.9e-6);
            T = struct('frame', [20; 100], 'gear1', [20; 100], 'gear2', [20; 100]);
            for x = {'A357', 'WE43'}
                mesh.alpha_frame = gbd.mat.physics(x{1}).alpha;
                more = 2 * 180 * sind(20) * (mesh.alpha_frame - 11.9e-6) * 80;                  % mm along the normal, by hand
                tc.verifyEqual(diff(gbd.therm.backlash(mesh, T, []).dj), more, 'RelTol', 0.02, x{1});
            end
            % the page of the temperatures takes the alloys of the design
            v = gbd.calc.thermal.designSets(light(res));
            tc.verifyEqual({v(1).values.mat_housing, v(1).values.mat_carrier}, {'WE43', 'TI64'});
            m = gbd.calc.thermal.metals(v(1).values);
            tc.verifyEqual([m.housing.alpha, m.carrier.k], [26.7e-6, gbd.mat.physics('TI64').k]);
        end
    end
end

function res = light(res)
% The design with a housing of WE43 and a carrier of Ti-6Al-4V, its teeth and bearings as they are.
res.R.in.mat.housing = 'WE43';
res.R.in.mat.carrier = 'TI64';
res.R.in.rho_al = gbd.mat.rho(res.R.in, 'housing');
end

function s = warm(res)
s = gbd.therm.states(res, struct('only', {{'takeoff'}}));
end

function x = paramOf(p, name)
x = p.params(strcmp({p.params.name}, name)).value;
end

function b = faceOf(res)
v = gbd.calc.carrierfea.designSets(res);
b = v(end).values.b_mm;
end

classdef BladePageTest < matlab.unittest.TestCase
    %BLADEPAGETEST The page "Propeller blade" (gbd.calc.blade) and the blade as a CATIA part
    %   (gbd.blade.part). The blade calculation itself is held against the wind tunnel in BladeTest.
    %
    %   Independent checks: thrust, power and efficiency of the page against each other, the thrust
    %   an aircraft needs by hand; volume, centroid and direction of the part from its sections.

    methods (Test)

        function testRowsFitTogether(tc)
            in = changed('bl_up_V', 220, 'bl_LD', 14, 'bl_span_m', 15, 'bl_climb_ms', 6);
            out = gbd.calc.blade.compute(in);
            at = @(id) out.rows(strcmp({out.rows.id}, id)).value;
            for p = {'to', in.bl_to_V, in.bl_to_P; 'up', in.bl_up_V, in.bl_up_P; 'cr', in.bl_cr_V, in.bl_cr_P}.'
                tc.verifyEqual(at(['T_' p{1}]) * p{2} / 3.6 / (1000 * p{3}), at(['eta_' p{1}]) / 100, 'RelTol', 1e-3, p{1});
            end
            tc.verifyEqual(at('Q'), 1000 * in.bl_to_P / (pi * in.bl_n_rpm / 30), 'RelTol', 1e-3);
            tc.verifyEqual(at('v_cr'), hypot(450 / 3.6, pi * 2.67 * 1700 / 60), 'RelTol', 1e-9);
            tc.verifyEqual(at('need_cr'), 5000 * 9.80665 / 14, 'RelTol', 1e-9);
            tc.verifyEqual(at('m'), 2 * 5 * at('m1'), 'RelTol', 1e-9);
            tc.verifyEqual(out.headline.value, at('eta_cr'), 'RelTol', 1e-9);
            % faster and with less torque in cruise: better there than on the runway
            tc.verifyGreaterThan(at('eta_cr'), at('eta_to'));
            tc.verifyGreaterThan(at('T_to'), at('T_up'));
            tc.verifyGreaterThan(at('T_up'), at('T_cr'));
        end

        function testAccuracyStandsInTheTable(tc)
            % the page shows what the stored comparison with the wind tunnel gives
            for f = {'clarky', 'naca16'}
                out = gbd.calc.blade.compute(changed('bl_family', f{1}));
                T = readtable(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'blades', 'compared.csv'), ...
                    'Delimiter', ';', 'TextType', 'string');
                ids = struct('clarky', "5868-9", 'naca16', "10-3-062-045");
                T = T(T.id == ids.(f{1}) & T.hub == "spinner" & ~isnan(T.CT_calc), :);
                e = 100 * (T.CT_calc ./ T.CT - 1);
                at = @(id) out.rows(strcmp({out.rows.id}, id)).value;
                tc.verifyEqual([at('acc_T'), at('acc_lo'), at('acc_hi')], ...
                    [mean(e(T.normal == 1)), min(e), max(e)], 'AbsTol', 1e-6, f{1});
            end
        end

        function testPropellersOfTheTests(tc)
            % the blade of a test propeller keeps its form at any diameter
            for w = {'clark', '5868-9'; 'high', '10-3-062-045'}.'
                out = gbd.calc.blade.compute(changed('bl_way', w{1}, 'bl_D_m', 3.2));
                B = gbd.blade.form(w{2}, 3.2, 5);
                at = @(id) out.rows(strcmp({out.rows.id}, id)).value;
                tc.verifyEqual(at('c75'), 1000 * interp1(B.r / 1.6, B.c, 0.75), 'RelTol', 1e-9, w{1});
                tc.verifyTrue(any(strcmp({out.warnings.code}, 'blade_number')), w{1});     % 5 blades were not measured
            end
        end

        function testWarningBesideNacaPoints(tc)
            % past the greatest lift the page warns and names how far the calculation was off for
            % the propeller NACA measured
            A = gbd.blade.accuracy('clarky');
            out = gbd.calc.blade.compute(changed('bl_way', 'clark', 'bl_blades', 3, 'bl_to_P', 1200));
            w = out.warnings(strcmp({out.warnings.code}, 'blade_outside'));
            tc.assertNumElements(w, 1);
            least = gbd.calc.shared.short(-A.loOut);
            tc.verifySubstring(w.msg_en, ['up to ' least{2} '% too little thrust']);
            % take-off at the engine's power, NACA 16: deeper than NACA went with these sections
            out = gbd.calc.blade.compute(changed());
            w = out.warnings(strcmp({out.warnings.code}, 'blade_outside'));
            tc.verifyLessThan(gbd.blade.accuracy('naca16').deepest, 0.9);
            tc.verifySubstring(w.msg_en, gbd.ui.str('blade_outside_unknown', 'en'));
            % a third of the power on the measured blade: far from its greatest lift
            out = gbd.calc.blade.compute(changed('bl_way', 'clark', 'bl_to_P', 300, 'bl_cr_P', 300));
            tc.verifyFalse(any(strcmp({out.warnings.code}, 'blade_outside')));
        end

        function testWidthIsThatOfRealBlades(tc)
            % the blade form NACA drew must pass the limit, an absurd one must not
            at = @(id, h) gbd.blade.activity(gbd.blade.form(id, 3, h));
            tc.verifyLessThan([at('5868-9', 3), at('10-3-062-045', 2)], 230);
            out = gbd.calc.blade.compute(changed('bl_blades', 2, 'bl_D_m', 1.8, 'bl_to_P', 1500));
            tc.verifyEqual(out.checks(strcmp({out.checks.id}, 'width')).state, 'finding');
        end

        function testHollowBladeIsNeverSuitable(tc)
            % the thin wall bends by itself, which the bar does not know: above the limit the check
            % fails, below it it stays open and sends the user to ANSYS
            M = gbd.blade.data().materials;
            limit = M.UTS(M.id == "steel") / 4;
            seen = strings(1, 0);
            for rpm = 1000:100:2000
                out = gbd.calc.blade.compute(changed('bl_way', 'clark', 'bl_blades', 3, 'bl_D_m', 3.048, ...
                    'bl_n_rpm', rpm, 'bl_to_P', 900, 'bl_material', 'steel'));
                c = out.checks(strcmp({out.checks.id}, 'stress'));
                want = 'finding';
                if c.value <= limit
                    want = 'not_evaluated';
                    tc.verifySubstring(c.reason_en, 'solve the blade in ANSYS');
                    tc.verifySubstring(c.reason_tr, 'ANSYS’te çöz');
                end
                tc.verifyNotEqual(out.headline.state, 'pass');
                tc.verifyEqual(c.state, want, sprintf('%g rpm, %g MPa', rpm, c.value));
                tc.verifyEqual(c.limit, limit, 'RelTol', 1e-9);
                w = out.warnings(strcmp({out.warnings.code}, 'blade_hollow'));
                tc.assertNumElements(w, 1);
                tc.verifySubstring(w.action_en, gbd.ui.str('blade_next', 'en'));
                seen(end + 1) = c.state; %#ok<AGROW>
            end
            tc.verifyEqual(unique(seen), ["finding" "not_evaluated"], 'the speeds tried reach both');
            % solid and foam filled: no such warning
            for m = {'aluminium', 'glass'}
                out = gbd.calc.blade.compute(changed('bl_material', m{1}));
                tc.verifyFalse(any(strcmp({out.warnings.code}, 'blade_hollow')), m{1});
            end
        end

        function testMissingFlightsAreAskedFor(tc)
            for c = {{'bl_use', 'climb'}, 'bl_up_V'; {'bl_use', 'loiter'}, 'bl_lo_V'; {'bl_lo_V', 250}, 'bl_lo_P'; ...
                    {'bl_use', 'mixed', 'bl_cr_t', 0}, 'bl_cr_t'}.'
                out = gbd.calc.blade.compute(changed(c{1}{:}));
                tc.verifyEqual(out.headline.state, 'not_evaluated', c{2});
                tc.verifyTrue(any(strcmp({out.warnings.field}, c{2})), c{2});
                tc.verifyFalse(isfield(out, 'cad'), c{2});
            end
        end

        function testInputsFromTheDesign(tc)
            tc.verifyEmpty(gbd.calc.blade.designSets([]));
            res = designCase('M1');
            p = res.params;
            sets = gbd.calc.blade.designSets(res);
            tc.assertNumElements(sets, 1);
            v = sets.values;
            tc.verifyEqual(v.bl_to_P, p.P_TO_kW, 'RelTol', 1e-9);
            tc.verifyEqual(v.bl_n_rpm, res.R.in.n_prop, 'RelTol', 1e-9);
            S = gbd.calc.blade.spec();
            tc.verifyEmpty(setdiff(fieldnames(v), {S.inputs.id}));
        end

        % ---- the part

        function testPartFromItsSections(tc)
            for w = {'own', 'clark', 'high'}
                [P, s] = planOf('bl_way', w{1});
                p = P.parts;
                S = p.features.args.sections;
                tc.verifyEqual({p.kind, p.make_buy, p.qty}, {'blade', 'make', 5}, w{1});
                tc.verifyTrue(all(diff([S.z]) > 0), w{1});
                tc.verifyLessThanOrEqual(S(end).z, 1000 * s.P.B.D / 2 + 1e-9, w{1});
                area = zeros(1, numel(S));
                for k = 1:numel(S)
                    G = polyshape(S(k).points, 'Simplify', false);
                    chord = max(vecnorm(S(k).points - mean(S(k).points([1 end], :)), 2, 2));
                    [cx, cy] = centroid(G);
                    area(k) = G.area;
                    tc.verifyLessThan(hypot(cx, cy), 0.01 * chord, sprintf('%s %d', w{1}, k));
                    % the tail: 1 mm, or what the outline of the section has there if that is more
                    wide = 1;
                    if k > 2
                        [~, i] = min(abs(1000 * s.P.B.r - S(k).z));
                        [x, y] = gbd.blade.outline(s.P.B.family, s.P.B.tc(i), s.P.B.cld(i));
                        wide = max(1, 1000 * s.P.B.c(i) * hypot(x(1) - x(end), y(1) - y(end)));
                    end
                    tail = norm(S(k).points(1, :) - S(k).points(end, :));
                    tc.verifyEqual(tail, wide, 'AbsTol', 0.05, sprintf('%s %d', w{1}, k));
                    tc.verifyGreaterThan(mean(S(k).points([1 end], 2)), 0);     % tail to +Y, so the nose leads
                    tc.verifyEqual([S(k).edges.i0; S(k).edges.i1], [1 33; 33 1]);
                end
                tc.verifyEqual(p.volume_mm3, trapz([S.z], area), 'RelTol', 0.04, w{1});
                box = gbd.cad.partBox(p);
                tc.verifyEqual(box([3 6]), [S(1).z, S(end).z], 'AbsTol', 1e-9, w{1});
            end
        end

        function testSolidMetalBladeWeighsAsCalculated(tc)
            % solid aluminium: the volume of the part against the mass the page gives
            [P, s] = planOf('bl_way', 'own');
            M = gbd.blade.data().materials;
            rho = M.rho(M.id == "aluminium");
            tc.verifyEqual(P.parts.volume_mm3 * 1e-9 * rho, s.P.body.mass, 'RelTol', 0.08);
        end

        function testBuiltBladeAgreesWithThePlan(tc)
            % what CATIA V5 R19 has measured on two blades (26 December 2026); in the third row
            % two curves led the surface along the edges, and the shank came out with a neck
            built = {'own', '4474365.76684362', '-93.038618 -90.497571 133.5 83.42773 91.095553 1326.689145', 'pass'; ...
                'high', '6046045.63623919', '-130.419746 -102.191174 133.5 120.867325 103.502574 1301.791875', 'pass'; ...
                'own', '4473762.88084623', '-93.124671 -90.922585 133.5 89.285773 91.180221 1326.689145', 'finding'};
            for b = built.'
                P = planOf('bl_way', b{1});
                folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
                item = {'start;;;2026-12-26T04:22:34', 'part_number;RGB-PAL-001;;1', ['volume;PartBody;;' b{2}], ...
                    ['bbox;PartBody;;' b{3}], 'feature;Blade;CloseSurface;1', 'body;PartBody;;1', 'ref;AXIS_Z;line;1', ...
                    'ref;REF_A;plane;1', 'saved;CAD\RGB-PAL-001.CATPart;;1', 'closed;;;1', 'end;;;17.5'};
                gbd.io.writeAtomic(fullfile(folder, 'RGB-PAL-001.csv'), ...
                    strjoin([{'part;item;name;type;value'}, strcat('RGB-PAL-001;', item)], newline));
                C = gbd.cad.compare(P, folder);
                rows = C.parts.rows;
                tc.verifyEqual(C.parts.state, b{4}, strjoin({rows.reason_en}, newline));
                tc.verifyEqual(rows(strcmp({rows.id}, 'bbox')).state, b{4});
                tc.verifyEqual(rows(strcmp({rows.id}, 'volume')).state, 'pass');
            end
        end

        function testScriptOfTheBlade(tc)
            root = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            out = gbd.calc.blade.compute(changed());
            P = out.cad();
            tc.verifyEqual(P.parts.partNo, 'RGB-PAL-001');
            [text, data] = gbd.cad.vbs.partScript(P.parts);
            tc.verifyEqual(count(text, 'LoftSections '), 1);
            % the table holds every section, from its first point round to it again
            f = P.parts.features(end);
            cells = split(splitlines(strtrim(data)), ';');
            for k = 1:numel(f.args.sections)
                q = f.args.sections(k);
                at = str2double(cells(strcmp(cells(:, 1), sprintf('%s %d', f.name, k)), [4 5 7 8]));
                tc.assertNotEmpty(at);
                tc.verifyEqual(at(1, 1:2), q.points(1, :), 'AbsTol', 1e-6);
                tc.verifyEqual(at(end, 3:4), q.points(1, :), 'AbsTol', 1e-6);
                tc.verifyEqual(at(2:end, 1:2), at(1:end - 1, 3:4), 'AbsTol', 1e-6);
            end
            J = gbd.cad.writeJob(P, root, struct('staging', fullfile(root, 'stage'), 'lang', 'en'));
            tc.verifyEqual(numel(J.scripts), 1);
            tc.verifyTrue(isfile(fullfile(J.stage, 'Betikler', J.scripts.file)));
            tc.verifyTrue(isfile(fullfile(J.user, 'NASIL_CALISTIRILIR.txt')));
            lib = fileread(fullfile(J.stage, 'Betikler', 'catlib.vbs'));
            tc.verifySubstring(lib, 'Sub LoftSections(');
            % the solid is the outer shape only: no material, and the notes for ANSYS say what to do
            list = strsplit(strtrim(fileread(fullfile(J.stage, 'Betikler', 'malzemeler.csv'))), newline);
            tc.verifyNumElements(list, 1);
            note = fileread(fullfile(J.user, 'ANSYS', 'parca-malzeme.csv'));
            tc.verifySubstring(note, gbd.ui.str('cadmaterial_blade_note', 'en'));
            tc.verifyFalse(contains(note, gbd.ui.str('cadmaterial_bought_note', 'en')));
            tc.verifySubstring(fileread(fullfile(J.user, 'ANSYS', 'malzeme-ata.py')), 'This body is a propeller blade');
        end

        function testPageWritesTheScript(tc)
            % the button of the real page: only with a blade, and a folder with its script
            root = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            fig = uifigure('Visible', 'off', 'Position', [60 60 1280 860]);
            tc.addTeardown(@() delete(fig));
            ctx = StubContext();
            C = gbd.tools.catalog();
            P = gbd.tools.CalcPage(uipanel(uigridlayout(fig, [1 1])), ctx, C(strcmp({C.id}, 'calc.blade')));
            tc.verifyFalse(logical(P.Buttons.cad.Visible));
            tc.verifyFalse(logical(P.Buttons.next.Visible));
            P.compute();
            tc.verifyEqual(P.Buttons.next.Text, gbd.ui.str('blade_next', ctx.language()));
            tc.verifyTrue(any(strcmp({C.id}, P.Out.next.tool)), 'the button leads to a page there is');
            tc.verifyTrue(logical(P.Buttons.cad.Visible));
            folder = P.exportCad(root);
            tc.verifyTrue(isfile(fullfile(folder, 'Betikler', 'catlib.vbs')));
            tc.verifySubstring(P.Message.Text, folder);
        end
    end
end

function in = changed(varargin)
% The default inputs with the given ones changed.
in = gbd.calc.defaults(gbd.calc.blade.spec());
for k = 1:2:numel(varargin)
    in.(varargin{k}) = varargin{k + 1};
end
end

function [P, s] = planOf(varargin)
% The part plan of the blade the page finds for these inputs.
s = gbd.calc.blade.solve(changed(varargin{:}));
P = gbd.blade.cadPlan(s, '');
end

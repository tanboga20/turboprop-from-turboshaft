classdef MaterialsPageTest < matlab.unittest.TestCase
%MATERIALSPAGETEST The page Materials: what every part is made of, why, and what could take its place.

    methods (Test)
        function testARowForEveryPartHeaviestFirst(tc)
            res = chosen();
            R = gbd.mat.rows(res);
            ids = {R.id};
            tc.verifyEmpty(setdiff({'gear', 'ring', 'pin', 'shaft', 'carrier', 'housing', 'race', 'liner', 'spacer', 'bolt', 'nut', ...
                'dowel', 'cage', 'spline', 'lipseal', 'oring', 'shim', 'cover', 'stud'}, ids));
            tc.verifyEqual(numel(unique(ids)), numel(ids));
            kg = [R.kg];
            known = kg(~isnan(kg));
            tc.verifyEqual(known, sort(known, 'descend'));
            tc.verifyFalse(any(diff(isnan(kg)) < 0));                       % those without a mass come last
            % no part of the plan is lost, and none counts twice
            P = gbd.cad.partPlan(res);
            all = P.parts(~strcmp({P.parts.kind}, 'equipment'));
            tc.verifyEqual(sum(known), sum([all.mass_kg] .* [all.qty]) + sum([P.layout.hardware.mass_kg]), 'RelTol', 1e-9);
            for r = R
                for f = {'name', 'material', 'why'}
                    for lang = {'_tr', '_en'}
                        tc.verifyNotEmpty(r.([f{1} lang{1}]), [r.id ' ' f{1} lang{1}]);
                    end
                end
                tc.verifyEqual(any(strcmp(r.kind, {'main', 'small', 'open'})), true, r.id);
                tc.verifyEqual(isnan(r.kg), strcmp(r.kind, 'open'), r.id);
                if ~isempty(r.grade)
                    tc.verifyNotEmpty(r.sources, r.id);
                end
            end
        end

        function testTheMassAnotherMaterialWouldSave(tc)
            res = chosen();
            R = gbd.mat.rows(res);
            c = R(strcmp({R.id}, 'carrier'));
            o = c.others(strcmp({c.others.grade}, '4340'));
            m = res.materials.carrier;
            tc.assertEqual(m.grade, 'TI64');
            steel = m.others(strcmp({m.others.grade}, '4340'));
            tc.verifyEqual(o.saves, m.kg - steel.kg, 'AbsTol', 1e-9);
            tc.verifyLessThan(o.saves, 0);
            known = [c.others.saves];
            known = known(~isnan(known));
            tc.verifyEqual(known, sort(known, 'descend'));
            % a small part keeps its shape: its mass goes with the density
            s = R(strcmp({R.id}, 'liner'));
            o = s.others(strcmp({s.others.grade}, 'M50'));
            tc.verifyEqual(o.kg / s.kg, gbd.mat.grade('M50').rho / gbd.mat.grade(s.grade).rho, 'RelTol', 1e-9);
        end

        function testThePageAndItsDetails(tc)
            ctx = StubContext();
            P = page(tc, ctx);
            tc.verifySubstring(P.Lead.Body, gbd.ui.str('matpage_none', 'tr'));
            tc.verifyNotEmpty(exportWhy(P));
            ctx.Result = chosen();
            designChanged(P);
            for lang = {'tr', 'en'}
                ctx.Lang = lang{1};
                relabel(P);
                tc.verifyEqual(count(P.Table.Body, 'data-click="row:'), numel(P.Rows));
                tc.verifySubstring(P.Lead.Body, gbd.ui.esc(gbd.ui.str('matpage_lead_auto', lang{1})));
                tc.verifyEqual(count(P.Table.Body, 'class="more"'), 0);
                press(P, 'row:carrier');
                tc.verifyEqual(P.Open, 'carrier');
                for key = {'head_decides', 'head_why', 'head_treatment', 'head_checks', 'head_else', 'head_sources', 'change'}
                    tc.verifySubstring(P.Table.Body, gbd.ui.esc(gbd.ui.str(['matpage_' key{1}], lang{1})));
                end
                tc.verifySubstring(P.Table.Body, 'TP-2911');
                tc.verifyEmpty(regexp([P.Lead.Body P.Table.Body], '%[sd]|NaN', 'once'));
                press(P, 'row:carrier');
                tc.verifyEmpty(P.Open);
                % every row opens
                for r = P.Rows
                    press(P, ['row:' r.id]);
                    tc.verifyEmpty(regexp(P.Table.Body, '%[sd]|NaN', 'once'), r.id);
                end
                press(P, ['row:' r.id]);
            end
            press(P, 'input:mat_carrier');
            tc.verifyEqual(ctx.GoneTo, 'mat_carrier');
            press(P, 'inputs');
            tc.verifyEqual(ctx.GoneTo, 'mat_gear');
            tc.verifyEmpty(ctx.Errors);
            ctx.Lang = 'tr';
            ctx.Stale = true;
            relabel(P);
            tc.verifySubstring(P.Lead.Body, gbd.ui.esc(gbd.ui.str('matpage_stale', 'tr')));
        end

        function testAPartWhoseSourceNamesNoAlloySaysSo(tc)
            % a titanium carrier flies, but its source does not name the alloy: the card says that, and not
            % that Ti-6Al-4V has flown; the same in the reason of the choice and on the card of the input
            U = gbd.mat.data('uses');
            U = U(U.proof_tr ~= "", :);
            tc.assertTrue(any(U.component == "carrier" & U.grade == "TI64"));
            tc.verifyTrue(all(U.status == "flown"));
            res = chosen();
            ctx = StubContext();
            ctx.Result = res;
            P = page(tc, ctx);
            for lang = {'tr', 'en'}
                ctx.Lang = lang{1};
                relabel(P);
                own = char(U.(['proof_' lang{1}])(U.component == "carrier" & U.grade == "TI64"));
                standard = gbd.ui.str('materials_proof_flown', lang{1});
                tc.verifySubstring(res.materials.carrier.(['reason_' lang{1}]), own);
                press(P, 'row:carrier');
                tc.verifyEqual(count(P.Table.Body, gbd.ui.esc(own)), 1);
                tc.verifyEqual(count(P.Table.Body, gbd.ui.esc(standard)), 0);
                press(P, 'row:gear');                                  % its source names the steel
                tc.verifyEqual(count(P.Table.Body, gbd.ui.esc(standard)), 1);
                press(P, 'row:gear');
                C = gbd.ui.choiceCards('mat_carrier');
                card = C.options(contains({C.options.value}, 'Ti-6Al-4V') | strcmp({C.options.value}, 'TI64'));
                tc.assertNumElements(card, 1);
                tc.verifySubstring(card.(['explain_' lang{1}]), own);
                tc.verifyFalse(contains(card.(['explain_' lang{1}]), standard));
            end
        end

        function testWhatTheUserChoseIsMarked(tc)
            res = chosen('mat_carrier', '4340');
            ctx = StubContext();
            ctx.Result = res;
            P = page(tc, ctx);
            tc.verifySubstring(P.Table.Body, gbd.ui.str('matpage_yours', 'tr'));
            tc.verifySubstring(P.Lead.Body, sprintf(gbd.ui.str('matpage_lead_some', 'tr'), '1'));
        end

        function testTheSteelOfTheBearingsHasItsOwnBox(tc)
            % catalogue steel: nothing is multiplied and no source is named
            res = chosen();
            B = gbd.mat.bearingSteel(res);
            tc.verifyEqual({B.input}, {'shaft_brg_steel', 'planet_steel'});
            tc.verifyEqual([B.roller B(1).ball], [1 1 1]);
            tc.verifyEqual({B.source}, {'', ''});
            % CEVM for the shafts and VIM-VAR for the planets: the factors the calculation takes
            res = chosen('shaft_brg_steel', 'cevm', 'planet_steel', 'vimvar');
            B = gbd.mat.bearingSteel(res);
            a = gbd.arch.steelFactors(res.params);
            tc.verifyEqual([B(1).roller B(1).ball B(2).roller], [a.roller a.ball a.planet]);
            tc.verifyGreaterThan(B(2).roller, 1);
            ctx = StubContext();
            ctx.Result = res;
            P = page(tc, ctx);
            for lang = {'tr', 'en'}
                ctx.Lang = lang{1};
                relabel(P);
                for b = B
                    tc.verifySubstring(P.Steel.Body, gbd.ui.esc(b.(['steel_' lang{1}])));
                    tc.verifySubstring(P.Steel.Body, gbd.ui.esc(b.(['text_' lang{1}])));
                end
                tc.verifySubstring(P.Steel.Body, 'NASA TM-87014');
                tc.verifyEmpty(regexp(P.Steel.Body, '%[sd]|NaN', 'once'));
            end
            press(P, 'input:planet_steel');
            tc.verifyEqual(ctx.GoneTo, 'planet_steel');
            % a factor of one's own is named as such; plain planet bearings have no steel of their own
            B = gbd.mat.bearingSteel(chosen('shaft_brg_steel', 'own', 'brg_steel_a', 2.5));
            tc.verifySubstring(B(1).text_tr, '2,5');
            tc.verifyEqual({gbd.mat.bearingSteel(plainCase('M1')).input}, {'shaft_brg_steel'});
        end

        function testTheReportNamesEveryPart(tc)
            res = chosen();
            [B, D] = gbd.report.pages.materials(res);
            R = gbd.mat.rows(res);
            for lang = {'tr', 'en'}
                html = gbd.report.doc.html(B, lang{1});
                for r = R
                    tc.verifySubstring(html, gbd.ui.esc(r.(['name_' lang{1}])), r.id);
                end
                tc.verifyEmpty(regexp(html, '%[sd]', 'once'));
            end
            arrayfun(@gbd.report.validateDataset, D);
            tc.verifyEqual({D.id}, {'design_material_inputs', 'design_materials', 'design_bearing_steel', 'design_material_checks', ...
                'design_carrier_fatigue', 'design_material_others'});
            % the fatigue check of the carrier, for the materials whose strength is known
            names = string(cellfun(@(c) c{1}, D(5).T{:, 1}, 'UniformOutput', false));
            tc.verifyTrue(all(ismember([string(gbd.mat.grade('4340').name_tr), "Ti-6Al-4V"], names)));
            tc.verifyFalse(any(names == string(gbd.mat.grade('4130').name_tr)));
        end
    end
end

function res = chosen(varargin)
% The study as it is drawn, with the materials the app would choose for it: chosen() leaves every material to
% the app, chosen('mat_carrier', '4340') gives one.
res = designCase('M1');
for p = gbd.mat.inputs()
    res.params.(p.id) = 'auto';
end
for k = 1:2:numel(varargin)
    res.params.(varargin{k}) = varargin{k + 1};
end
persistent seen
if isempty(seen)
    seen = gbd.mat.review(res);
end
[res.params.mat_seen, res.R.sized.materials] = deal(seen);
res.materials = gbd.mat.choose(res.params);
end

function P = page(tc, ctx)
fig = uifigure('Visible', 'off', 'Position', [40 40 1100 760]);
tc.addTeardown(@() delete(fig));
P = gbd.tools.design.MaterialsPage(uipanel(fig, 'Position', [0 0 1100 760], 'BorderType', 'none'), ctx);
end

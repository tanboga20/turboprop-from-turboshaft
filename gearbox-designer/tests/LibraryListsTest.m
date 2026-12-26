classdef LibraryListsTest < matlab.unittest.TestCase
%LIBRARYLISTSTEST The lists the engines and propellers are chosen from.
%   Their classes (gbd.lib.classes), whether a propeller can take an engine and why not
%   (gbd.lib.propellerFit), what is published of the real gearbox of an engine
%   (gbd.lib.realGearbox), the lines and the sentences of the lists (gbd.ui.libraryItems,
%   gbd.ui.libraryNote), and the lists on the page of the engine.

    properties (TestParameter)
        lang = {'tr', 'en'}
    end

    methods (Test)
        function testClassesTakeEveryEntry(tc)
            [E, P] = deal(gbd.lib.engines(), gbd.lib.propellers());
            [C, k] = gbd.lib.classes('power', [0.1, 500, 500.1, 2000, 9000, NaN]);
            tc.verifyEqual(C.class(k)', ["small" "small" "medium" "large" "very_large" "unknown"]);
            [C, k] = gbd.lib.classes('blades', [2 3 4 5 6 8 NaN]);
            tc.verifyEqual(C.class(k)', ["few" "few" "four" "five" "many" "many" "unknown"]);
            [~, k] = gbd.lib.classes('material', P.blade_material);
            tc.verifySize(k, [height(P), 1]);
            [C, k] = gbd.lib.classes('turbine', E.turbine);
            tc.verifyFalse(any(C.class(k) == "unknown"), 'an engine without its turbine');
            tc.verifyError(@() gbd.lib.classes('material', "wood"), 'gbd:lib:unknown');
            tc.verifyError(@() gbd.lib.classes('colour'), 'gbd:lib:unknown');
        end

        function testPropellersAreEnoughAndPublished(tc)
            % 2 to 8 blades, 1.5 to 5.3 m, three materials; every number with its document
            P = gbd.lib.propellers();
            tc.verifyGreaterThanOrEqual(height(P), 20);
            tc.verifyEqual([min(P.blades), max(P.blades)], [2 8]);
            tc.verifyEqual(setdiff(["aluminium" "composite" "steel"], P.blade_material), strings(1, 0));
            tc.verifyTrue(all(strlength(P.source) > 0 & strlength(P.source_en) > 0));
            rated = ~isnan(P.P_TO_kW);
            tc.verifyTrue(all(~isnan(P.n_max_rpm(rated)) & strlength(P.source_url(rated)) > 0));
            tc.verifyTrue(all(P.P_MC_kW(rated) <= P.P_TO_kW(rated) | isnan(P.P_MC_kW(rated))));
            tc.verifyTrue(all(isnan(P.D_min_m) | P.D_min_m <= P.D_m));
        end

        function testWhyAPropellerDoesNotFit(tc)
            P = gbd.lib.propellers();
            of = @(id, varargin) gbd.lib.propellerFit(P(P.id == id, :), need(varargin{:}));
            F = of("avia_v510", 600, 600, 2080, 'any');
            tc.verifyEqual(F.state, "fits");
            F = of("avia_v510", 895, 761, 1700, 'any');
            tc.verifyEqual([F.state, F.code], ["no" "power"]);
            tc.verifyEqual([F.asked, F.allowed], [895 635]);
            F = of("hc_b5mp3_m10876", 1100, 1050, 1700, 'any');
            tc.verifyEqual([F.state, F.code], ["no" "continuous"]);
            F = of("avia_v510", 600, 600, 2200, 'any');
            tc.verifyEqual([F.state, F.code], ["no" "speed"]);
            F = of("avia_v510", 600, 600, 2080, 'ccw');
            tc.verifyEqual([F.state, F.code], ["no" "rotation"]);
            % the propeller of the Dart is made for the other direction only
            F = of("dowty_r193", 1394, 1368, 1395, 'cw');
            tc.verifyEqual([F.state, F.code], ["no" "rotation"]);
            F = of("dowty_r193", 1394, 1368, 1395, 'ccw');
            tc.verifyEqual(F.state, "fits");
            % the same power slower: the torque is above that of the rating
            F = of("avia_v510", 600, 600, 1700, 'any');
            tc.verifyEqual([F.state, F.code], ["ask" "torque"]);
            tc.verifyEqual(F.asked / F.allowed, 600 / 1700 / (635 / 2080), 'RelTol', 1e-12);
            F = of("study_pc12", 895, 761, 1700, 'any');
            tc.verifyEqual([F.state, F.code], ["ask" "unknown"]);
            % nothing is compared with what is not known yet
            F = of("avia_v510", 600, 600, NaN, '');
            tc.verifyEqual(F.state, "fits");
            F = gbd.lib.propellerFit(P, need(NaN, NaN, NaN, ''));
            tc.verifyTrue(all(F.state == "open"));
        end

        function testWhatIsPublishedOfTheRealGearbox(tc)
            R = gbd.lib.realGearbox('pt6a_1971');
            tc.verifyEqual(R.class, 'stages');
            tc.verifyTrue(R.teeth);
            tc.verifyTrue(isnan(R.mass_kg));                % only a range worked out from a sister type
            R = gbd.lib.realGearbox('t56_a1');
            tc.verifyEqual({R.class, R.mass_kind}, {'stages', 'family'});
            tc.verifyEqual(R.mass_kg, 254.92, 'AbsTol', 0.01);
            R = gbd.lib.realGearbox('ct7_9');
            tc.verifyEqual({R.class, R.mass_kind}, {'some', 'bound'});
            tc.verifyEqual(R.mass_kg, 170.5);
            tc.verifyFalse(isnan(R.ratio));
            % a turboshaft has no propeller gearbox, and a design study is none
            R = gbd.lib.realGearbox('study_t700');
            tc.verifyEqual(R.class, 'conversion');
            tc.verifyTrue(isnan(R.mass_kg) && isnan(R.ratio));
        end

        function testATurboshaftIsAnExampleOfAConversion(tc, lang)
            % it stands last in every order, under a heading of its own, and beside it the
            % turboprop of the same family, from the stored results of both
            E = gbd.lib.engines();
            R = gbd.lib.classes('real');
            title = R.(lang)(R.class == "conversion");
            for by = {'real', 'power', 'turbine'}
                [items, ids] = gbd.ui.libraryItems('engine', E, lang, by{1});
                at = find(items == title);
                tc.assertNumElements(at, 1);
                tc.verifyEqual(sort(string(ids(at + 1:end)))', sort(E.id(E.type == "turboshaft")));
                tc.verifyFalse(any(string(ids(1:at)) == "study_t700"));
            end
            tc.verifyFalse(any(gbd.lib.gearboxes().example == "study_t700"), 'not compared on the page Validation');
            C = gbd.lib.conversion('study_t700');
            tc.verifyEqual(C.relative, 'ct7_9');
            tc.verifyEqual(C.kg_per_kNm, 1000 * C.mass_kg ./ C.torque_Nm, 'RelTol', 1e-12);
            tc.verifyTrue(all(C.kg_per_kNm > 5 & C.kg_per_kNm < 25));
            [~, L] = gbd.fea.library('ct7_9');
            tc.verifyEqual(C.mass_kg(2), L([L.chosen]).mass);
            s = gbd.ui.libraryNote('engine', 'study_t700', lang, E);
            verifyText(tc, s, 'study_t700');
            verifySays(tc, s, string(arrayfun(@(x) gbd.ui.fmt(x, lang, 'Decimals', 1), C.kg_per_kNm, 'UniformOutput', false)));
            tc.verifyEmpty(gbd.lib.conversion('pt6a_1971'));
        end

        function testANewProjectStartsWithoutAnEngine(tc)
            % the first line after the prompt is the way to an engine of one's own, then
            % come the engines whose real gearbox is published best
            app = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@() delete(app));
            h = app.Fields.engine_id;
            tc.verifyEqual(h.Value, '');
            tc.verifyEqual(h.ItemsData(1:3), {'', 'custom', '#1'});
            C = gbd.lib.classes('real');
            tc.verifyEqual(h.Items{3}, char(C.tr(1)));
            tc.verifyEqual(app.ExampleDropDown.Items{2}, char(C.tr(1)));
        end

        function testNoEngineIsTwiceInTheTables(tc)
            % the figures of a gearbox compared in detail stand in gearboxes.csv only
            T = gbd.lib.readLibrary(fullfile(fileparts(which('gbd_setup')), 'data', 'real_gearboxes.csv'), {'ratio', 'mass_kg'});
            tc.verifyEmpty(intersect(T.engine, gbd.lib.gearboxes().example));
            tc.verifyTrue(all(ismember(T.engine, gbd.lib.engines().id)));
            tc.verifyEqual(numel(unique(T.engine)), height(T));
            % the published ratio is that of the two speeds of the example, and where it is all
            % that is published the note says that it proves nothing
            [E, X] = deal(gbd.lib.engines(), gbd.lib.examples());
            for k = 1:height(T)
                n = X.typed{X.example == T.engine(k) & X.param == "n_prop_rpm"};
                tc.verifyEqual(T.ratio(k), E.n_out_rpm(E.id == T.engine(k)) / n, 'RelTol', 1e-3, T.engine(k));
                tc.verifyEqual(gbd.lib.realGearbox(T.engine(k)).class, 'some', T.engine(k));
                rest = fillmissing([string(T.planets(k)), string(T.arrangement_tr(k))], 'constant', "");
                note = gbd.ui.libraryNote('engine', char(T.engine(k)), 'en', E);
                tc.verifyEqual(contains(note, sprintf(gbd.ui.str('library_real_ratio_only', 'en'), ...
                    gbd.ui.fmt(T.ratio(k), 'en', 'Significant', 4))), isnan(T.mass_kg(k)) && all(rest == ""), T.engine(k));
            end
        end

        function testLinesOfAList(tc, lang)
            [E, P] = deal(gbd.lib.engines(), gbd.lib.propellers());
            for by = {'power', 'turbine', 'real'}
                [items, ids, heads] = gbd.ui.libraryItems('engine', E, lang, by{1});
                verifyList(tc, items, ids, heads, E.id);
            end
            for by = {'power', 'blades', 'material'}
                [items, ids, heads] = gbd.ui.libraryItems('propeller', P, lang, by{1}, need(NaN, NaN, NaN, ''));
                verifyList(tc, items, ids, heads, P.id);
                [items, ids, heads] = gbd.ui.libraryItems('propeller', P, lang, by{1}, need(895, 761, 1700, 'any'));
                verifyList(tc, items, ids, heads, P.id);
                % the fitting ones first, the others under the last two headings with the reason
                F = gbd.lib.propellerFit(P, need(895, 761, 1700, 'any'));
                [~, at] = ismember(cellstr(P.id), ids);
                tc.verifyLessThan(max(at(F.state == "fits")), min(at(F.state == "ask")));
                tc.verifyLessThan(max(at(F.state == "ask")), min(at(F.state == "no")));
                tc.verifyTrue(contains(items{at(P.id == "avia_v510")}, '635'));
            end
        end

        function testSentencesUnderAList(tc, lang)
            [E, P] = deal(gbd.lib.engines(), gbd.lib.propellers());
            for id = [cellstr(E.id)', {'', 'custom'}]
                s = gbd.ui.libraryNote('engine', id{1}, lang, E);
                verifyText(tc, s, id{1});
                tc.verifyFalse(contains(lower(s), {'doğrulan', 'validated', 'verified'}), id{1});
            end
            verifySays(tc, gbd.ui.libraryNote('engine', 'ct7_9', lang, E), ["170" "15"]);
            for id = [cellstr(P.id)', {'', 'custom'}]
                for q = [need(895, 761, 1700, 'any'), need(NaN, NaN, NaN, '')]
                    verifyText(tc, gbd.ui.libraryNote('propeller', id{1}, lang, P, q), id{1});
                end
            end
            verifySays(tc, gbd.ui.libraryNote('propeller', 'avia_v510', lang, P, need(895, 761, 1700, 'any')), ["635" "895"]);
        end

        function testListsOfThePage(tc)
            app = GearboxDesigner('Visible', 'off');
            close = onCleanup(@() delete(app));
            for h = [app.Fields.engine_id, app.PropellerDropDown]
                tc.verifyEqual(h.ItemsData(1:2), {'', 'custom'}, 'the own entry stands first');
            end
            choose(app.ExampleDropDown, 'ct7_9');
            tc.verifyEqual(app.PropellerDropDown.Value, 'dowty_r389');
            % a heading is no choice
            for h = [app.Fields.engine_id, app.PropellerDropDown, app.ExampleDropDown, app.LoadExampleDropDown]
                was = h.Value;
                choose(h, '#1');
                tc.verifyEqual(h.Value, was);
            end
            tc.verifyEqual(app.Fields.engine_id.Value, 'ct7_9');
            % the engine of 1,305 kW leaves the small propellers in the list, under the last heading
            at = @(id) find(strcmp(app.PropellerDropDown.ItemsData, id));
            tc.verifyLessThan(at('dowty_r389'), at('mt_mtv21'));
            choose(app.PropellerDropDown, 'dowty_r408');
            tc.verifyEqual(app.Fields.D_prop_m.Value, '4,115');
            choose(app.PropellerDropDown, 'custom');
            tc.verifyEqual(app.PropellerDropDown.Value, 'custom');
            tc.verifyEqual(app.Fields.D_prop_m.Value, '4,115', 'the user changes the values himself');
            % sorted by another property, and in the other language, the choices stay
            P = toolPage(app, 'design.engine');
            for by = P.LibraryBy.engine.ItemsData
                choose(P.LibraryBy.engine, by{1});
                tc.verifyEqual(app.Fields.engine_id.Value, 'ct7_9');
            end
            setLanguage(app, 'en');
            tc.verifyEqual(app.Fields.engine_id.Value, 'ct7_9');
            tc.verifyEqual(app.PropellerDropDown.Value, 'custom');
            tc.verifyEqual(app.Fields.engine_id.Items{2}, gbd.ui.str('choice_engine_id_custom', 'en'));
            tc.verifyTrue(contains(P.LibraryNotes.engine.Text, '170.5'));
        end
    end
end

function q = need(P_TO, P_MC, n, rotation)
q = struct('P_TO_kW', P_TO, 'P_MC_kW', P_MC, 'n_prop_rpm', n, 'prop_rotation', rotation);
end

function choose(h, value)
h.Value = value;
h.ValueChangedFcn(h, []);
end

function verifyList(tc, items, ids, heads, want)
% Every entry once, a heading before the first one and none without entries.
tc.verifyEqual(numel(items), numel(ids));
tc.verifyEqual(find(startsWith(ids, '#')), heads);
tc.verifyEqual(sort(string(ids(~startsWith(ids, '#')))), sort(reshape(want, 1, [])));
tc.verifyEqual(heads(1), 1);
tc.verifyTrue(all(diff([heads, numel(ids) + 1]) > 1));
for k = 1:numel(items)
    verifyText(tc, items{k}, ids{k});
end
end

function verifyText(tc, s, what)
tc.verifyNotEmpty(strtrim(s), what);
tc.verifyFalse(contains(s, {'%s', 'NaN', '_', 'missing'}), sprintf('%s: %s', what, s));
end

function verifySays(tc, s, words)
for w = words
    tc.verifyTrue(contains(s, w), sprintf('%s not in: %s', w, s));
end
end

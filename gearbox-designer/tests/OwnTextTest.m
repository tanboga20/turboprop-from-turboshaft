classdef OwnTextTest < matlab.unittest.TestCase
%OWNTEXTTEST What a design says of the data of its own engine: where each value comes from, what
%   is not known and which checks stay open for it.
%   The class setup runs the three library engines beside the T700 study as their examples
%   stand and a small engine a student enters with the required inputs only. No text of
%   them speaks of the study's values; missing data is named in the notice, the warnings,
%   the report, the workbook and the script, and its check is never shown as passed.

    properties
        Res = struct()      % the result of each engine
    end

    properties (Constant)
        ENGINES = {'pt6a_1971', 't56_a1', 'ct7_9', 'custom'}
    end

    methods (TestClassSetup)
        function runTheEngines(tc)
            for id = tc.ENGINES
                tc.Res.(id{1}) = gbd.run(inputsOf(id{1}));
            end
        end
    end

    methods (Test)
        function testEveryEngineGivesADesign(tc)
            for id = tc.ENGINES
                res = tc.Res.(id{1});
                tc.assertTrue(res.ok, [id{1} ': ' res.message_en]);
                tc.verifyGreaterThan(res.R.best.mass.total, 0, id{1});
            end
        end

        function testNoStudyWordsInAnotherDesign(tc)
            % neither the study nor one of its requirements in the trace, the notice, the
            % warnings, the mass or the report of another engine's design
            words = ['T700|önceki çalışma|previous study|earlier study|rgb_inputs|genel: |' ...
                '(?<![A-Za-z0-9-])(A|LD|SYS|STR|DYN)-\d\d'];
            % the glossary at the end of a report explains words, the CT7 as a version of the
            % T700 among them, and may explain that engine itself: no value of the design stands there
            root = fileparts(fileparts(mfilename('fullpath')));
            terms = gbd.lib.readLibrary(fullfile(root, 'data', 'terms.csv'), {});
            for id = tc.ENGINES
                res = tc.Res.(id{1});
                for lang = {'tr', 'en'}
                    L = lang{1};
                    where = [id{1} ' ' L];
                    text = readable(res, L);
                    M = gbd.report.massText(res, L);
                    file = gbd.report.writeHtml(res, folderOf(tc, where), L);
                    page = regexprep(readUtf8(file), '<dt>[^<]*(?=<small>)', '');            % the words explained
                    html = regexprep(regexprep(page, '<(style|script)[^>]*>.*?</\1>', ' '), '<[^>]*>', newline);
                    % the list of the known gearboxes names the study's, the basis of a label
                    % the engines of the validation, and the account of the mass tells the
                    % example's difference and that its factor is not used
                    account = strsplit(M.note, newline);
                    example = account(startsWith(account, extractBefore(gbd.ui.str('mass_note_own', L), '%')));
                    tc.verifyNumElements(example, 1, where);
                    M.note = strrep(M.note, example{1}, '');
                    for known = [M.anchors, example, {gbd.arch.label(res.arch).(['basis_' L])}]
                        html = strrep(html, esc(gbd.ui.prose(known{1}, 'plain')), '');
                    end
                    meant = cellstr(rmmissing(terms.(['explain_' L])));
                    for known = reshape(meant(~cellfun(@isempty, regexp(meant, words, 'once'))), 1, [])
                        html = strrep(html, esc(known{1}), '');
                    end
                    for t = {text, strjoin([M.row, {M.short, M.note}], newline), html}
                        lines = strsplit(t{1}, newline);
                        hit = lines(~cellfun(@isempty, regexp(lines, words, 'once')));
                        hit = hit(~contains(hit, char(gbd.arch.label(res.arch).(['basis_' L]))));
                        tc.verifyEmpty(hit, [where ': ' strjoin(unique(hit), ' | ')]);
                    end
                end
            end
        end

        function testSourcesOfTheTraceAreTheEnginesOwn(tc)
            % an input that is given is cited as the input; one that is not by what stands in
            % for it; a general choice of the app by what it is
            res = tc.Res.ct7_9;
            e = entryOf(res.trace, 'layout.shafts').inputs;
            source = @(name, L) gbd.report.sourceText(e.source{strcmp(e.name, name)}, L);
            tc.verifySubstring(source('M_1P', 'en'), 'the larger of two methods');
            tc.verifySubstring(source('F_thrust', 'en'), 'ideal propeller');
            tc.verifySubstring(source('a_p', 'tr'), 'tasarımın kendi rulmanlarından');
            tc.verifyEqual(source('K_f', 'tr'), gbd.lib.generalChoice('Kf').text_tr);
            tc.verifyEqual(source('K_f', 'en'), gbd.lib.generalChoice('Kf').text_en);
            e = entryOf(res.trace, 'layout.bearings').inputs;
            tc.verifyEqual(e.source{strcmp(e.name, 'k_os')}, 'parametre: n_over_pct');
            e = entryOf(tc.Res.custom.trace, 'layout.bearings').inputs;
            tc.verifySubstring(gbd.report.sourceText(e.source{strcmp(e.name, 'k_os')}, 'en'), 'not known');
            % the study takes the same general choice of the app
            e = entryOf(designCase('M1').trace, 'layout.shafts').inputs;
            tc.verifyEqual(e.source{strcmp(e.name, 'K_f')}, 'genel: Kf');
        end

        function testMissingDataIsNeverAPass(tc)
            % a check whose data is missing is open: neither passed nor failed, with the
            % reason, in the trace, its guide, the report and the workbook
            want = {
                'pt6a_1971', {'n_crit,prop'}, {'n_f,prop', 'DN_', 'n_y,prop'}
                't56_a1', {'n_crit,prop'}, {'n_f,prop', 'DN_', 'n_crit,in'}
                'ct7_9', {'n_crit,prop'}, {'n_f,prop', 'DN_', 'n_crit,in'}
                'custom', {'n_f,prop', 'n_crit,prop', 'n_crit,in', 'DN_'}, {'n_y,prop', 'S_H'}};
            for k = 1:size(want, 1)
                res = tc.Res.(want{k, 1});
                C = arrayfun(@(e) reshape(e.checks, 1, []), res.trace, 'UniformOutput', false);
                C = [C{:}];
                [states, why] = gbd.trace.checkStates(C);
                for q = want{k, 2}
                    j = find(startsWith({C.quantity}, q{1}));
                    tc.assertNotEmpty(j, [want{k, 1} ' ' q{1}]);
                    tc.verifyTrue(all(strcmp(states(j), 'not_evaluated')), [want{k, 1} ' ' q{1}]);
                    tc.verifyFalse(any(strcmp(cellfun(@(w) w{2}, why(j), 'UniformOutput', false), ...
                        gbd.ui.str('value_reason_unbounded', 'en'))), [want{k, 1} ' ' q{1}]);
                    tc.verifyTrue(all(isfinite([C(j).value])), [want{k, 1} ' ' q{1}]);
                end
                for q = want{k, 3}
                    j = find(startsWith({C.quantity}, q{1}));
                    if ~isempty(j)
                        tc.verifyTrue(all(strcmp(states(j), 'pass')), [want{k, 1} ' ' q{1}]);
                    end
                end
            end
            res = tc.Res.custom;
            e = entryOf(res.trace, 'layout.shafts');
            tc.verifySubstring(strjoin(e.guide_en.meaning, newline), 'not evaluated');
            html = gbd.report.entryHtml(e, 1, 'en', '');
            tc.verifySubstring(html, esc(gbd.ui.str('owndata_open_n_f', 'en')));
            tc.verifyFalse(contains(html, '−∞') || contains(html, '-∞'));
            % the summary names the shaft safety among those that were evaluated
            [~, rows] = gbd.report.summaryText(res, 'en');
            line = rows{strcmp(rows(:, 1), gbd.ui.str('sum_shaft_safety', 'en')), 2};
            tc.verifyFalse(contains(line, gbd.ui.str('sum_shaft_prop', 'en')) && contains(line, 'n_f'), line);
        end

        function testMissingDataIsNamedEverywhere(tc)
            % the notice of the card and the report, the warnings, the workbook and the script
            for lang = {'tr', 'en'}
                L = lang{1};
                T = gbd.ui.str(L);
                res = tc.Res.custom;
                [short, full] = gbd.lib.dataNotice(res, L);
                for id = {'n_over_pct', 'n_cont_pct', 'M_1P_Nm', 'prop_cg_mm'}
                    tc.verifySubstring(short, T.(['owndata_name_' id{1}]), [L ' ' id{1}]);
                    tc.verifySubstring(full, T.(['owndata_lack_' id{1}]), [L ' ' id{1}]);
                end
                tc.verifySubstring(full, T.owndata_lack_continuous, L);
                W = gbd.report.designWarnings(res);
                w = W(strcmp({W.code}, 'own_data'));
                tc.assertNumElements(w, 1, L);
                tc.verifyEqual(w.(['msg_' L]), full, L);
                html = readUtf8(gbd.report.writeHtml(res, folderOf(tc, ['named ' L]), L));
                tc.verifySubstring(html, esc(short), L);
                file = gbd.report.writeWorkbook(fullfile(folderOf(tc, ['book ' L]), 'x.xlsx'), res, [], L);
                cells = {};
                for sheet = reshape(sheetnames(file), 1, [])
                    C = readcell(file, 'Sheet', sheet);
                    cells = [cells, reshape(C(cellfun(@ischar, C)), 1, [])]; %#ok<AGROW>
                end
                tc.verifyTrue(any(contains(cells, T.owndata_open_n_f)), L);
            end
            script = fullfile(folderOf(tc, 'script'), 'own.m');
            gbd.report.writeScript(tc.Res.custom, script);
            text = readUtf8(script);
            tc.verifyMatches(text, 'S\.mission_mode\s*= ''continuous''');
            tc.verifyMatches(text, 'S\.onep_mode\s*= ''left_out''');
        end

        function testPublishedValuesAreListedWithTheirKind(tc)
            [short, full] = gbd.lib.dataNotice(tc.Res.t56_a1, 'en');
            tc.verifySubstring(short, gbd.ui.str('owndata_group_family', 'en'));
            tc.verifySubstring(full, 'short-time speed limit (115.77 %)');
            tc.verifySubstring(full, '1P moment (5,875 N·m)');
            tc.verifyFalse(contains(full, gbd.ui.str('owndata_lack_M_1P_Nm', 'en')));
            [~, full] = gbd.lib.dataNotice(tc.Res.pt6a_1971, 'tr');
            tc.verifySubstring(full, 'kısa süreli devir sınırı (%110)');
        end

        function testInstalledMassFactorOnlyForTheStudy(tc)
            % the factor of the installed mass comes from the study's own detailed design: no
            % other engine takes it; its estimate is the band of the published relations
            for id = tc.ENGINES
                E = gbd.arch.massEstimate(tc.Res.(id{1}));
                tc.verifyTrue(isnan(E.k) && isnan(E.installed), id{1});
                tc.verifyFalse(any(E.calibrating), id{1});
                on = [E.methods.in_range];
                M = gbd.report.massText(tc.Res.(id{1}), 'en');
                if any(on)
                    tc.verifyEqual([E.lo, E.hi], [min([E.methods(on).value]), max([E.methods(on).value])], id{1});
                    tc.verifySubstring(M.row{2}, 'published relations', id{1});
                else
                    tc.verifyTrue(isnan(E.lo) && isnan(E.hi), id{1});
                    tc.verifyEqual(M.row{2}, 'no estimate (no relation fits)', id{1});
                end
            end
        end

        function testThePt6aRestsOnItsAssumption(tc)
            % with the oil outlet limit of general machinery in place of the example's 120 °C
            % the PT6A gives no design, and the message names that limit, not the pressure
            % most sets come nearest to; the design there is says that it needs the 120 °C
            reg = inputsOf('pt6a_1971');
            reg.set('T_oil_out_C', 100);
            res = gbd.run(reg);
            tc.verifyFalse(res.ok);
            for L = {'message', 'tr'; 'message_en', 'en'}'
                name = gbd.params.definitions();
                label = @(id) name(strcmp({name.id}, id)).(['label_' L{2}]);
                tc.verifySubstring(res.(L{1}), sprintf(gbd.ui.str('cause_only_not', L{2}), label('p_plain_MPa')));
                tc.verifySubstring(res.(L{1}), sprintf(gbd.ui.str('cause_only_raise', L{2}), label('T_oil_out_C')));
            end
            W = gbd.report.designWarnings(tc.Res.pt6a_1971);
            tc.verifyTrue(any(strcmp({W.code}, 'plain_temperature')));
        end

        function testTheTorqueLimitSizesTheGearbox(tc)
            % 10 % more take-off power leaves the T56 and the CT7-9 as they are, as their
            % torque limit is above the take-off torque: the warnings say so with the power
            % up to which it holds. The small engine has no limit and says nothing
            for id = {'t56_a1', 'ct7_9'}
                res = tc.Res.(id{1});
                W = gbd.report.designWarnings(res);
                w = W(strcmp({W.code}, 'torque_limit'));
                tc.assertNumElements(w, 1, id{1});
                S = res.params;
                top = S.T_lim_Nm * S.omega_out_rads / 1000;
                tc.verifyGreaterThan(top, 1.1 * S.P_TO_kW, id{1});
                tc.verifySubstring(w.msg_en, [gbd.ui.fmt(top, 'en', 'Significant', 4, 'Round', 'down') ' kW'], id{1});
            end
            reg = inputsOf('ct7_9');
            reg.set('P_TO_kW', 1.1 * reg.value('P_TO_kW'));
            res = gbd.run(reg);
            tc.verifyEqual(res.R.best.mass, tc.Res.ct7_9.R.best.mass);
            W = gbd.report.designWarnings(tc.Res.custom);
            tc.verifyFalse(any(strcmp({W.code}, 'torque_limit')));
        end

        function testEstimatesAreShownWithTheirRange(tc)
            % the notice of an engine whose propeller data is not published gives each estimate
            % with its smallest and largest value and says where the real one is entered; the
            % T56, whose data is published, has no such sentence
            res = tc.Res.ct7_9;
            [J, range] = gbd.phys.propInertia(res.params.prop_mass_kg, res.params.D_prop_m);
            tc.verifyEqual(res.params.prop_Ip_use, J);
            [M, steps] = gbd.arch.onePOf(res.params);
            tc.verifyEqual(res.params.M_1P_use_Nm, M);
            for lang = {'tr', 'en'}
                L = lang{1};
                T = gbd.ui.str(L);
                f = @(x) gbd.ui.fmt(x, L, 'Significant', 3);
                [~, full] = gbd.lib.dataNotice(res, L);
                tc.verifySubstring(full, sprintf(T.owndata_estimate_prop_Ip_kgm2, f(range(1)), ...
                    gbd.ui.withUnit(f(range(2)), 'kg·m²', L)), L);
                tc.verifySubstring(full, sprintf(T.owndata_estimate_M_1P_Nm, f(steps.range_Nm(1)), ...
                    gbd.ui.withUnit(f(steps.range_Nm(2)), 'N·m', L)), L);
                [~, full] = gbd.lib.dataNotice(tc.Res.t56_a1, L);
                for id = {'owndata_estimate_prop_Ip_kgm2', 'owndata_estimate_M_1P_Nm'}
                    tc.verifyFalse(contains(full, extractBefore(T.(id{1}), '%s')), [L ' ' id{1}]);
                end
            end
        end

        function testShaftOfTheT56IsSizedByItsDesignMoment(tc)
            % the trace shows the published moment as an input with its source and in the
            % formula of the fatigue moment, which it is; the bearings keep the 1P moment
            res = tc.Res.t56_a1;
            e = entryOf(res.trace, 'layout.shafts');
            tc.verifyEqual(e.inputs.value{strcmp(e.inputs.name, 'M_shaft')}, 11298);
            tc.verifyEqual(e.outputs.value{strcmp(e.outputs.name, 'M_alt,prop')}, 11298);
            tc.verifyEqual(e.inputs.source{strcmp(e.inputs.name, 'M_shaft')}, 'parametre: M_shaft_Nm');
            tc.verifySubstring(e.formula_tex, 'M_{alt,prop} = \max\left(M_{1P} + \frac{m_p g\,a_p}{1000},\ M_{shaft}\right)');
            tc.verifyEqual(e.inputs.value{strcmp(e.inputs.name, 'M_1P')}, 5875);
            tc.verifyEqual(res.R.in.M_1P, 5875);
            e = entryOf(tc.Res.ct7_9.trace, 'layout.shafts');
            tc.verifyFalse(any(strcmp(e.inputs.name, 'M_shaft')));
        end

        function testAllowedOneP(tc)
            % the 1P moment a shaft of 75 mm still stands with the study's loads: by hand
            % 2634 N·m; with it the shaft check gives exactly the least fatigue safety. The
            % shaft of the design without a 1P moment gives its own in the trace
            in = exampleInputs();
            in.M_1P = 0;
            [M_alt, M_lim] = gbd.arch.layout.propMoments(in);
            T = 5027.42;
            sh = shaft_check(75, in.shaft_bore * 75, T, M_alt, 20000, in.K_over * T, M_lim, 20000, in);
            a = gbd.arch.layout.shaftAllowance(struct('sh', sh, 'M_alt', M_alt), in);
            tc.verifyEqual(a.M_1P_max, 2634, 'AbsTol', 1);
            again = shaft_check(75, in.shaft_bore * 75, T, M_alt + a.M_1P_max, 20000, in.K_over * T, M_lim, 20000, in);
            tc.verifyEqual(again.n_f, in.nf_min, 'RelTol', 1e-9);
            for id = {'ct7_9', 'pt6a_1971', 'custom'}
                res = tc.Res.(id{1});
                e = entryOf(res.trace, 'layout.shafts');
                a = gbd.arch.layout.shaftAllowance(res.R.best.prop, res.R.in);
                own = strcmp(e.outputs.name, 'M_1P,max');
                tc.verifyEqual(any(own), strcmp(id{1}, 'custom'), id{1});       % left out only there
                if any(own)
                    tc.verifyEqual(e.outputs.value{own}, a.M_1P_max, id{1});
                    tc.verifyGreaterThan(a.M_1P_max, 0, id{1});
                end
                % the centre of gravity as far off as allowed: exactly the margin left
                in = res.R.in;
                p = res.R.best.prop;
                n = critical_speed('overhung', p.sh.d_o, p.sh.d_i, in.prop_span, in.m_prop, ...
                    in.prop_overhang + a.cg_max_mm, in);
                tc.verifyEqual(n, in.ncr_margin * in.n_cont_max * in.n_prop, 'RelTol', 1e-3, id{1});
            end
        end

        function testOriginSurvivesTheScript(tc)
            % the written script gives the same design as the button does: every mass, material, bearing,
            % seat and liner, and with the same data left out
            for id = {'custom', 'study_t700'}
                res = gbd.size.settle(gbd.run(inputsOf(id{1})));
                script = fullfile(folderOf(tc, ['again_' id{1}]), 'own_design.m');
                gbd.report.writeScript(res, script);
                again = resultOf(script);
                tc.verifyEqual(again.R.best.mass, res.R.best.mass, id{1});
                tc.verifyEqual(again.R.in, res.R.in, id{1});            % and the same data left out
                tc.verifyEqual(partsOf(again), partsOf(res), id{1});
                tc.verifyEqual(again.R.sized.running, res.R.sized.running, id{1});
            end
        end
    end
end

% ---------------------------------------------------------------- helpers

function reg = inputsOf(id)
% The example of an engine, or a student's own small engine: the required inputs and the
% two choices for the data that is missing.
reg = gbd.params.Registry();
if ~strcmp(id, 'custom')
    gbd.lib.applyExample(reg, id);
    return
end
own = {'engine_id', 'custom'; 'P_TO_kW', 700; 'P_MC_kW', 600; 'n_out_rpm', 20000; 'n_prop_rpm', 1700; ...
    'D_prop_m', 2.4; 'M_tip_max', 0.85; 'V_cruise_kmh', 400; 'h_cruise_m', 5000; 'MTOW_kg', 4000; ...
    'axis_layout', 'offset'; 'prop_config', 'tractor'; 'prop_mass_kg', 60; 'prop_blades', 4; ...
    'L10_req_h', 8000; 'gear_steel', 'carb_1500'; 'architecture', 'M1'; 'mission_mode', 'continuous'; ...
    'onep_mode', 'left_out'};
for k = 1:size(own, 1)
    reg.set(own{k, :});
end
end

function s = readable(res, L)
% Every text of the trace, the notice and the warnings of res in the language L.
steps = {res.trace.id};
s = {};
for k = 1:numel(res.trace)
    e = res.trace(k);
    g = e.(['guide_' L]);
    for f = reshape(fieldnames(g), 1, [])
        s = [s, cellfun(@(x) gbd.report.sourceText(x, L, steps), g.(f{1}), 'UniformOutput', false)]; %#ok<AGROW>
    end
    s{end + 1} = gbd.report.sourceText(e.(['note_' L]), L, steps); %#ok<AGROW>
    s{end + 1} = gbd.report.sourceText(e.(['reference_' L]), L, steps); %#ok<AGROW>
    s = [s, cellfun(@(x) gbd.report.sourceText(x, L, steps), reshape(cellstr(string(e.inputs.source)), 1, []), ...
        'UniformOutput', false)]; %#ok<AGROW>
end
[short, full] = gbd.lib.dataNotice(res, L);
W = gbd.report.designWarnings(res);
s = strjoin([s, {short, full}, {W.(['msg_' L])}, {W.(['action_' L])}], newline);
end

function f = folderOf(tc, name)
% A new folder of the test, deleted after it.
fixture = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
f = fullfile(fixture.Folder, matlab.lang.makeValidName(name));
mkdir(f);
end

function s = esc(s)
s = gbd.ui.esc(s);
end

function s = partsOf(res)
% What the parts of a design are: the grades, and per part its material, its bearing and its mass; the liners.
P = gbd.cad.partPlan(res);
s = struct('grades', {structfun(@(x) {x.grade}, res.materials)}, 'id', {{P.parts.id}}, 'material', {{P.parts.material}}, ...
    'grade', {{P.parts.grade}}, 'bearing', {{P.parts.bearing}}, 'kg', [P.parts.mass_kg], 'liners', P.layout.liners);
end

function res = resultOf(file)
% The variable res of a written script, run in its own workspace.
run(file);
end

function s = readUtf8(file)
s = fileread(file, 'Encoding', 'UTF-8');
end

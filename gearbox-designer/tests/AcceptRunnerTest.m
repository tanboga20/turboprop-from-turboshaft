classdef AcceptRunnerTest < matlab.unittest.TestCase
%ACCEPTRUNNERTEST The run of the engine library (gbd.accept), with stand-in engines and steps:
%   every engine of the library gets its rows, missing inputs are named and never filled, a
%   step waits for what it needs, an error or a cancelled run leaves the other results, a
%   state always has its reason, the summary read back is the one written, and the table of
%   steps keeps its contract. The last tests run the steps of the app itself on one design.

    methods (Test)

        function testEveryLibraryEngineIsRun(tc)
            M = gbd.accept.run([], struct('Steps', fake('a', {}, @ok), 'InputsOf', @full));
            L = gbd.lib.engines();
            tc.verifyEqual({M.rows.engine}, cellstr(L.id)');
            tc.verifyEqual({M.rows.name_en}, cellstr(L.name_en)');
            tc.verifyEqual({M.steps.id}, {'inputs', 'a'});
            for r = M.rows
                tc.verifyEqual({r.results.state}, {'ok', 'ok'}, r.engine);
            end
            tc.verifyFalse(M.cancelled);
        end

        function testInputsOfEveryLibraryEngine(tc)
            % an engine with an example gets its own values; one without them keeps them blank
            L = gbd.lib.engines();
            for k = 1:height(L)
                [reg, missing] = gbd.accept.inputsOf(L.id(k));
                tc.verifyEqual(reg.value('engine_id'), char(L.id(k)));
                blank = {missing.id};
                for id = blank(~strcmp(blank, 'example'))
                    tc.verifyTrue(isempty(reg.value(id{1})) || all(isnan(reg.value(id{1}))), id{1});
                end
                tc.verifyFalse(any(cellfun(@isempty, [{missing.label_tr}, {missing.label_en}])));
            end
        end

        function testMissingInputsAreNamed(tc)
            % an engine of the library without an example: nothing is taken from the study
            T = gbd.lib.examples();
            T = T(T.example ~= "ct7_9", :);
            [reg, missing] = gbd.accept.inputsOf('ct7_9', T);
            tc.verifyEqual(missing(1).id, 'example');
            tc.verifyTrue(any(strcmp({missing.id}, 'n_prop_rpm')));
            tc.verifyEmpty(reg.value('n_prop_rpm'));
            tc.verifyEqual(reg.value('P_TO_kW'), 1305);
            called = Calls();
            M = gbd.accept.run({'ct7_9'}, struct('InputsOf', @(e) gbd.accept.inputsOf(e, T), ...
                'Steps', fake('a', {'inputs'}, @(C) called.note('a'))));
            r = M.rows.results;
            tc.verifyEqual({r.state}, {'not_evaluated', 'not_evaluated'});
            for lang = {'tr', 'en'}
                for m = missing
                    tc.verifySubstring(r(1).(['reason_' lang{1}]), m.(['label_' lang{1}]));
                end
            end
            tc.verifyEqual(r(2).cause, 'needs');
            tc.verifyEmpty(called.List);
            tc.verifyEqual({M.rows.missing.id}, {missing.id});
        end

        function testConflictingInputsAreNamed(tc)
            M = gbd.accept.run({'x'}, struct('InputsOf', @conflicting, 'Steps', fake('a', {'inputs'}, @ok)));
            r = M.rows.results;
            tc.verifyEqual({r.state}, {'finding', 'not_evaluated'});
            tc.verifyNotEmpty(r(1).items);
            tc.verifyEmpty(regexp(r(1).reason_tr, 'n_prop_rpm', 'once'));
        end

        function testUnreadableInputsAreAnErrorOfTheirRow(tc)
            M = gbd.accept.run({'no_such_engine', 'study_t700'}, struct('Steps', fake('a', {'inputs'}, @ok)));
            tc.verifyEqual({M.rows(1).results.state}, {'error', 'not_evaluated'});
            tc.verifyEqual({M.rows(2).results.state}, {'ok', 'ok'});
        end

        function testOneErrorDoesNotStopTheRest(tc)
            S = [fake('a', {}, @ok), fake('b', {}, @broken), ...
                fake('c', {'a'}, @ok), fake('d', {}, @brokenInTheApp)];
            M = gbd.accept.run({'one', 'two'}, struct('Steps', S, 'InputsOf', @full));
            for r = M.rows
                tc.verifyEqual({r.results.state}, {'ok', 'ok', 'error', 'ok', 'error'});
                tc.verifySubstring(r.results(3).reason_tr, 'broken 50%');
                tc.verifySubstring(r.results(3).reason_en, 'broken 50%');
                tc.verifySubstring(r.results(5).where, 'toothDxf.m:');
            end
        end

        function testStepWaitsForWhatItNeeds(tc)
            S = [fake('a', {}, @(C) gbd.accept.outcome('ok', [], 7)), ...
                fake('b', {'a'}, @(C) gbd.accept.outcome('finding', {'b tr', 'b en'}, C.got.a + 1)), ...
                fake('c.d', {'b'}, @(C) gbd.accept.outcome('ok', {'', ''}, C.got.b * 2)), ...
                fake('e', {'c.d'}, @(C) gbd.accept.outcome('ok', {num2str(C.got.c_d), 'n'})), ...
                fake('f', {'e'}, @ok), ...                                  % e gives no value
                fake('g', {}, []), fake('h', {'g'}, @ok)];                  % g is still to come
            S(6).uses = {@gbd.accept.steps, @gbd.no.such.function};
            S(6).run = @ok;
            M = gbd.accept.run({'one'}, struct('Steps', S, 'InputsOf', @full));
            r = M.rows.results(2:end);
            tc.verifyEqual({r.state}, {'ok', 'finding', 'ok', 'ok', 'not_evaluated', 'skipped', 'skipped'});
            tc.verifyEqual({r.cause}, {'', '', '', '', 'needs', 'absent', 'needs'});
            tc.verifyEqual(r(4).reason_tr, '16');
            tc.verifySubstring(r(5).reason_en, 'Title e');
            tc.verifyError(@() gbd.accept.run({'one'}, struct('Steps', fake('a', {'z'}, @ok))), 'gbd:accept:steps');
        end

        function testNotEvaluatedAlwaysSaysWhy(tc)
            % a step that gives no reason breaks the contract: it counts as an error
            quiet = gbd.accept.outcome('not_evaluated');
            entry = gbd.accept.outcome('ok');
            entry.items = gbd.accept.item({'x', 'x'}, 'finding', {'neden', ''});
            S = [fake('a', {}, @(C) quiet), fake('b', {}, @(C) entry), ...
                fake('c', {}, @(C) gbd.accept.outcome('fine')), ...
                fake('d', {}, @(C) gbd.accept.outcome('not_evaluated', {'neden', 'why'}))];
            M = gbd.accept.run({'one'}, struct('Steps', S, 'InputsOf', @full));
            tc.verifyEqual({M.rows.results(2:end).state}, {'error', 'error', 'error', 'not_evaluated'});
            for r = M.rows.results(2:end)
                tc.verifyNotEmpty(r.reason_tr, r.step);
                tc.verifyNotEmpty(r.reason_en, r.step);
            end
        end

        function testStateOfTheEntries(tc)
            it = @(s) gbd.accept.item({'ad', 'name'}, s, {'neden', 'why'});
            state = @(varargin) gbd.accept.outcome([varargin{:}]).state;
            tc.verifyEqual(state(it('ok'), it('skipped')), 'ok');
            tc.verifyEqual(state(it('ok'), it('not_evaluated')), 'not_evaluated');
            tc.verifyEqual(state(it('not_evaluated'), it('finding'), it('ok')), 'finding');
            tc.verifyEqual(state(it('finding'), it('error')), 'error');
            r = gbd.accept.outcome([it('ok'), it('finding'), it('finding')]);
            tc.verifySubstring(r.reason_en, '3 entries, 2 of them');
            tc.verifySubstring(r.reason_en, 'why');
        end

        function testSummaryReadsBack(tc)
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            many = gbd.accept.outcome([gbd.accept.item({'Dişli <1>', 'Gear <1>'}, 'finding', {'çok & "dar"', 'too & "tight"'}), ...
                gbd.accept.item({'Dişli 2', 'Gear 2'}, 'finding', {'geniş; ağır', 'wide; heavy'})]);
            S = [fake('a', {}, @ok), fake('b.c', {}, @(C) many), fake('d', {}, [])];
            M = gbd.accept.run({'study_t700', 'ct7_9'}, struct('Steps', S, 'InputsOf', @full, 'folder', folder));
            for lang = {'tr', 'en'}
                F = gbd.accept.write(folder, M, lang{1});
                [T, D] = gbd.accept.table(M, lang{1});
                names = cellstr(sheetnames(F.xlsx));
                tc.verifyEqual(names(:)', {gbd.ui.str('accept_sheet_overview', lang{1}), ...
                    gbd.ui.str('accept_sheet_details', lang{1})});
                verifySheet(tc, readcell(F.xlsx, 'Sheet', names{1}), T);
                verifySheet(tc, readcell(F.xlsx, 'Sheet', names{2}), D);
                tc.verifyEqual(size(T), [2 6]);
                tc.verifyEqual(height(D), 2 * (4 + 2));
                page = fileread(F.html, 'Encoding', 'UTF-8');
                % a step the app does not have stands in a list of its own, by its title
                absent = D.reason == gbd.ui.str('accept_why_absent', lang{1});
                tc.verifyEqual(nnz(absent), 2);
                texts = [T.engine; D.reason(~absent); D.step(absent); ...
                    gbd.ui.str('accept_h_absent', lang{1})];
                for x = texts(strlength(texts) > 0)'
                    tc.verifySubstring(page, gbd.ui.esc(x));
                end
                tc.verifyFalse(contains(page, '<1>'));
                tc.verifyFalse(contains(page, 'accept_'));
            end
        end

        function testSummaryIsWrittenAfterEveryDesign(tc)
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            found = false(1, 0);
            M = gbd.accept.run({'one', 'two'}, struct('Steps', fake('a', {}, @look), 'InputsOf', @full, ...
                'folder', folder));
            tc.verifyEqual(found, [false true]);
            tc.verifyTrue(all(cellfun(@isfolder, {M.rows.folder})));
            function r = look(~)
                found(end + 1) = isfile(fullfile(folder, 'ozet.html'));
                r = gbd.accept.outcome('ok');
            end
        end

        function testTemporaryFolderIsDeleted(tc)
            seen = Calls();
            M = gbd.accept.run({'one'}, struct('InputsOf', @full, ...
                'Steps', fake('a', {}, @(C) seen.note(C.folder))));
            tc.verifyEqual(M.rows.folder, '');
            tc.assertNumElements(seen.List, 1);
            tc.verifyFalse(isfolder(seen.List{1}));
        end

        function testCancelKeepsTheFinishedSteps(tc)
            S = [fake('a', {}, @ok), fake('b', {}, @ok)];
            P = [];
            M = gbd.accept.run({'one', 'two'}, struct('Steps', S, 'InputsOf', @full, 'Progress', @stop));
            tc.verifyTrue(M.cancelled);
            tc.verifyEqual({M.rows(1).results.state}, {'ok', 'ok', 'skipped'});
            tc.verifyEqual({M.rows(2).results.state}, {'skipped', 'skipped', 'skipped'});
            tc.verifyEqual(M.rows(2).results(1).cause, 'cancelled');
            tc.verifyEqual([P.k], 1:3);
            tc.verifyEqual([P.K], [6 6 6]);
            tc.verifyEqual({P.step}, {'inputs', 'a', 'b'});
            function tf = stop(p)
                P = [P, p];
                tf = strcmp(p.step, 'b');
            end
        end

        function testEveryArchitectureThatFits(tc)
            % the ratio of the study lies in the windows of some architectures; each is asked for
            % once, the one shown first
            seen = Calls();
            res = @(C) struct('arch', archOf(C));
            design = fake('design', {'inputs'}, @(C) noted(C, seen, res(C)));
            M = gbd.accept.run({'study_t700'}, struct('Steps', design, 'architectures', 'all'));
            tc.verifyEqual(M.rows(1).arch, 'M1');
            tc.verifyFalse(M.rows(1).forced);
            tc.verifyTrue(all([M.rows(2:end).forced]));
            S = gbd.lib.studyCase();
            i = S.n_out_rpm / S.n_prop_rpm;
            C = gbd.arch.catalog();
            fits = arrayfun(@(a) a.window(1) <= i && i <= a.window(2), C);
            tc.verifyGreaterThan(nnz(fits), 1);
            tc.verifyEqual(sort({M.rows.arch}), sort({C(fits).code}));
            tc.verifyEqual(seen.List, {M.rows.arch});
        end

        function testStepTableKeepsItsContract(tc)
            S = gbd.accept.steps();
            tc.verifyEqual(numel(unique({S.id})), numel(S));
            for k = 1:numel(S)
                tc.verifyTrue(all(ismember(S(k).needs, [{'inputs'}, {S(1:k - 1).id}])), S(k).id);
                tc.verifyNotEmpty(S(k).title_tr, S(k).id);
                tc.verifyNotEmpty(S(k).title_en, S(k).id);
                tc.verifyTrue(isempty(S(k).run) || isa(S(k).run, 'function_handle'), S(k).id);
                tc.verifyTrue(all(cellfun(@(h) isa(h, 'function_handle'), S(k).uses)), S(k).id);
            end
            % every calculator of the app has its step
            tools = gbd.tools.catalog();
            tc.verifyEmpty(setdiff({tools(~cellfun(@isempty, {tools.compute})).id}, {S.id}));
        end

        function testStepsOnTheStudy(tc)
            % the real steps on the study, all but those that search the design again
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            S = gbd.accept.steps();
            S = S(~startsWith({S.id}, {'change.', 'explain.', 'design.sens', 'report.calcs'}));
            M = gbd.accept.run({'study_t700'}, struct('Steps', S, 'folder', folder, 'lang', 'en'));
            r = M.rows.results;
            for x = r
                tc.verifyNotEqual(x.state, 'error', sprintf('%s: %s %s', x.step, x.reason_en, x.where));
                tc.verifyTrue(all(cellfun(@isfile, x.files)), x.step);
            end
            state = @(id) r(strcmp({r.step}, id)).state;
            tc.verifyEqual(M.rows.arch, 'M1');
            tc.verifyEqual(state('design'), 'ok');
            % the search ends when no design could be more than 1 % lighter, so the mass is one within 1 %
            said = r(strcmp({r.step}, 'design')).reason_en;
            shown = regexp(said, '[\d.]+(?= kg)', 'match', 'once');
            tc.verifyEqual(str2double(shown), studyPins().settled_free, 'RelTol', 0.01, said);
            tc.verifySubstring(fileread(fullfile(folder, 'ozet.html'), 'Encoding', 'UTF-8'), [shown ' kg']);
            tc.verifyEqual(state('calc.gdt'), 'not_evaluated');         % takes nothing from a design
            % the study has roller bearings: a plain one is tried, its findings are not the design's
            tc.verifyEqual(state('calc.plainbearing'), 'ok');
            tc.verifySubstring(r(strcmp({r.step}, 'calc.plainbearing')).items(1).reason_en, 'only tried');
            for id = {'cad.bom', 'cad.dxf', 'report.design', 'report.figures', 'report.excel', ...
                    'report.script', 'report.project'}
                tc.verifyTrue(any(strcmp(state(id{1}), {'ok', 'not_evaluated'})), id{1});
            end
            tc.verifyNumElements(r(strcmp({r.step}, 'calc.gearpair')).items, 3);
            % the production plan has an entry per part, its workbook and one sheet; the package
            % holds them and every other output, CATIA apart
            x = r(strcmp({r.step}, 'production.plan'));
            y = r(strcmp({r.step}, 'cad.plan'));
            tc.verifyNumElements(x.items, str2double(regexp(y.items(end).reason_en, '(?<=^The )\d+', 'match', 'once')) + 2);
            tc.verifyTrue(any(endsWith(x.files, 'uretim-plani.xlsx')));
            x = r(strcmp({r.step}, 'report.package'));
            tc.verifyEqual(x.state, 'ok', strjoin([{''}, {x.items.reason_en}], newline));
            root = fileparts(x.files{1});
            tc.verifyNotEmpty(dir(fullfile(root, '**', '*.xlsx')));
            % its report and workbook have the state of the steps and how the parts can fail
            tree = dir(fullfile(root, '**', 'failure_tree.png'));
            tc.assertNumElements(tree, 1);
            text = fileread(fullfile(fileparts(tree.folder), 'index.html'), 'Encoding', 'UTF-8');
            tc.verifySubstring(text, 'id="status"');
            tc.verifySubstring(text, 'id="failure"');
            book = dir(fullfile(root, '**', 'gearbox_workbook.xlsx'));
            tc.assertNumElements(book, 1);
            tc.verifyTrue(all(ismember(["Status of the parts", "Failure analysis"], ...
                sheetnames(fullfile(book.folder, book.name)))));
            tc.verifyTrue(all(ismember({x.items.state}, {'ok', 'skipped'})));
            tc.verifyTrue(any(contains({x.items.reason_en}, 'CATIA')));
        end
    end
end

function s = fake(id, needs, run)
% One stand-in step.
s = struct('id', id, 'title_tr', ['Başlık ' id], 'title_en', ['Title ' id], 'needs', {needs}, ...
    'uses', {{}}, 'run', run);
end

function r = ok(~)
r = gbd.accept.outcome('ok', [], true);
end

function r = broken(~)
r = gbd.accept.outcome('ok'); %#ok<NASGU>
error('x:y', 'broken 50%% \n here');
end

function r = brokenInTheApp(~)
r = gbd.accept.outcome('ok');
gbd.cad.toothDxf('x.dxf', struct('gear', []));
end

function [reg, missing] = full(~)
[reg, missing] = gbd.accept.inputsOf('study_t700');
end

function [reg, missing] = conflicting(~)
[reg, missing] = gbd.accept.inputsOf('study_t700');
reg.set('n_prop_rpm', 5000);
end

function code = archOf(C)
% The architecture the inputs ask for.
code = C.reg.value('architecture');
end

function r = noted(C, seen, res)
seen.note(archOf(C));
r = gbd.accept.outcome('ok', [], res);
end

function verifySheet(tc, X, T)
% The cells X of a sheet against the table T with its headings.
W = [T.Properties.VariableDescriptions; table2cell(T)];
tc.assertEqual(size(X), size(W));
for k = 1:numel(W)
    w = W{k};
    if isnumeric(w)
        if isnan(w)
            tc.verifyTrue(ismissing(X{k}));
        else
            tc.verifyEqual(X{k}, w, 'RelTol', 1e-12);
        end
    elseif strlength(w) == 0
        tc.verifyTrue(ismissing(X{k}));
    else
        tc.verifyEqual(X{k}, char(w));
    end
end
end

classdef CalcSuiteTest < matlab.unittest.TestCase
    %CALCSUITETEST The calculators as a whole, those of the calculation group and those of the
    %   groups advanced and production: every calculator listed in the catalog in menu order
    %   with its fixed handles, each page definition valid, no calculator thrown off by a bad
    %   input of any field, every page opened from the catalog in a hidden window, computed
    %   and fed from the study's design, no function called by its name, every finding of
    %   every calculator sent to a field of its page, the whole-number inputs rejected
    %   alike, the sources of the data files, and the calculators' dictionaries.
    %
    %   The cases of the first seven are in this file; those of any
    %   other are in tests/+suitecase/<name>.m, a function without inputs that returns a
    %   struct with the fields
    %     findings   (required for a calculator that gives checks) a cell of rows
    %                {inputs changed from the defaults (struct), {checks they drive},
    %                'finding' or 'not_evaluated', {warning code of each check}}
    %     whole      (required when an input is marked integer) cellstr of those inputs
    %     whole_set  (optional) struct of inputs set before a whole number is tried, for a
    %                count that belongs to one mode
    %     modes      (optional) cellstr of the choices that select which inputs are used;
    %                without it every choice of the page is taken as a mode
    %     more_modes (optional) cell of structs, modes that are no choice
    %     zero_load  (optional) cell of structs, inputs without load
    %     optional   (optional) ids of the tables that may stay empty
    %     needs      (optional) the toolbox (gbd.calc.shared.toolbox) its findings need: on a
    %                computer without it they are not driven

    properties (Constant)
        % the calculators of the group calc in menu order
        NAMES = {'gearpair', 'planetary', 'bearing', 'plainbearing', 'shaft', 'shafthub', 'bolt', ...
            'efficiency', 'lube', 'thermal', 'film', 'special', 'noise', 'blade', 'fits', 'gdt', 'stack'}
        % those of the group advanced in menu order; each is tested as the others are once
        % its package has a spec.m
        ADVANCED = {'toothfea', 'carrierfea', 'housingfea', 'housingtherm', 'torsion'}
        % those of the group production in menu order; each is tested as the others are once
        % its package has a spec.m
        PRODUCTION = {'heat', 'cutplan'}
        % the choices of each calculator that select which inputs it uses (its modes); the
        % shaft's method has one value, its model selects the overhang
        MODES = struct('gearpair', {{'root_method'}}, 'planetary', {{}}, 'bearing', {{'brg_mode'}}, ...
            'plainbearing', {{'pb_feed'}}, 'shaft', {{'shaft_method', 'shaft_model'}}, ...
            'shafthub', {{'joint'}}, 'bolt', {{'bolt_mode', 'friction_class'}})
        % modes that are no choice: the gear pair computes its backlash when both tooth
        % thickness deviations are given (those of the gear pair test's backlash case); only a
        % bearing steel of one's own asks for its life factor
        MORE_MODES = struct('gearpair', {{struct('Asn1_mm', -0.05, 'Asn2_mm', -0.05)}}, ...
            'planetary', {{struct('planet_steel', 'own'), struct('play_um', 30)}}, 'bearing', {{struct('shaft_brg_steel', 'own')}})
        % the data files without a column source_url: those that name their sources in words
        % or hold the app's own texts and results; every other file of data/ carries
        % source_url and read_date in each row
        NO_URL = {'assembly_methods.csv', 'changelog.csv', 'design_coverage.csv', 'engines.csv', 'examples.csv', ...
            'flat_rating_examples.csv', 'flat_rating_lapse.csv', 'gearboxes.csv', 'labels.csv', 'library_classes.csv', ...
            'plain_film.csv', 'propellers.csv', 'strings.csv', 'terms.csv', 'validation.csv'}
        % the bad values of a number input
        BAD_NUMBERS = {[], NaN, Inf, -1e12, 1e12}
        % words of the writing process that no text of a calculator holds, built from
        % pieces so that this file holds none of them
        PROCESS_WORDS = {['Ta' 'sk'], ['Review' ' Fo' 'cus'], ['incele' 'yici'], ['kontrol' 'ör'], ...
            ['review' 'er'], ['control' 'ler'], '§'}
    end

    methods (Test)

        function testCatalogListsTheCalculators(tc)
            % the calculators listed are those of NAMES and, of ADVANCED and PRODUCTION, those with a
            % package, group by group in this order, each with its handles, and no package
            % is left out of the two lists
            folder = fullfile(repoRoot(), '+gbd', '+calc');
            list = dir(fullfile(folder, '+*', 'spec.m'));
            [~, packages] = cellfun(@fileparts, {list.folder}, 'UniformOutput', false);
            packages = strrep(packages, '+', '');
            advanced = tc.ADVANCED(ismember(tc.ADVANCED, packages));
            production = tc.PRODUCTION(ismember(tc.PRODUCTION, packages));
            names = [tc.NAMES, advanced, production];
            tc.verifyEqual(sort(packages), sort(names), 'the packages, NAMES, ADVANCED and PRODUCTION');
            C = calculators();
            tc.assertEqual({C.id}, [strcat('calc.', tc.NAMES), strcat('advanced.', advanced), ...
                strcat('production.', production)]);
            for k = 1:numel(C)
                tc.verifyEqual(C(k).group, extractBefore(C(k).id, '.'), C(k).id);
                tc.verifyEqual(func2str(C(k).calc), ['gbd.calc.' names{k} '.spec'], C(k).id);
                tc.verifyEqual(func2str(C(k).compute), ['gbd.calc.' names{k} '.compute'], C(k).id);
                tc.verifyEmpty(C(k).build, C(k).id);
            end
        end

        function testEverySpecValidates(tc)
            for e = calculators()
                S = e.calc();
                try
                    gbd.calc.validateSpec(S);
                catch err
                    tc.verifyFail(sprintf('%s: %s', e.id, err.message));
                end
            end
        end

        function testNoCalculatorThrowsOnBadInput(tc)
            for e = calculators()
                S = e.calc();
                name = extractAfter(e.id, '.');
                modes = [modeSets(S, modesOf(tc, name, S)), moreModesOf(tc, name)];
                for d = reshape(S.inputs, 1, [])
                    [values, invalid] = badValues(d, tc.BAD_NUMBERS);
                    invalid = invalid & ~ismember(d.id, caseOf(name, 'optional', {}));
                    for v = 1:numel(values)
                        what = sprintf('%s %s = %s', e.id, d.id, describe(values{v}));
                        % with the defaults: no throw, a valid output
                        out = tryCompute(tc, e, S, struct(), d.id, values{v}, what);
                        if isempty(out) || ~invalid(v)
                            continue
                        end
                        % a required input's invalid value: the first mode that warns on
                        % its field does not pass (an info note, such as a value the mode
                        % does not use, is no warning)
                        found = false;
                        for m = 0:numel(modes)
                            if m > 0
                                if isfield(modes{m}, d.id)
                                    continue        % the input is itself the mode
                                end
                                out = tryCompute(tc, e, S, modes{m}, d.id, values{v}, what);
                                if isempty(out)
                                    break
                                end
                            end
                            W = warningsOn(out, d.id);
                            info = strcmp({W.severity}, 'info');
                            % an input check is never only a note
                            tc.verifyFalse(any(startsWith({W(info).code}, 'calc_input_')), ...
                                [what ': an input check given as an info note']);
                            if any(~info)
                                tc.verifyNotEqual(out.headline.state, 'pass', ...
                                    [what ': the headline does not pass']);
                                found = true;
                                break
                            end
                        end
                        tc.verifyTrue(found || isempty(out), [what ': a warning on the field in some mode']);
                    end
                end
            end
        end

        function testEveryCalculatorPageOpensComputesAndTakesFromDesign(tc)
            res = designCase('M1');
            ctx = StubContext();
            ctx.Result = res;
            fig = uifigure('Visible', 'off', 'Position', [60 60 1280 860]);
            tc.addTeardown(@() delete(fig));
            g = uigridlayout(fig, [1 1], 'Padding', [0 0 0 0]);
            for e = calculators()
                panel = uipanel(g, 'BorderType', 'none');
                P = gbd.tools.CalcPage(panel, ctx, e);
                S = P.Spec;
                compute(P);
                tc.verifyNotEmpty(P.Out, [e.id ': a result with the defaults']);
                tc.verifyFalse(P.Stale, e.id);
                tc.verifyEqual(P.Out.headline, e.compute(gbd.calc.defaults(S)).headline, e.id);
                if isempty(S.fromDesign)
                    % the button is shown only when the calculator takes from a design
                    tc.verifyEqual(char(P.Buttons.fromDesign.Visible), 'off', e.id);
                    tc.verifyEqual(char(P.FromDesignList.Visible), 'off', e.id);
                else
                    tc.verifyEqual(char(P.Buttons.fromDesign.Visible), 'on', e.id);
                    sets = S.fromDesign(res);
                    tc.verifyNotEmpty(sets, [e.id ': the study gives input sets']);
                    tc.verifyNumElements(P.FromDesignList.Items, numel(sets), e.id);
                    if ~isempty(P.FromDesignList.Items)
                        tc.verifyEqual(char(P.Buttons.fromDesign.Enable), 'on', e.id);
                        takeFromDesign(P, 1);
                        tc.verifyEqual(P.In, withSet(S, sets(1)), [e.id ': the inputs of the first set']);
                        tc.verifyTrue(P.Stale, [e.id ': the result is stale after taking']);
                        compute(P);
                        tc.verifyNotEmpty(P.Out, [e.id ': a result from the design']);
                        tc.verifyFalse(P.Stale, e.id);
                        tc.verifyEqual(P.Out.headline, e.compute(withSet(S, sets(1))).headline, e.id);
                    end
                end
                tc.verifyEqual(ctx.toolResult(e.id), P.Out, [e.id ': the result kept in the context']);
                tc.verifyEmpty(ctx.Errors, [e.id ': no error reported']);
                delete(panel);
            end
        end

        function testADesignFillsAChoiceFromItsList(tc)
            % every input set of every arrangement: a choice it fills is one of its list, so
            % that the page can show it (a fault names the calculator, the field and the value)
            for code = {'M0', 'M1', 'M2', 'M3', 'M4'}
                res = designCase(code{1});
                for e = calculators()
                    S = e.calc();
                    if isempty(S.fromDesign)
                        continue
                    end
                    for s = reshape(S.fromDesign(res), 1, [])
                        for d = reshape(S.inputs(strcmp({S.inputs.type}, 'choice')), 1, [])
                            if isfield(s.values, d.id) && ~isempty(s.values.(d.id))
                                v = s.values.(d.id);
                                tc.verifyTrue(any(strcmp(v, d.choices)), sprintf('%s %s, %s: field %s has no ''%s''', ...
                                    code{1}, e.id, s.label_en, d.id, char(string(v))));
                            end
                        end
                    end
                end
            end
        end

        function testNoHandleByNameInCalculators(tc)
            files = [mFiles(fullfile(repoRoot(), '+gbd', '+calc')); mFiles(fullfile(repoRoot(), '+gbd', '+std'))];
            tc.assertNotEmpty(files);
            for k = 1:numel(files)
                code = fileread(files{k});
                hit = regexp(code, '(?<![\w.])(str2func|feval|eval|evalin|evalc)(?!\w)', 'match');
                tc.verifyEmpty(hit, [files{k} ': a function called by its name']);
            end
        end

        function testDataFilesCarrySources(tc)
            data = fullfile(repoRoot(), 'data');
            list = dir(fullfile(data, 'bearing_*.csv'));
            names = [{'bearings.csv'}, sort({list.name}), {'keys.csv', 'threads.csv', ...
                'bolt_friction.csv', 'bolt_classes.csv', 'oils.csv'}];
            tc.verifyGreaterThan(numel(list), 0, 'the bearing tables');
            % and every other file of data/ and data/drawing that is not named in NO_URL
            list = dir(fullfile(data, '*.csv'));
            names = union(names, setdiff({list.name}, tc.NO_URL), 'stable');
            list = dir(fullfile(data, 'drawing', '*.csv'));
            names = [names, strcat('drawing/', {list.name})];
            for n = names
                T = gbd.lib.readLibrary(fullfile(data, n{1}), {});
                tc.assertTrue(all(ismember({'source_url', 'read_date'}, T.Properties.VariableNames)), n{1});
                tc.verifyGreaterThan(height(T), 0, n{1});
                for r = 1:height(T)
                    what = sprintf('%s row %d', n{1}, r);
                    url = char(T.source_url(r));
                    if isempty(url)        % a choice of the app says so, a change names no document
                        named = intersect({'source_en', 'text_en', 'change_en'}, T.Properties.VariableNames);
                        tc.verifyTrue(hasOpenSource(T.(named{1})(r), url, T.read_date(r)) || ...
                            strcmp(n{1}, 'drawing/rules_version.csv'), [what ': no source']);
                        tc.verifyEmpty(char(T.read_date(r)), what);
                        continue
                    end
                    if strcmp(n{1}, 'bolt_friction.csv') && startsWith(url, 'kitap: ')
                        tc.verifyGreaterThan(strlength(strtrim(url)), numel('kitap: '), what);
                    else
                        parts = strtrim(strsplit(url, '|'));
                        tc.verifyTrue(all(startsWith(parts, 'https://')), [what ': ' url]);
                    end
                    tc.verifyTrue(isDate(T.read_date(r)), [what ': ' char(T.read_date(r))]);
                end
            end
            % the ISO 286 exceptions name the standard, its table and page
            T = gbd.lib.readLibrary(fullfile(data, 'std', 'iso286_exceptions.csv'), {});
            tc.verifyGreaterThan(height(T), 0);
            tc.verifyTrue(all(startsWith(T.source, 'ISO 286-')), 'iso286_exceptions.csv source');
            % only the exceptions reader of the ISO 286 module reads a file, and only that
            readers = '(?<!\w)(fileread|fopen|readtable|readmatrix|readcell|readlines|readvars|textscan|load|importdata|csvread|dlmread|xlsread|readstruct|readLibrary)(?!\w)';
            folder = fullfile(repoRoot(), '+gbd', '+std', '+iso286');
            files = mFiles(folder);
            tc.assertNotEmpty(files);
            for k = 1:numel(files)
                code = codeOf(files{k});
                rel = strrep(files{k}(numel(folder) + 2:end), '\', '/');
                if strcmp(rel, 'private/exceptions.m')
                    tc.verifyNotEmpty(regexp(code, readers, 'once'), [rel ' reads the exceptions']);
                    named = regexp(code, '[\w.-]+\.(csv|mat|txt|json|xlsx?|dat)\>', 'match');
                    tc.verifyEqual(unique(named), {'iso286_exceptions.csv'}, rel);
                else
                    tc.verifyEmpty(regexp(code, readers, 'match'), [rel ' reads no file']);
                end
            end
        end

        function testEveryFindingSendsTheUserToAField(tc)
            % Every check of every calculator, driven to a finding by the cases of
            % findingCases: the output carries, for each driven check, its own warning (not
            % an info note) on a field of the page with an action in both languages, and
            % every check a calculator gives
            % in any of its modes has a case. eps_range of the plain bearing is never a
            % finding (beyond the table the film is not computed), so its case is the
            % check not evaluated, with the warning that says why.
            cases = [findingCases(); ownFindings()];
            for e = calculators()
                S = e.calc();
                name = extractAfter(e.id, '.');
                fields = {S.inputs.id};
                own = cases(strcmp(cases(:, 1), name), :);
                needs = caseOf(name, 'needs', '');
                if ~isempty(needs) && ~gbd.calc.shared.toolbox(needs).ok
                    fprintf('%s: its findings need %s\n', name, gbd.calc.shared.toolbox(needs).name);
                    continue
                end
                driven = {};
                for k = 1:size(own, 1)
                    [~, set, ids, state, codes] = own{k, :};
                    what = sprintf('%s (%s)', name, strjoin(ids, ', '));
                    in = gbd.calc.defaults(S);
                    for f = reshape(fieldnames(set), 1, [])
                        in.(f{1}) = set.(f{1});
                    end
                    out = e.compute(in);
                    gbd.calc.validateOut(out, S);
                    for id = ids
                        c = out.checks(strcmp({out.checks.id}, id{1}));
                        tc.verifyNumElements(c, 1, [what ': ' id{1}]);
                        if isscalar(c)
                            tc.verifyEqual(c.state, state, [what ': ' id{1}]);
                        end
                    end
                    W = out.warnings;
                    if ~isempty(W)
                        W = W(~strcmp({W.severity}, 'info') | ismember({W.code}, codes));   % planet_out is only told
                    end
                    tc.verifyNotEmpty(W, [what ': a warning on a field']);
                    % one warning per driven check, not one per case: the warning of each
                    % check is there (a case that drives two checks with one warning
                    % would pass a guard of the case alone)
                    tc.assertNumElements(codes, numel(ids), [what ': a warning code per check']);
                    for j = 1:numel(ids)
                        tc.verifyTrue(any(strcmp({W.code}, codes{j})), ...
                            sprintf('%s: %s gives no warning %s', what, ids{j}, codes{j}));
                    end
                    for j = 1:numel(W)
                        tc.verifyTrue(any(strcmp(W(j).field, fields)), [what ': ' W(j).code ' on a field of the page']);
                        tc.verifyNotEmpty(strtrim(W(j).action_tr), [what ': ' W(j).code ' action (tr)']);
                        tc.verifyNotEmpty(strtrim(W(j).action_en), [what ': ' W(j).code ' action (en)']);
                    end
                    driven = [driven, ids]; %#ok<AGROW>
                end
                given = {};
                for mode = [{struct()}, modeSets(S, modesOf(tc, name, S))]
                    in = gbd.calc.defaults(S);
                    for f = reshape(fieldnames(mode{1}), 1, [])
                        in.(f{1}) = mode{1}.(f{1});
                    end
                    out = e.compute(in);
                    given = union(given, {out.checks.id});
                end
                tc.verifyEmpty(setdiff(given, driven), [name ': checks without a case (findingCases or ' ...
                    'tests/+suitecase/' name '.m)']);
            end
        end

        function testZeroLoadIsNotEvaluatedAlike(tc)
            % one rule for a load of zero in every calculator: the safeties have no bound,
            % so nothing is judged; an unbounded value is kept and shown as ∞ with its
            % reason (NotationTest), never as the text Inf
            cases = {
                'gearpair', struct('T1_Nm', 0)
                'planetary', struct('Ts_Nm', 0)
                'shaft', struct('T_Nm', 0, 'Malt_Nm', 0, 'Fa_N', 0, 'Fr_N', 0, 'Tlim_Nm', 0, ...
                    'Mlim_Nm', 0, 'Falim_N', 0)
                'shafthub', struct('T_Nm', 0)
                'shafthub', struct('joint', 'key', 'T_Nm', 0)
                };
            for name = ownNames()
                own = caseOf(name{1}, 'zero_load', {});
                cases = [cases; repmat(name, numel(own), 1), reshape(own, [], 1)]; %#ok<AGROW>
            end
            for k = 1:size(cases, 1)
                S = feval(['gbd.calc.' cases{k, 1} '.spec']);
                in = gbd.calc.defaults(S);
                set = cases{k, 2};
                for f = reshape(fieldnames(set), 1, [])
                    in.(f{1}) = set.(f{1});
                end
                out = feval(['gbd.calc.' cases{k, 1} '.compute'], in);
                gbd.calc.validateOut(out, S);
                what = sprintf('%s %d', cases{k, 1}, k);
                tc.verifyEqual(out.headline.state, 'not_evaluated', what);
                tc.verifyTrue(out.zero_load, what);
                unbounded = out.checks(arrayfun(@(c) any(isinf(c.value)), out.checks));
                for c = reshape(unbounded, 1, [])
                    tc.verifyEqual(c.state, 'not_evaluated', what);
                    tc.verifyEqual({c.reason_tr, c.reason_en}, gbd.ui.notEvaluated(Inf, 'zero_load'), what);
                end
                tc.verifyFalse(contains(out.summary_en, 'Inf'), what);
            end
        end

        function testWholeNumberInputsRejectAFraction(tc)
            % the counts of teeth, planets and bolts take whole values only: each page
            % marks them, and a fraction is an error on its field from the shared input
            % check (gbd.calc.shared.checkInputs), the same in every calculator
            whole = struct('gearpair', {{'z1', 'z2'}}, 'planetary', {{'zs', 'zp', 'zr', 'Np'}}, ...
                'bearing', {{}}, 'plainbearing', {{}}, 'shaft', {{}}, 'shafthub', {{'z'}}, 'bolt', {{'nb'}});
            for e = calculators()
                S = e.calc();
                name = extractAfter(e.id, '.');
                if ~isfield(whole, name)
                    whole.(name) = reshape(caseOf(name, 'whole', {}), 1, []);
                end
                before = caseOf(name, 'whole_set', struct());
                marked = {};
                if isfield(S.inputs, 'integer')
                    marked = {S.inputs([S.inputs.integer]).id};
                end
                tc.verifyEqual(sort(reshape(marked, 1, [])), sort(reshape(whole.(name), 1, [])), name);
                for id = whole.(name)
                    in = gbd.calc.defaults(S);
                    if strcmp(name, 'bolt')
                        in.bolt_mode = 'flange';        % the count is a field of the flange only
                    end
                    for f = reshape(fieldnames(before), 1, [])
                        in.(f{1}) = before.(f{1});
                    end
                    in.(id{1}) = in.(id{1}) + 0.5;
                    what = sprintf('%s %s', name, id{1});
                    out = e.compute(in);
                    gbd.calc.validateOut(out, S);
                    w = out.warnings(strcmp({out.warnings.field}, id{1}));
                    tc.verifyEqual({w.code}, {'calc_input_integer'}, what);
                    tc.verifyEqual({w.severity}, {'error'}, what);
                    tc.verifyNotEqual(out.headline.state, 'pass', what);
                end
            end
        end

        function testEveryCommandOfASymbolIsTypeset(tc)
            % the symbols of the inputs and of the result rows, in every mode: each command
            % is one the app typesets. One that runs into the letter after it (\Deltap for
            % \Delta p) is none, and the symbol would lose it
            known = @(c) ~isempty(gbd.ui.symbolHtml(['\' c]));
            tc.assertEqual([known('Delta'), known('Deltap')], [true false]);
            for e = calculators()
                S = e.calc();
                name = e.id(numel('calc.') + 1:end);
                symbols = {S.inputs.symbol};
                for mode = [{struct()}, modeSets(S, modesOf(tc, name, S)), moreModesOf(tc, name)]
                    in = gbd.calc.defaults(S);
                    for f = reshape(fieldnames(mode{1}), 1, [])
                        in.(f{1}) = mode{1}.(f{1});
                    end
                    out = e.compute(in);
                    symbols = [symbols, {out.rows.symbol}]; %#ok<AGROW>
                end
                symbols = unique(symbols);
                tc.verifyGreaterThan(numel(symbols), numel(S.inputs) / 2, e.id);
                for s = symbols
                    for c = regexp(s{1}, '\\([A-Za-z]+)', 'tokens')
                        tc.verifyTrue(known(c{1}{1}), [e.id ': ' s{1}]);
                    end
                end
            end
            % as the page's lists, the sheet and the CSV, and the HTML and PDF show them
            tc.verifyEqual(gbd.ui.symbolText('\Delta p_{jet}'), 'Δ pjet');
            tc.verifyEqual(gbd.ui.symbolHtml('\Delta p_{jet}'), 'Δ p<sub>jet</sub>');
        end

        function testEveryFormulaOfAPanelIsDrawn(tc)
            % the formulas of every page, in both languages: LaTeX the drawer takes, or the
            % panel shows an error in their place
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            file = fullfile(folder, 'formula.png');
            for e = calculators()
                S = e.calc();
                F = unique([S.panels.formulas_tr(:); S.panels.formulas_en(:)]);
                tc.verifyNotEmpty(F, e.id);
                for f = F'
                    tc.verifyWarningFree(@() gbd.report.texImage(f{1}, file), [e.id ': ' f{1}]);
                end
            end
        end

        function testCalculatorDictionaries(tc)
            folder = fullfile(repoRoot(), 'data', 'strings');
            C = calculators();
            for name = [{'calc'}, extractAfter({C.id}, '.')]
                file = [name{1} '.csv'];
                T = gbd.lib.readLibrary(fullfile(folder, file), {});
                tc.assertNotEmpty(T, file);
                choices = choiceKeys(name{1});
                ids = cellstr(T.id);
                for k = 1:numel(ids)
                    id = ids{k};
                    what = [file ': ' id];
                    tc.verifyFalse(startsWith(id, {'tool_', 'group_'}), what);
                    if startsWith(id, 'choice_')
                        tc.verifyTrue(any(strcmp(id, choices)), [what ': a choice of the tool''s own']);
                    else
                        tc.verifyTrue(startsWith(id, [name{1} '_']), [what ': the tool''s prefix']);
                    end
                end
                cells = [ids; cellstr(T.tr); cellstr(T.en)];
                for w = tc.PROCESS_WORDS
                    tc.verifyEmpty(cells(contains(cells, w{1})), [file ': ' w{1}]);
                end
            end
        end
    end
end

function C = findingCases()
% The inputs (changed from the defaults) that drive the checks of each calculator: tool,
% inputs, the checks they drive, the state those reach, and for each driven check the
% code of the warning that sends the user to a field for it (one per check, in order; a
% warning may serve several checks).
F = 'finding';
strength = {'S_H_sp', 'S_F1_sp', 'S_F2_sp', 'S_H_sp_st', 'S_F1_sp_st', 'S_F2_sp_st', ...
    'S_H_pr', 'S_F1_pr', 'S_F2_pr', 'S_H_pr_st', 'S_F1_pr_st', 'S_F2_pr_st'};
C = {
    'gearpair', struct('T1_Nm', 20000), {'S_H', 'S_F1', 'S_F2', 'S_H_st', 'S_F1_st', 'S_F2_st'}, F, ...
        {'gearpair_strength_H', 'gearpair_strength_F', 'gearpair_strength_F', 'gearpair_strength_H', 'gearpair_strength_F', 'gearpair_strength_F'}
    'gearpair', struct('vmax_ms', 10), {'v'}, F, ...
        {'gearpair_speed'}
    'gearpair', struct('da1_mm', 75), {'eps_alpha'}, F, ...
        {'gearpair_eps_low'}
    'gearpair', struct('z1', 12, 'z2', 24, 'beta_deg', 0), {'undercut1', 'mesh_start1'}, F, ...
        {'gearpair_undercut', 'gearpair_interference'}
    'gearpair', struct('z1', 24, 'z2', 8, 'beta_deg', 0), {'undercut2', 'mesh_start2'}, F, ...
        {'gearpair_undercut', 'gearpair_interference'}
    'gearpair', struct('z1', 12, 'z2', 24, 'mn_mm', 3, 'beta_deg', 0, 'x1', 1, 'x2', 0), {'root_form1', 'pointed1', 'tip_thick1'}, F, ...
        {'gearpair_interference', 'gearpair_pointed', 'gearpair_pointed'}
    'gearpair', struct('z1', 24, 'z2', 12, 'mn_mm', 3, 'beta_deg', 0, 'x1', 0, 'x2', 1), {'root_form2', 'pointed2', 'tip_thick2'}, F, ...
        {'gearpair_interference', 'gearpair_pointed', 'gearpair_pointed'}
    'gearpair', struct('pair_type', 'internal', 'z1', 30, 'z2', 34, 'beta_deg', 0), {'trochoid2'}, F, ...
        {'gearpair_trochoid'}
    'planetary', struct('zs', 25, 'zr', 97), {'assembly'}, F, ...
        {'planetary_assembly'}
    'planetary', struct('zr', 95), {'coaxial'}, F, ...
        {'planetary_coaxial'}
    'planetary', struct('Np', 6), {'neighbour'}, F, ...
        {'planetary_neighbour'}
    'planetary', struct('gpostmin_mm', 60), {'post_gap'}, F, ...
        {'planetary_neighbour'}
    'planetary', struct('zs', 12), {'undercut_s'}, F, ...
        {'planetary_undercut'}
    'planetary', struct('zs', 40, 'zp', 14, 'zr', 68), {'undercut_p'}, F, ...
        {'planetary_undercut'}
    'planetary', struct('zs', 6, 'zp', 6, 'zr', 18, 'dar_mm', 48), {'ring_tip'}, F, ...
        {'planetary_ring_tip'}
    'planetary', struct('dar_mm', 282), {'ring_root_form'}, F, ...
        {'planetary_ring_root_form'}
    'planetary', struct('rim', 1), {'rim'}, F, ...
        {'planetary_rim'}
    'planetary', struct('Ts_Nm', 5000), [strength, {'L10_mis', 's0'}], F, ...
        [repmat({'planetary_strength'}, 1, 12), {'planetary_bearing_life', 'planetary_s0'}]
    'planetary', struct('ns_rpm', 40000), {'v_sp'}, F, ...
        {'planetary_v_sp'}
    'bearing', struct('brg_mode', 'check', 'C_N', 5000), {'life'}, F, ...
        {'bearing_life_short'}
    'bearing', struct('brg_mode', 'check', 'Fr0_N', 30000), {'static'}, F, ...
        {'bearing_static_low'}
    'bearing', struct('brg_mode', 'check', 'nlim_rpm', 500, 'n_rpm', 60000), {'speed'}, F, ...
        {'bearing_speed_high'}
    'bearing', struct('brg_mode', 'check', 'n_rpm', 60000), {'DN'}, F, ...
        {'bearing_dn_high'}
    'bearing', struct('n_rpm', 60000), {'candidates'}, F, ...
        {'bearing_no_fit'}
    'bearing', struct('brg_type', 'four_point'), {'axial', 'candidates'}, F, ...
        {'bearing_axial_small', 'bearing_axial_small'}
    'plainbearing', struct('F_N', 25000, 'B_mm', 15), {'hmin', 'pbar'}, F, ...
        {'plainbearing_hmin', 'plainbearing_pbar'}
    'plainbearing', struct('nJ_rpm', 30000, 'pen_MPa', 0.02), {'temperature'}, F, ...
        {'plainbearing_temperature'}
    'plainbearing', struct('D_mm', 400, 'B_mm', 300, 'nJ_rpm', 6000, 'F_N', 100000, 'psi_pm', 3), {'laminar'}, F, ...
        {'plainbearing_laminar'}
    'plainbearing', struct('F_N', 1e6), {'eps_range'}, 'not_evaluated', ...
        {'plainbearing_eps_beyond'}
    'shaft', struct('Malt_Nm', 3000), {'n_f'}, F, ...
        {'shaft_fatigue'}
    'shaft', struct('Tlim_Nm', 10000), {'n_y', 'n_u'}, F, ...
        {'shaft_yield', 'shaft_ultimate'}
    'shaft', struct('n_rpm', 1e5), {'critical'}, F, ...
        {'shaft_critical'}
    'shaft', struct('ylim_mm', 1e-6), {'deflection'}, F, ...
        {'shaft_deflection'}
    'shaft', struct('thetalim_rad', 1e-5), {'slope'}, F, ...
        {'shaft_slope'}
    'shafthub', struct('T_Nm', 8000), {'spline_pressure', 'spline_shaft_shear'}, F, ...
        {'shafthub_spline_pressure', 'shafthub_spline_shaft_shear'}
    'shafthub', struct('T_Nm', 4000, 'Ls_mm', 10), {'spline_tooth_shear'}, F, ...
        {'shafthub_spline_tooth_shear'}
    'shafthub', struct('joint', 'key', 'T_Nm', 1500), {'key_hub', 'key_shaft', 'key_shear'}, F, ...
        {'shafthub_key_load', 'shafthub_key_load', 'shafthub_key_load'}
    'shafthub', struct('joint', 'press', 'es_um', 5, 'ei_um', 0), {'press_interference'}, F, ...
        {'shafthub_no_interference'}
    'shafthub', struct('joint', 'press', 'T_Nm', 5000), {'press_slip'}, F, ...
        {'shafthub_slip'}
    'shafthub', struct('joint', 'press', 'fit_shaft', 'x6', 'DAa_mm', 56, 'Re_MPa', 300), {'press_hub_stress'}, F, ...
        {'shafthub_hub_stress'}
    'shafthub', struct('joint', 'press', 'fit_shaft', 'x6', 'DIi_mm', 40, 'Re_MPa', 300), {'press_shaft_stress'}, F, ...
        {'shafthub_shaft_stress'}
    'bolt', struct('FA_N', 1e5), {'bolt_load', 'separation'}, F, ...
        {'bolt_overload', 'bolt_separation'}
    'bolt', struct('bolt_mode', 'flange'), {'slip'}, F, ...
        {'bolt_slip'}
    };
end

function C = ownFindings()
% The finding cases of the calculators that keep theirs in tests/+suitecase, in the rows
% of findingCases.
C = cell(0, 5);
for name = ownNames()
    own = caseOf(name{1}, 'findings', cell(0, 4));
    C = [C; repmat(name, size(own, 1), 1), own]; %#ok<AGROW>
end
end

function names = ownNames()
% The calculators of the catalog with a file of cases of their own.
C = calculators();
names = extractAfter({C.id}, '.');
names = names(cellfun(@(n) isfile(caseFile(n)), names));
end

function x = caseOf(name, field, default)
% A field of the cases of calculator name (tests/+suitecase/<name>.m), default when the
% calculator has no such file or the file does not give the field.
x = default;
if isfile(caseFile(name))
    c = feval(['suitecase.' name]);
    if isfield(c, field)
        x = c.(field);
    end
end
end

function file = caseFile(name)
file = fullfile(repoRoot(), 'tests', '+suitecase', [name '.m']);
end

function modes = modesOf(tc, name, S)
% The choices of calculator name that select which inputs it uses: those of MODES or of
% its own cases, otherwise every choice of its page S.
if isfield(tc.MODES, name)
    modes = tc.MODES.(name);
else
    every = {S.inputs(strcmp({S.inputs.type}, 'choice')).id};
    modes = reshape(caseOf(name, 'modes', every), 1, []);
end
end

function sets = moreModesOf(tc, name)
% The modes of calculator name that are no choice: a cell of structs by input id.
if isfield(tc.MORE_MODES, name)
    sets = tc.MORE_MODES.(name);
elseif strcmp(name, 'torsion')              % the torque ripple counts only for a part with a strength
    in = gbd.calc.defaults(gbd.calc.torsion.spec());
    in.links.Ta_Nm(:) = 500;
    sets = {struct('links', in.links)};
else
    sets = reshape(caseOf(name, 'more_modes', {}), 1, []);
end
end

function C = calculators()
% The calculators of the catalog: the tools of the groups calc, advanced and production
% whose page is the standard one.
T = gbd.tools.catalog();
C = T(ismember({T.group}, {'calc', 'advanced', 'production'}) & ~cellfun(@isempty, {T.calc}));
end

function out = tryCompute(tc, e, S, mode, id, value, what)
% The output of calculator e with the defaults, the mode's choices and input id set to
% value; [] (after a failed verification) when compute throws or the output is invalid.
in = gbd.calc.defaults(S);
for f = reshape(fieldnames(mode), 1, [])
    in.(f{1}) = mode.(f{1});
end
in.(id) = value;
out = [];
try
    o = e.compute(in);
catch err
    tc.verifyFail(sprintf('%s: compute threw %s (%s)', what, err.identifier, err.message));
    return
end
try
    gbd.calc.validateOut(o, S);
catch err
    tc.verifyFail(sprintf('%s: %s', what, err.message));
    return
end
out = o;
end

function sets = modeSets(S, modes)
% Each value of each mode choice of S other than its default, one at a time: a cell of
% structs by input id.
sets = {};
for m = modes
    d = S.inputs(strcmp({S.inputs.id}, m{1}));
    for c = reshape(d.choices, 1, [])
        if ~strcmp(c{1}, d.default)
            sets{end + 1} = struct(m{1}, c{1}); %#ok<AGROW>
        end
    end
end
end

function [values, invalid] = badValues(d, numbers)
% The bad values tried on input d and which of them are invalid for it: every value of a
% required input that is empty, not finite or outside [lo, hi]; an optional number
% (default []) may be left empty.
switch d.type
    case 'number'
        values = numbers;
        invalid = true(1, numel(values));
        for k = 1:numel(values)
            x = values{k};
            if isempty(x)
                invalid(k) = ~isempty(d.default);
            elseif isfinite(x)
                invalid(k) = (~isempty(d.lo) && x < d.lo) || (~isempty(d.hi) && x > d.hi);
            end
        end
        % an optional number is not required: only that nothing throws is tried
        invalid = invalid & ~isempty(d.default);
    case 'choice'
        values = {'yok_boyle'};
        invalid = true;
    case 'table'
        t = d.default;
        none = t([], :);
        nan1 = t;
        nan1{1, find(varfun(@isnumeric, t, 'OutputFormat', 'uniform'), 1)} = NaN;     % a cell of numbers
        values = {none, nan1};
        invalid = [true true];
end
end

function s = describe(x)
% A bad value in a message.
if istable(x)
    s = sprintf('table %dx%d', height(x), width(x));
elseif ischar(x)
    s = ['''' x ''''];
else
    s = mat2str(x);
end
end

function keys = choiceKeys(name)
% The dictionary keys of the choices of calculator name: choice_<id>_<value>.
keys = {};
if strcmp(name, 'calc')
    return
end
C = calculators();
S = C(strcmp(extractAfter({C.id}, '.'), name)).calc();
for d = reshape(S.inputs(strcmp({S.inputs.type}, 'choice')), 1, [])
    keys = [keys, strcat('choice_', d.id, '_', d.choices(:)')]; %#ok<AGROW>
end
end

function files = mFiles(folder)
% Every .m file under folder, its subfolders included: a column cellstr of full paths.
list = dir(fullfile(folder, '**', '*.m'));
files = fullfile({list.folder}, {list.name})';
end

function code = codeOf(file)
% The text of an .m file without its comment lines and comment blocks.
lines = splitlines(string(fileread(file)));
keep = true(size(lines));
block = false;
for k = 1:numel(lines)
    t = strtrim(lines(k));
    if t == "%{"
        block = true;
    end
    keep(k) = ~block && ~startsWith(t, '%');
    if t == "%}"
        block = false;
    end
end
code = char(strjoin(lines(keep), newline));
end

function tf = isDate(s)
% Whether s is a date yyyy-MM-dd.
s = char(s);
tf = ~isempty(regexp(s, '^\d{4}-\d{2}-\d{2}$', 'once'));
if tf
    try
        tf = strcmp(char(datetime(s, 'InputFormat', 'yyyy-MM-dd', 'Format', 'yyyy-MM-dd')), s);
    catch
        tf = false;
    end
end
end

function root = repoRoot()
% The folder of the repository (this file is in tests/).
root = fileparts(fileparts(mfilename('fullpath')));
end

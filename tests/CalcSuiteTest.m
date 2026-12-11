classdef CalcSuiteTest < matlab.unittest.TestCase
    %CALCSUITETEST The calculation group as a whole: the seven calculators listed in the
    %   catalog with their fixed handles, each page definition valid, no calculator thrown
    %   off by a bad input of any field, every page opened from the catalog in a hidden
    %   window, computed and fed from the study's design, no function called by its name,
    %   the sources of the data files, and the calculators' dictionaries.

    properties (Constant)
        % the calculators in menu order
        NAMES = {'gearpair', 'planetary', 'bearing', 'plainbearing', 'shaft', 'shafthub', 'bolt'}
        % the choices of each calculator that select which inputs it uses (its modes); the
        % shaft's method has one value, its model selects the overhang
        MODES = struct('gearpair', {{'root_method'}}, 'planetary', {{}}, 'bearing', {{'brg_mode'}}, ...
            'plainbearing', {{'pb_feed'}}, 'shaft', {{'shaft_method', 'shaft_model'}}, ...
            'shafthub', {{'joint'}}, 'bolt', {{'bolt_mode', 'friction_class'}})
        % modes that are no choice: the gear pair computes its backlash when both tooth
        % thickness deviations are given (those of the gear pair test's backlash case)
        MORE_MODES = struct('gearpair', {{struct('Asn1_mm', -0.05, 'Asn2_mm', -0.05)}})
        % the bad values of a number input
        BAD_NUMBERS = {[], NaN, Inf, -1e12, 1e12}
        % words of the writing process that no text of a calculator holds, built from
        % pieces so that this file holds none of them
        PROCESS_WORDS = {['Ta' 'sk'], ['Review' ' Fo' 'cus'], ['incele' 'yici'], ['kontrol' 'ör'], ...
            ['review' 'er'], ['control' 'ler'], '§'}
    end

    methods (Test)

        function testCatalogListsTheSevenCalculators(tc)
            T = gbd.tools.catalog();
            C = T(strcmp({T.group}, 'calc'));
            tc.assertEqual({C.id}, strcat('calc.', tc.NAMES));
            for k = 1:numel(C)
                name = tc.NAMES{k};
                tc.verifyEqual(func2str(C(k).calc), ['gbd.calc.' name '.spec'], C(k).id);
                tc.verifyEqual(func2str(C(k).compute), ['gbd.calc.' name '.compute'], C(k).id);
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
                name = e.id(numel('calc.') + 1:end);
                modes = modeSets(S, tc.MODES.(name));
                if isfield(tc.MORE_MODES, name)
                    modes = [modes, tc.MORE_MODES.(name)]; %#ok<AGROW>
                end
                for d = reshape(S.inputs, 1, [])
                    [values, invalid] = badValues(d, tc.BAD_NUMBERS);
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
                'bolt_friction.csv', 'bolt_classes.csv'}];
            tc.verifyGreaterThan(numel(list), 0, 'the bearing tables');
            for n = names
                T = gbd.lib.readLibrary(fullfile(data, n{1}), {});
                tc.assertTrue(all(ismember({'source_url', 'read_date'}, T.Properties.VariableNames)), n{1});
                tc.verifyGreaterThan(height(T), 0, n{1});
                for r = 1:height(T)
                    what = sprintf('%s row %d', n{1}, r);
                    url = char(T.source_url(r));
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

        function testCalculatorDictionaries(tc)
            folder = fullfile(repoRoot(), 'data', 'strings');
            for name = [{'calc'}, tc.NAMES]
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

function C = calculators()
% The calculators of the catalog.
T = gbd.tools.catalog();
C = T(strcmp({T.group}, 'calc'));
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
        nan1{1, 1} = NaN;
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
specs = struct('gearpair', @gbd.calc.gearpair.spec, 'planetary', @gbd.calc.planetary.spec, ...
    'bearing', @gbd.calc.bearing.spec, 'plainbearing', @gbd.calc.plainbearing.spec, ...
    'shaft', @gbd.calc.shaft.spec, 'shafthub', @gbd.calc.shafthub.spec, 'bolt', @gbd.calc.bolt.spec);
S = specs.(name)();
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

classdef NotationTest < matlab.unittest.TestCase
    %NOTATIONTEST The notation of what a user reads, in both languages: a symbol never
    %   with an underscore (S<sub>H</sub> in HTML, SH in plain text: gbd.ui.sym), an
    %   infinite value never the text Inf but ∞ with its reason (gbd.ui.fmt,
    %   gbd.ui.valueText), and the check of such a value not evaluated, its reason naming
    %   the cause (gbd.ui.notEvaluated). The helpers first; then the guard over the
    %   calculator tools: the rows of their dictionaries, the symbols of their pages and
    %   results, and every text their pages show with the defaults and with a load of
    %   zero (notationLeaks over visibleTexts and the drawings).
    %
    %   To guard another part of the app, add its dictionaries to DICTIONARIES (a path
    %   under data without .csv: 'strings' is data/strings.csv, 'strings/design' a file
    %   of data/strings) and a method that collects the texts it shows and checks them
    %   with notationLeaks.

    properties (Constant)
        % the dictionaries of the calculator tools and of their pages, each a path under
        % data without .csv
        DICTIONARIES = {'strings/calc', 'strings/page', 'strings/export', 'strings/tools', ...
            'strings/value', 'strings/gearpair', 'strings/planetary', 'strings/bearing', ...
            'strings/plainbearing', 'strings/shaft', 'strings/shafthub', 'strings/bolt'}
        % the rows that are TeX, drawn typeset and never as plain text: the formula lines
        % (images) and the axis labels of the drawings (the TeX interpreter)
        TEX_ROWS = '_formula_\d+$|_fig_ylabel$'
    end

    methods (Test)

        % ---- the helpers
        function testSymbolForms(tc)
            % HTML: real subscripts; plain text: the ISO 6336 form, no underscore
            pairs = {
                'S_H',            'S<sub>H</sub>',          'SH'
                'S_F',            'S<sub>F</sub>',          'SF'
                'z_s',            'z<sub>s</sub>',          'zs'
                'm_n',            'm<sub>n</sub>',          'mn'
                'n_f',            'n<sub>f</sub>',          'nf'
                'S_{H,min}',      'S<sub>H,min</sub>',      'SH,min'
                'S_H,min',        'S<sub>H,min</sub>',      'SH,min'
                '\sigma_H',       'σ<sub>H</sub>',          'σH'
                'epsilon_alpha',  'ε<sub>α</sub>',          'εα'
                '\varepsilon_\alpha', 'ε<sub>α</sub>',      'εα'
                'K_\varphi',      'K<sub>φ</sub>',          'Kφ'
                '\vartheta_A',    'θ<sub>A</sub>',          'θA'
                'L_{10}',         'L<sub>10</sub>',         'L10'
                'd_2',            'd<sub>2</sub>',          'd2'
                'x^2',            'x<sup>2</sup>',          'x²'
                '10^{-6}',        '10<sup>-6</sup>',        '10⁻⁶'
                '\tau_{eq}',      'τ<sub>eq</sub>',         'τeq'
                'beta_b',         'β<sub>b</sub>',          'βb'
                'n_prop_rpm',     'n<sub>prop</sub>',       'nprop'       % a parameter id
                'SH_min',         'S<sub>H,min</sub>',      'SH,min'
                'M_{tip,max}',    'M<sub>tip,max</sub>',    'Mtip,max'
                '\rightarrow',    '→',                      '→'
                '\circ',          '°',                      '°'
                'x_2 \pm x_1',    'x<sub>2</sub> ± x<sub>1</sub>', 'x2 ± x1'     % TeX keeps its subscripts
                '\mu_G = \mu_K',  'μ<sub>G</sub> = μ<sub>K</sub>', 'μG = μK'
                '',               '',                       ''
                };
            for k = 1:size(pairs, 1)
                tc.verifyEqual(gbd.ui.sym(pairs{k, 1}, 'html'), pairs{k, 2}, pairs{k, 1});
                tc.verifyEqual(gbd.ui.sym(pairs{k, 1}, 'plain'), pairs{k, 3}, pairs{k, 1});
                tc.verifyEqual(gbd.ui.symbolText(pairs{k, 1}), pairs{k, 3}, pairs{k, 1});
            end
            % a word that only holds the name of a letter stays a word
            tc.verifyEqual(gbd.ui.sym('theta_A', 'plain'), 'θA');
            tc.verifyEqual(gbd.ui.sym('F_{key}', 'plain'), 'Fkey');
            tc.verifyError(@() gbd.ui.sym('S_H', 'tex'), 'gbd:ui:sym');
        end

        function testInfinityIsNeverInf(tc)
            tc.verifyEqual(gbd.ui.fmt(Inf, 'tr'), '∞');
            tc.verifyEqual(gbd.ui.fmt(-Inf, 'en'), '-∞');
            tc.verifyEqual(gbd.ui.fmt([1.5 Inf], 'tr'), '[1,5 ∞]');
            % the value as a reader sees it: ∞ with its reason, from the dictionary
            v = @(x, lang, varargin) gbd.ui.valueText(x, lang, varargin{:});
            tc.verifyEqual(v(Inf, 'tr', 'Cause', 'zero_load'), '∞ (yük sıfır)');
            tc.verifyEqual(v(Inf, 'en', 'Cause', 'zero_load'), '∞ (zero load)');
            tc.verifyEqual(v(Inf, 'tr', 'Cause', 'zero_load', 'Unit', 'h'), '∞ h (yük sıfır)');
            tc.verifyEqual(v(Inf, 'tr'), '∞ (sınırsız)');
            tc.verifyEqual(v(Inf, 'en'), '∞ (unbounded)');
            % a -Inf is never explained by a zero load
            tc.verifyEqual(v(-Inf, 'tr', 'Cause', 'zero_load'), '-∞ (sınırsız)');
            tc.verifyEqual(v(-Inf, 'en', 'Cause', 'zero_load'), '-∞ (unbounded)');
            tc.verifyEqual(v([2 Inf], 'en', 'Cause', 'zero_load'), '[2 ∞] (zero load)');
            % a finite value, or none, as gbd.ui.fmt writes it
            tc.verifyEqual(v(1703.5, 'tr', 'Cause', 'zero_load'), '1.703,5');
            tc.verifyEqual(v(1.25, 'en', 'Unit', 'MPa'), '1.25 MPa');
            tc.verifyEqual(v(NaN, 'en'), 'NaN');
            tc.verifyError(@() v(Inf, 'tr', 'Cause', 'none'), 'gbd:ui:cause');
            % the guard knows an ∞ with its reason from one without
            tc.verifyEmpty(notationLeaks('S: ∞ (yük sıfır); L = ∞ h (zero load); sınırsız (∞).'));
            tc.verifyEqual(notationLeaks('s = ∞. L = ∞ h, S_H = Inf'), {'∞', '∞', 'S_H', 'Inf'});
            tc.verifyEqual(notationLeaks('S = ∞ (SH)'), {'∞'});        % only a cause of the dictionary
            tc.verifyError(@() v(Inf, 'de'), 'gbd:ui:lang');
        end

        function testResultCauseAndHeadline(tc)
            % one rule for the page and its exports: the cause from out.zero_load, the
            % main value with its unit, ∞ with its reason, or the word of its state
            h = struct('label_tr', 'L', 'label_en', 'L', 'value', 12.5, 'unit', 'h', 'state', 'pass');
            out = struct('headline', h);
            tc.verifyEqual(gbd.ui.resultCause(out), 'unbounded');      % no flag
            out.zero_load = true;
            [cause, text] = gbd.ui.resultCause(out, 'tr');
            tc.verifyEqual({cause, text}, {'zero_load', '12,5 h'});
            out.headline.value = Inf;
            out.headline.state = 'not_evaluated';
            [~, text] = gbd.ui.resultCause(out, 'en');
            tc.verifyEqual(text, '∞ h (zero load)');
            out.zero_load = false;
            [~, text] = gbd.ui.resultCause(out, 'tr');
            tc.verifyEqual(text, '∞ h (sınırsız)');
            out.headline.value = NaN;
            [~, text] = gbd.ui.resultCause(out, 'en');
            tc.verifyEqual(text, gbd.ui.str('page_state_not_evaluated', 'en'));
            % the value as a reader sees it keeps the digits asked for
            tc.verifyEqual(gbd.ui.valueText([1.23456789 Inf], 'en', 'Significant', 10), ...
                '[1.23456789 ∞] (unbounded)');
        end

        function testCheckOfInfinityIsNotEvaluated(tc)
            % the rule in one place: an infinite value or limit has nothing to compare
            tc.verifyEqual(gbd.ui.notEvaluated([1.4 1.2]), {});
            tc.verifyEqual(gbd.ui.notEvaluated([NaN 1.2]), {});        % NaN has its own reason
            zero = {gbd.ui.str('value_reason_zero_load', 'tr'), gbd.ui.str('value_reason_zero_load', 'en')};
            open = {gbd.ui.str('value_reason_unbounded', 'tr'), gbd.ui.str('value_reason_unbounded', 'en')};
            tc.verifyEqual(gbd.ui.notEvaluated([Inf 1.2], 'zero_load'), zero);
            tc.verifyEqual(gbd.ui.notEvaluated([Inf 1.2]), open);
            tc.verifyEqual(gbd.ui.notEvaluated([-Inf 1.2], 'zero_load'), open);
            tc.verifyEqual(gbd.ui.notEvaluated([5 Inf], 'unbounded'), open);
            for r = [zero, open]
                tc.verifyEmpty(notationLeaks(r{1}), r{1});
            end
            % the zero-load reason also fits a zero stress (shaft-hub), so names no ∞
            tc.verifySubstring(open{1}, '∞');
            tc.verifyError(@() gbd.ui.notEvaluated(Inf, 'load'), 'gbd:ui:cause');
            % the calculators' check builder: never passed or failed
            L = {'Güvenlik', 'Safety'};
            for sense = {'min', 'max'}
                c = gbd.calc.shared.limitCheck('S', L, Inf, 1.2, '–', sense{1}, {}, true);
                tc.verifyEqual(c.state, 'not_evaluated', sense{1});
                tc.verifyEqual(c.value, Inf, sense{1});
                tc.verifyEqual({c.reason_tr, c.reason_en}, zero, sense{1});
                c = gbd.calc.shared.limitCheck('S', L, -Inf, 1.2, '–', sense{1}, {}, true);
                tc.verifyEqual(c.state, 'not_evaluated', sense{1});
                tc.verifyEqual({c.reason_tr, c.reason_en}, open, sense{1});
            end
            c = gbd.calc.shared.limitCheck('S', L, 2, Inf, '–', 'max', {});
            tc.verifyEqual({c.state, c.reason_en}, {'not_evaluated', open{2}});
            % an infinite limit is unbounded, whatever the load
            c = gbd.calc.shared.limitCheck('S', L, 2, Inf, '–', 'max', {}, true);
            tc.verifyEqual({c.state, c.reason_en}, {'not_evaluated', open{2}});
            % the one mapping of the zero load to its cause
            tc.verifyEqual(gbd.ui.causeOf(true), 'zero_load');
            tc.verifyEqual(gbd.ui.causeOf(false), 'unbounded');
        end

        % ---- the calculator tools
        function testCalculatorDictionaries(tc)
            % every text of the calculators' dictionaries, the TeX rows aside
            root = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data');
            for name = tc.DICTIONARIES
                file = fullfile(root, [strrep(name{1}, '/', filesep) '.csv']);
                tc.assertTrue(isfile(file), file);
                T = gbd.lib.readLibrary(file, {});
                for k = 1:height(T)
                    id = char(T.id(k));
                    if ~isempty(regexp(id, tc.TEX_ROWS, 'once'))
                        continue
                    end
                    for lang = {'tr', 'en'}
                        text = char(T.(lang{1})(k));
                        tc.verifyEmpty(notationLeaks(text), sprintf('%s.csv %s (%s): %s', ...
                            name{1}, id, lang{1}, text));
                    end
                end
            end
        end

        function testCalculatorSymbols(tc)
            % the symbol of every input and every result row, in both forms
            for e = calculators()
                S = e.calc();
                symbols = {S.inputs.symbol};
                for c = zeroLoadCases(e.id)
                    out = e.compute(inputsOf(S, c.set));
                    symbols = [symbols, {out.rows.symbol}]; %#ok<AGROW>
                end
                for s = unique(symbols)
                    html = gbd.ui.sym(s{1}, 'html');
                    plain = gbd.ui.sym(s{1}, 'plain');
                    what = sprintf('%s %s', e.id, s{1});
                    tc.verifyEmpty(notationLeaks(textOf(html)), [what ': ' html]);
                    tc.verifyEmpty(regexp(plain, '[_\\{}<>]', 'once'), [what ': ' plain]);
                end
            end
        end

        function testBearingSelectionWithoutStaticLoad(tc)
            % a load spectrum but no static load: the selection stands on the rest, its
            % static criterion not evaluated and said so, never passed
            S = gbd.calc.bearing.spec();
            out = gbd.calc.bearing.compute(inputsOf(S, struct('Fr0_N', 0, 'Fa0_N', 0)));
            gbd.calc.validateOut(out, S);
            note = {gbd.ui.str('bearing_static_unjudged', 'tr'), gbd.ui.str('bearing_static_unjudged', 'en')};
            c = out.checks(strcmp({out.checks.id}, 'candidates'));
            tc.verifyEqual(c.state, 'pass');
            tc.verifySubstring(c.reason_en, note{2});
            c = out.checks(strcmp({out.checks.id}, 'static'));
            tc.verifyEqual({c.state, c.value}, {'not_evaluated', Inf});
            rows = out.rows(startsWith({out.rows.id}, 'cand_'));
            tc.assertNotEmpty(rows);
            for r = rows
                tc.verifySubstring(r.method_tr, note{1}, r.id);
                tc.verifySubstring(r.method_en, note{2}, r.id);
            end
            tc.verifyTrue(isfinite(out.headline.value));
        end

        function testCalculatorPagesShowNoUnderscoreOrInf(tc)
            % every text each calculator page shows, with the defaults and with a load of
            % zero, in both languages; a zero load that leaves a value unbounded shows it
            % as ∞ with its reason, its check not evaluated
            ctx = StubContext();
            fig = uifigure('Visible', 'off', 'Position', [60 60 1280 860]);
            tc.addTeardown(@() delete(fig));
            g = uigridlayout(fig, [1 1], 'Padding', [0 0 0 0]);
            for e = calculators()
                panel = uipanel(g, 'BorderType', 'none');
                P = gbd.tools.CalcPage(panel, ctx, e);
                for c = zeroLoadCases(e.id)
                    ctx.Lang = 'tr';
                    relabel(P);
                    in = inputsOf(P.Spec, c.set);
                    for f = reshape(fieldnames(in), 1, [])
                        setInput(P, f{1}, in.(f{1}));
                    end
                    compute(P);
                    what = sprintf('%s, %s', e.id, c.name);
                    tc.assertNotEmpty(P.Out, what);
                    gbd.calc.validateOut(P.Out, P.Spec);
                    tc.verifyEqual(P.Out.zero_load, c.zero, [what ': zero_load']);
                    for lang = {'tr', 'en'}
                        ctx.Lang = lang{1};
                        relabel(P);
                        [plain, tex] = figureTexts(P.Root);
                        texts = [visibleTexts(P.Root), plain];
                        for t = texts
                            tc.verifyEmpty(notationLeaks(t{1}), sprintf('%s (%s): %s', what, lang{1}, t{1}));
                        end
                        % a TeX text typesets its underscores; its Inf and ∞ are as shown
                        for t = tex
                            found = notationLeaks(t{1});
                            found = found(cellfun(@isempty, strfind(found, '_')));
                            tc.verifyEmpty(found, sprintf('%s (%s, TeX): %s', what, lang{1}, t{1}));
                        end
                        texts = [texts, tex]; %#ok<AGROW>
                        shown = strjoin(texts, ' | ');
                        mark = ['∞ (' gbd.ui.str('value_cause_zero_load', lang{1}) ')'];
                        if c.infinite
                            tc.verifySubstring(shown, mark, [what ' (' lang{1} ')']);
                        else
                            tc.verifyFalse(contains(shown, '∞'), [what ' (' lang{1} '): ' shown]);
                        end
                    end
                    % an infinite value is never judged, nor what rests on one
                    for k = find(arrayfun(@(x) any(isinf([x.value(:); x.limit(:)])), P.Out.checks))
                        tc.verifyEqual(P.Out.checks(k).state, 'not_evaluated', [what ': ' P.Out.checks(k).id]);
                    end
                    for id = c.unjudged
                        k = strcmp({P.Out.checks.id}, id{1});
                        tc.verifyEqual({P.Out.checks(k).state}, {'not_evaluated'}, [what ': ' id{1}]);
                    end
                    if ~isempty(c.unjudged)     % the headline rests on them too
                        tc.verifyNotEqual(P.Out.headline.state, 'pass', [what ': headline']);
                    end
                end
                delete(panel);
            end
        end
    end
end

function C = zeroLoadCases(id)
% The cases of calculator id: its defaults, then each load of zero. Each has a name, the
% inputs set over the defaults (a struct; the text 'zero' empties the loads of a table),
% whether the load is zero (out.zero_load), whether a value is then infinite, and the
% checks that rest on an infinite value and must not be judged.
none = struct();
switch id
    case 'calc.gearpair'
        C = {'T1 = 0', struct('T1_Nm', 0), true, true, {}};
    case 'calc.planetary'
        C = {'Ts = 0', struct('Ts_Nm', 0), true, true, {}};
    case 'calc.bearing'
        C = {'no load (selection)', struct('load_spectrum', 'zero', 'Fr0_N', 0, 'Fa0_N', 0), ...
                true, true, {'candidates'}
            'no load (check)', struct('brg_mode', 'check', 'load_spectrum', 'zero', 'Fr0_N', 0, ...
                'Fa0_N', 0), true, true, {}
            'no static load', struct('brg_mode', 'check', 'Fr0_N', 0, 'Fa0_N', 0), true, true, {}
            'no static load (selection)', struct('Fr0_N', 0, 'Fa0_N', 0), true, true, {}};
    case 'calc.plainbearing'
        C = cell(0, 5);                 % its load is at least 1 N
    case 'calc.shaft'
        C = {'no load', struct('T_Nm', 0, 'Malt_Nm', 0, 'Fa_N', 0, 'Fr_N', 0, 'Tlim_Nm', 0, ...
            'Mlim_Nm', 0, 'Falim_N', 0), true, true, {}};
    case 'calc.shafthub'
        C = {'spline, T = 0', struct('T_Nm', 0), true, false, {}
            'key, T = 0', struct('joint', 'key', 'T_Nm', 0), true, false, {}
            'press fit, T = 0', struct('joint', 'press', 'T_Nm', 0), true, false, {}};
    case 'calc.bolt'
        C = {'FA = 0', struct('FA_N', 0), true, false, {}
            'flange, T = 0', struct('bolt_mode', 'flange', 'FA_N', 0, 'Tf_Nm', 0), true, false, {}};
    otherwise
        C = cell(0, 5);
end
C = [{'defaults', none, false, false, {}}; C];
C = cell2struct(C, {'name', 'set', 'zero', 'infinite', 'unjudged'}, 2).';
end

function in = inputsOf(S, set)
% The defaults of S with the inputs of set written over them; 'zero' for a table
% empties its loads (the columns other than the time share).
in = gbd.calc.defaults(S);
for f = reshape(fieldnames(set), 1, [])
    v = set.(f{1});
    if ischar(v) && strcmp(v, 'zero')
        v = in.(f{1});
        loads = setdiff(v.Properties.VariableNames, {'share_pct'});
        for name = loads
            v.(name{1})(:) = 0;
        end
    end
    in.(f{1}) = v;
end
end

function [plain, tex] = figureTexts(root)
% The texts of the drawings under root (titles, axis labels, tick labels, text objects):
% plain, those written as they are (interpreter 'none'), and tex, those typeset (an
% underscore there a subscript, so only their Inf and ∞ count).
plain = {};
tex = {};
for ax = reshape(findall(root, 'Type', 'axes'), 1, [])
    parts = [{ax.Title, ax.XLabel, ax.YLabel}, num2cell(reshape(findall(ax, 'Type', 'text'), 1, []))];
    for h = parts
        t = reshape(cellstr(h{1}.String), 1, []);
        if strcmp(h{1}.Interpreter, 'none')
            plain = [plain, t]; %#ok<AGROW>
        else
            tex = [tex, t]; %#ok<AGROW>
        end
    end
    ticks = [reshape(cellstr(ax.XTickLabel), 1, []), reshape(cellstr(ax.YTickLabel), 1, [])];
    if strcmp(ax.TickLabelInterpreter, 'none')
        plain = [plain, ticks]; %#ok<AGROW>
    else
        tex = [tex, ticks]; %#ok<AGROW>
    end
end
plain = plain(~cellfun(@isempty, plain));
tex = tex(~cellfun(@isempty, tex));
end

function C = calculators()
% The calculators of the catalog.
T = gbd.tools.catalog();
C = T(strcmp({T.group}, 'calc'));
end

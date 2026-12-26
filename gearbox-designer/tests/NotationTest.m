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
    %   The design side next: the rows of its dictionaries as they are shown (through
    %   gbd.ui.prose for PROSE_ROWS, as written for the others), and for each shipped
    %   example and the edge cases (designCases: no design with the axis offset asked for, the
    %   smallest loads, a flat rating, two runs whose warnings carry symbols) every text
    %   a reader sees of the run in both languages: each trace entry as the trace page
    %   and the report draw it (gbd.report.entryHtml), the HTML report
    %   (gbd.report.writeHtml) with its design-warnings section, the result page
    %   (card, tables, warnings), the trace tree, the comparison of the architectures,
    %   the history rows and the design sheets of the workbook in both languages; then
    %   the Validation, FEA, 3-D view and Engine pages and the status line as they show
    %   their texts, and an infinite trace value through the entry, the report, the
    %   workbook and the tree. Besides notationLeaks, none of them names a parameter id
    %   (rawIds), a code name of the app or a step of the trace by its id (stepLeaks);
    %   a file named in a note is a citation, set in code font in HTML (left out
    %   before the check).
    %
    %   To guard another part of the app, add its dictionaries to DICTIONARIES (a path
    %   under data without .csv: 'strings' is data/strings.csv, 'strings/design' a file
    %   of data/strings) and a method that collects the texts it shows and checks them
    %   with notationLeaks.

    properties (TestParameter)
        Lang = {'tr', 'en'}
        Part = struct('first', 1, 'second', 2, 'third', 3)
        Shown = {'beside', 'engine', 'status'}      % the pages of testDesignPagesAsShown
    end

    properties (Constant)
        % the dictionaries of the calculator tools and of their pages, each a path under
        % data without .csv
        DICTIONARIES = {'strings/calc', 'strings/page', 'strings/export', 'strings/tools', ...
            'strings/value', 'strings/gearlife', 'strings/gearpair', 'strings/planetary', 'strings/bearing', ...
            'strings/plainbearing', 'strings/shaft', 'strings/shafthub', 'strings/bolt', ...
            'strings/efficiency', 'strings/fits', 'strings/gdt', 'strings/stack', ...
            'strings/lube', 'strings/near', 'strings/statuspage', 'strings/stored', 'strings/sensitivity', 'strings/size', 'strings/advanced', 'strings/accept', ...
            'strings/accessorypage', 'strings/terms', 'strings/agb', 'strings/agblist', 'strings/agbpage', ...
            'strings/agbsite', 'strings/agbstep', 'strings/agbtrain', 'strings/ansyspack', 'strings/audit', 'strings/cad', ...
            'strings/cadagb', ...
            'strings/cadassembly', 'strings/cadbatch', 'strings/cadbom', 'strings/cadcompare', ...
            'strings/caddrill', 'strings/cadedit', 'strings/cadexport', 'strings/cadgear', 'strings/cadjob', ...
            'strings/cadlink', 'strings/cadmaterial', 'strings/cadnumbering', 'strings/cadoil', ...
            'strings/cadpages', 'strings/cadplan', 'strings/cadrun', 'strings/cadshaft', 'strings/cadstage', 'strings/calcdoc', ...
            'strings/blade', 'strings/storyblade', 'strings/carrierfea', 'strings/cost', 'strings/cutplan', 'strings/dataset', ...
            'strings/compare', 'strings/comparepage', 'strings/dfm', 'strings/diff', 'strings/diffwords', 'strings/goal', 'strings/doc', ...
            'strings/drwcheck', 'strings/drwmodel', 'strings/width', ...
            'strings/drwsheet', 'strings/drwtitle', 'strings/drwtol', 'strings/expansion', 'strings/film', 'strings/flowpack', ...
            'strings/heat', 'strings/housingfea', 'strings/housingtherm', 'strings/input', 'strings/ladder', ...
            'strings/inspection', 'strings/library', 'strings/maint', 'strings/maintdoc', ...
            'strings/maintlimits', 'strings/maintpage', 'strings/materials', 'strings/noise', ...
            'strings/package', 'strings/pagedoc', 'strings/prodoutput', ...
            'strings/prodpage', 'strings/prodreport', 'strings/prodsheet', 'strings/production', ...
            'strings/prodviews', ...
            'strings/project', 'strings/readback', 'strings/route', 'strings/shell', ...
            'strings/sketchpage', 'strings/special', 'strings/storybearing', 'strings/storybolt', ...
            'strings/storycarrierfea', 'strings/storycutplan', 'strings/storyefficiency', ...
            'strings/storyfilm', 'strings/storyfits', 'strings/storygdt', 'strings/storygearpair', ...
            'strings/storyheat', 'strings/storyhousingfea', 'strings/storyhousingtherm', ...
            'strings/storylube', 'strings/storynoise', 'strings/storyplainbearing', 'strings/storyplanetary', ...
            'strings/storyshaft', 'strings/storyshafthub', 'strings/storyspecial', 'strings/storystack', ...
            'strings/storythermal', 'strings/storytoothfea', 'strings/storytorsion', ...
            'strings/therm', 'strings/thermal', 'strings/toothfea', 'strings/torsion', ...
            'strings/verdict', 'strings/drawpage', 'strings/failure'}
        % the dictionaries of the full check and of the goals that are still being written: each
        % is checked from the day its file is there
        COMING = {'strings/goal', 'strings/cure', ...
            'strings/auditpage', 'strings/goalpage'}
        % the rows that are TeX, drawn typeset and never as plain text: the formula lines
        % (images) and the axis labels of the drawings (the TeX interpreter)
        TEX_ROWS = '_formula_\d+$|_fig_ylabel$'
        % the dictionaries whose texts stand in the reports alone (gbd.report.doc) or in the
        % calculation steps (gbd.report.entryHtml: gearlife), which typeset their symbols
        DOCUMENTS = '^strings/(story\w+|verdict|pagedoc|calcdoc|gearlife)$'
        % the dictionaries of the design side
        DESIGN_DICTIONARIES = {'strings', 'strings/design', 'strings/mass', 'strings/arch', ...
            'strings/cause', 'strings/choice', 'strings/fea', 'strings/fig', ...
            'strings/fit', 'strings/flat', 'strings/group', 'strings/help', 'strings/html', ...
            'strings/label', 'strings/m3', 'strings/note', 'strings/owndata', 'strings/engdata', 'strings/part', 'strings/prefix', ...
            'strings/script', 'strings/src', 'strings/srcnote', 'strings/sum', 'strings/ui_arch', ...
            'strings/ui_card', 'strings/ui_fix', 'strings/ui_hist', ...
            'strings/ui_out', 'strings/ui_step', 'strings/val'}
        % the rows of the design dictionaries that keep their symbols in source form,
        % each shown only through gbd.ui.prose (the notes of the trace sources through
        % gbd.report.sourceText, the summary's safety line, the design warnings, the
        % guides' rule of a gear on its shaft, limit of M3 and notes on missing data); every
        % other row is shown
        % as it is written and is checked so
        PROSE_ROWS = '^(srcnote_\d+|fit_rule|fit_integral|m3_limit_stage1_step|sum_safety(_full)?_value|sum_hunt_none|sum_hunt_planet_none|design_warn_\w+|owndata_(shafts|bearings|critical)_\w+)$'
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
            tc.verifyEqual(gbd.ui.fmt(-Inf, 'en'), '−∞');
            tc.verifyEqual(gbd.ui.fmt([1.5 Inf], 'tr'), '[1,5 ∞]');
            % the value as a reader sees it: ∞ with its reason, from the dictionary
            v = @(x, lang, varargin) gbd.ui.valueText(x, lang, varargin{:});
            tc.verifyEqual(v(Inf, 'tr', 'Cause', 'zero_load'), '∞ (yük yok)');
            tc.verifyEqual(v(Inf, 'en', 'Cause', 'zero_load'), '∞ (no load)');
            tc.verifyEqual(v(Inf, 'tr', 'Cause', 'zero_load', 'Unit', 'h'), '∞ h (yük yok)');
            tc.verifyEqual(v(Inf, 'tr'), '∞ (sınırsız)');
            tc.verifyEqual(v(Inf, 'en'), '∞ (unbounded)');
            % a -Inf is never explained by a zero load
            tc.verifyEqual(v(-Inf, 'tr', 'Cause', 'zero_load'), '−∞ (sınırsız)');
            tc.verifyEqual(v(-Inf, 'en', 'Cause', 'zero_load'), '−∞ (unbounded)');
            tc.verifyEqual(v([2 Inf], 'en', 'Cause', 'zero_load'), '[2 ∞] (no load)');
            % the unit as the language writes it: a percent sign stands before the number in
            % Turkish and after its sign, a pure number has none
            tc.verifyEqual(v(Inf, 'tr', 'Unit', '%'), '%∞ (sınırsız)');
            tc.verifyEqual(v(Inf, 'tr', 'Cause', 'zero_load', 'Unit', '–'), '∞ (yük yok)');
            w = @(s, unit) {gbd.ui.withUnit(s, unit, 'tr'), gbd.ui.withUnit(s, unit, 'en')};
            tc.verifyEqual(w('14,5', '%'), {'%14,5', '14,5 %'});
            tc.verifyEqual(w('-14,5', '%'), {'-%14,5', '-14,5 %'});
            tc.verifyEqual(w('+5', '%'), {'+%5', '+5 %'});
            tc.verifyEqual(w('25', '°'), {'25°', '25°'});
            tc.verifyEqual(w('12', 'mm'), {'12 mm', '12 mm'});
            tc.verifyEqual([w('1,2', '–') w('1,2', '') w('1,2', '-')], repmat({'1,2'}, 1, 6));
            % a finite value, or none, as gbd.ui.fmt writes it
            tc.verifyEqual(v(1703.5, 'tr', 'Cause', 'zero_load'), '1.703,5');
            tc.verifyEqual(v(1.25, 'en', 'Unit', 'MPa'), '1.25 MPa');
            tc.verifyEqual(v(NaN, 'en'), 'NaN');
            tc.verifyError(@() v(Inf, 'tr', 'Cause', 'none'), 'gbd:ui:cause');
            % the guard knows an ∞ with its reason from one without
            tc.verifyEmpty(notationLeaks('S: ∞ (yük yok); L = ∞ h (no load); sınırsız (∞).'));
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
            tc.verifyEqual(text, ['∞ h (' gbd.ui.str('value_cause_zero_load', 'en') ')']);
            out.zero_load = false;
            [~, text] = gbd.ui.resultCause(out, 'tr');
            tc.verifyEqual(text, '∞ h (sınırsız)');
            out.headline.value = NaN;
            [~, text] = gbd.ui.resultCause(out, 'en');
            tc.verifyEqual(text, gbd.ui.str('page_state_not_evaluated', 'en'));
            % a percentage: the headline of tooth finite elements, of torsion with its limit
            out.headline.value = -14.53;
            [out.headline.unit, out.headline.state] = deal('%', 'pass');
            [~, ~, line] = gbd.ui.resultCause(out, 'tr');
            tc.verifyEqual(line, 'L: −%14,5');
            [~, ~, line] = gbd.ui.resultCause(out, 'en');
            tc.verifyEqual(line, 'L: −14.5 %');
            [out.headline.limit, out.headline.sense, out.headline.value] = deal(10, 'min', 11.7);
            [~, text] = gbd.ui.resultCause(out, 'tr');
            tc.verifyEqual(text, sprintf(gbd.ui.str('page_headline_min', 'tr'), '%11,7', '%10'));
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
            there = cellfun(@(n) isfile(fullfile(root, [n '.csv'])), tc.COMING);
            for name = [tc.DICTIONARIES, tc.COMING(there)]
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
                        if ~isempty(regexp(name{1}, tc.DOCUMENTS, 'once'))
                            text = gbd.ui.prose(text, 'plain');     % K_Hβ stands typeset there
                        end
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
                    % a subscript ends where it should: without braces (z_s + z_r)/N is read as
                    % one trace symbol and shows as (zs + z,r)/N
                    tc.verifyEmpty(regexp(html, '<sub>[^<]*[ +/()−-][^<]*</sub>', 'once'), [what ': ' plain]);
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

        % ---- the design side
        function testDesignDictionaries(tc)
            % every row of the design dictionaries as a reader sees it: no underscore, no
            % Inf, no parameter id, no code name. A row of PROSE_ROWS is shown through
            % gbd.ui.prose and is checked in its plain form, a source note through
            % gbd.report.sourceText first (as the report shows it); every other row is
            % checked as written, as the pages show it (the FEA page's run_step28.m is a
            % citation). The comments of the generated script are code.
            root = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data');
            for name = tc.DESIGN_DICTIONARIES
                T = gbd.lib.readLibrary(fullfile(root, [strrep(name{1}, '/', filesep) '.csv']), {});
                for k = 1:height(T)
                    id = char(T.id(k));
                    if ~isempty(regexp(id, tc.TEX_ROWS, 'once'))
                        continue
                    end
                    if startsWith(id, 'script_')       % comments of a MATLAB script: code
                        continue
                    end
                    for lang = {'tr', 'en'}
                        text = char(T.(lang{1})(k));
                        if ~isempty(regexp(id, tc.PROSE_ROWS, 'once'))
                            if startsWith(id, 'srcnote_')  % a source: as the trace shows it,
                                % in a source place, where a file of the T700 example is
                                % cited; its notation is checked
                                text = gbd.report.citationWords( ...
                                    gbd.report.sourceText(text, lang{1}), lang{1});
                            end
                            text = gbd.ui.prose(text, 'plain');   % an unknown id stays as written
                        end
                        verifyShown(tc, text, lang{1}, sprintf('%s.csv %s (%s)', name{1}, id, lang{1}));
                    end
                end
            end
        end

        function testDesignTexts(tc, Lang, Part)
            % every text of each run of designCases, a test for a third of them in each language:
            % together they take ten minutes, too long for one share of the suite
            fig = uifigure('Visible', 'off', 'Position', [60 60 1280 860]);
            tc.addTeardown(@() delete(fig));
            g = uigridlayout(fig, [1 2]);
            ctx = StubContext();
            result = gbd.tools.design.ResultPage(uipanel(g), ctx);
            trace = gbd.tools.design.TracePage(uipanel(g), ctx);
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            cases = designCases();
            for c = cases(Part:3:end)
                res = runOf(c);
                if ~isempty(c.ok)
                    tc.assertEqual(res.ok, c.ok, [c.name ': ' res.message]);
                end
                ctx.Result = res;
                steps = {res.trace.id};             % the ids of the run's traces
                for x = reshape(res.candidates, 1, [])
                    steps = [steps, {x.trace.id}]; %#ok<AGROW>
                end
                for lang = {Lang}
                    ctx.Lang = lang{1};
                    what = sprintf('%s (%s)', c.name, lang{1});
                    % the trace page and the report draw each entry alike
                    runs = [{res.trace}, arrayfun(@(x) x.trace, res.candidates, 'UniformOutput', false)];
                    for E = runs
                        E = reshape(E{1}, 1, []); %#ok<FXSET>
                        for k = 1:numel(E)
                            html = gbd.report.entryHtml(E(k), k, lang{1}, [], 'lang', 'Steps', {E.id}, ...
                                'OtherSteps', {res.trace.id});
                            verifyHtml(tc, html, lang{1}, [what ' ' E(k).id], steps);
                        end
                    end
                    % the report, its warnings in a section of their own
                    if c.report
                        % its figures as drawn (gbd.report.figures): the texts of each
                        % figure as it closes
                        setappdata(groot, 'NotationTestDrawn', {});
                        old = get(groot, 'DefaultFigureDeleteFcn');
                        set(groot, 'DefaultFigureDeleteFcn', @noteDrawn);
                        restore = onCleanup(@() set(groot, 'DefaultFigureDeleteFcn', old));
                        file = gbd.report.writeHtml(res, fullfile(folder, [c.name '_' lang{1}]), lang{1});
                        clear restore
                        drawn = getappdata(groot, 'NotationTestDrawn');
                        if res.ok                                       % a design draws
                            tc.verifyNotEmpty(drawn, [what ' figures']);
                        end
                        for d = drawn
                            for t = d{1}.plain
                                verifyShown(tc, t{1}, lang{1}, [what ' figure: ' t{1}], steps);
                            end
                            for t = d{1}.tex            % an underscore there is a subscript
                                tc.verifyEmpty(regexp(t{1}, '(?<![A-Za-z])-?Inf(?![A-Za-z])', 'match'), ...
                                    [what ' figure: ' t{1}]);
                            end
                        end
                        html = fileread(file);
                        verifyHtml(tc, html, lang{1}, [what ' report'], steps);
                        tc.verifyEqual(contains(html, 'id="design-warnings"'), ...
                            ~isempty(gbd.report.designWarnings(res)), [what ' report']);
                    end
                    % the result page, the trace tree, the comparison, the history
                    render(result, res, false);
                    render(trace, res, false);
                    relabel(result);
                    relabel(trace);
                    texts = [visibleTexts(result.Root), visibleTexts(trace.Root), ...
                        arrayfun(@(n) n.Text, reshape(findall(trace.Root, 'Type', 'uitreenode'), 1, []), ...
                        'UniformOutput', false)];
                    [t, ~, detail] = gbd.ui.architectureRows(res, lang{1});
                    texts = [texts, reshape(cellstr(table2cell(t)), 1, []), reshape(cellstr(detail), 1, []), ...
                        reshape(cellstr(table2cell(gbd.history.rows(historyOf(res), lang{1}))), 1, []), ...
                        gbd.ui.prose(gbd.report.summaryText(res, lang{1}), 'plain')];
                    for t = texts(~cellfun(@isempty, texts))
                        verifyShown(tc, t{1}, lang{1}, [what ': ' t{1}], steps);
                    end
                end
                % the design sheets of the workbook
                if c.report
                    for lang = {Lang}
                        file = gbd.report.writeWorkbook(fullfile(folder, [c.name '_' lang{1} '.xlsx']), res, [], lang{1});
                        for sheet = reshape(sheetnames(file), 1, [])
                            C = readcell(file, 'Sheet', sheet{1});
                            [C, sources] = withoutSources(C, lang{1});
                            for t = sources                 % a source place: its notation alone
                                tc.verifyEmpty(notationLeaks(t{1}), sprintf('%s workbook %s (%s): %s', ...
                                    c.name, sheet{1}, lang{1}, t{1}));
                            end
                            C = C(cellfun(@(x) ischar(x) || isstring(x), C));
                            for t = reshape(C, 1, [])
                                verifyShown(tc, char(t{1}), lang{1}, sprintf('%s workbook %s (%s): %s', ...
                                    c.name, sheet{1}, lang{1}, t{1}), steps);
                            end
                        end
                    end
                end
            end
        end

        function testDesignWarningSymbols(tc)
            % the symbols of the design warnings (gbd.report.designWarnings; the dictionary
            % keeps them in TeX form, C_{req}) as a reader sees them: subscripts in the
            % report (HTML), the ISO plain form on the result page (gbd.ui.prose plain)
            pins = struct('code', {'bearing_capacity', 'prop_moment'}, ...
                'html', {{'C<sub>req</sub>', 'C<sub>0,req</sub>', 'C<sub>0</sub> ='}, ...
                {'M<sub>alt</sub>', 'M<sub>lim</sub>', 'M<sub>1P</sub>'}}, ...
                'plain', {{'Creq =', 'C0,req =', 'C0 ='}, {'Malt =', 'Mlim =', 'M1P ='}});
            C = designCases();
            for j = 1:numel(pins)
                c = C(strcmp({C.name}, strrep(pins(j).code, '_', ' ')));
                W = gbd.report.designWarnings(runOf(c));
                W = W(strcmp({W.code}, pins(j).code));
                tc.assertNotEmpty(W, c.name);
                for lang = {'tr', 'en'}
                    what = sprintf('%s (%s)', c.name, lang{1});
                    text = [W(1).(['msg_' lang{1}]) ' ' W(1).(['action_' lang{1}])];
                    html = gbd.ui.prose(text, 'html');
                    plain = gbd.ui.prose(text, 'plain');
                    for p = pins(j).html
                        tc.verifySubstring(html, p{1}, what);
                    end
                    for p = pins(j).plain
                        tc.verifySubstring(plain, p{1}, what);
                    end
                    verifyHtml(tc, html, lang{1}, what);
                    verifyShown(tc, plain, lang{1}, what);
                end
            end
        end

        function testDesignPagesAsShown(tc, Shown)
            % the design pages beside the result and the trace, as they show their texts
            % (not their rows through gbd.ui.prose), in both languages: the Validation
            % page (all examples), the FEA page (each item and the results not shown), the
            % 3-D view (its caption and legend), the Engine page for each shipped example
            % and the study (its fields and every tooltip: the source of a value, the
            % field's name in the script, the formula of a derived value) and the status
            % line of the window after a run and after a failed one
            switch Shown
                case 'beside'
                    besideTheResult(tc);
                case 'engine'
                    enginePages(tc);
                case 'status'
                    statusLine(tc);
            end
        end
    end

    methods (Access = private)
        function besideTheResult(tc)
            % the Validation page, the FEA page and the 3-D view
            fig = uifigure('Visible', 'off', 'Position', [60 60 1280 860]);
            tc.addTeardown(@() delete(fig));
            ctx = StubContext();
            validation = gbd.tools.design.ValidationPage(uipanel(fig), ctx);
            fea = gbd.tools.design.FeaPage(uipanel(fig), ctx);
            view = gbd.tools.design.ViewPage(uipanel(fig), ctx);
            res = designCase('M1');
            ctx.Result = res;
            for lang = {'tr', 'en'}
                ctx.Lang = lang{1};
                relabel(validation);
                % the source column of the validation table: a source place, its notation
                % alone; the rest of the page as shown
                tables = findall(validation.Root, 'Type', 'uitable');
                sources = {};
                for h = reshape(tables, 1, [])
                    names = cellstr(h.ColumnName);
                    if ~isempty(h.Data) && iscell(h.Data) && ...
                            strcmp(names{end}, gbd.ui.str('design_val_col_source', lang{1}))
                        sources = [sources, reshape(cellstr(h.Data(:, end)), 1, [])]; %#ok<AGROW>
                    end
                end
                for t = sources
                    tc.verifyEmpty(notationLeaks(t{1}), sprintf('validation source (%s): %s', lang{1}, t{1}));
                end
                texts = setdiff(visibleTexts(validation.Root), sources, 'stable');
                relabel(fea);
                for id = fea.EngineList.ItemsData(2:end)
                    chooseEngine(fea, id{1});
                    for L = fea.List
                        chooseLayout(fea, L.arch);
                        for part = [fea.Layouts, fea.Results]
                            verifyHtml(tc, part.Body, lang{1}, sprintf('FEA %s %s (%s)', id{1}, L.arch, lang{1}));
                        end
                        texts = [texts, visibleTexts(fea.Root)]; %#ok<AGROW>
                    end
                end
                render(view, res, false);
                relabel(view);
                texts = [texts, visibleTexts(view.Root)]; %#ok<AGROW>
                for t = unique(texts)
                    verifyShown(tc, t{1}, lang{1}, sprintf('(%s): %s', lang{1}, t{1}));
                end
            end
        end

        function enginePages(tc)
            % the Engine page of each example and of the study
            fig = uifigure('Visible', 'off', 'Position', [60 60 1280 860]);
            tc.addTeardown(@() delete(fig));
            ids = gbd.lib.engines('benchmark').id;
            for id = [reshape(cellstr(ids), 1, []), {''}]
                if isempty(id{1})
                    reg = studyRegistry();
                else
                    reg = gbd.params.Registry();
                    gbd.lib.applyExample(reg, id{1});
                end
                ectx = EngineStubContext(reg);
                engine = gbd.tools.design.EnginePage(uipanel(fig, 'Position', [0 0 1180 760]), ectx);
                ectx.Page = engine;
                for lang = {'tr', 'en'}
                    ectx.Lang = lang{1};
                    relabel(engine);
                    refresh(ectx);
                    for t = unique(visibleTexts(engine.Root))
                        verifyShown(tc, t{1}, lang{1}, sprintf('Engine %s (%s): %s', id{1}, lang{1}, t{1}));
                    end
                end
            end
        end

        function statusLine(tc)
            % the status line, after a run and after a failed one
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            app = GearboxDesigner('Visible', 'off', 'HistoryFile', fullfile(folder, 'history.mat'), ...
                'SettingsFile', fullfile(folder, 'settings.json'), 'RecoveryFolder', fullfile(folder, 'recovery'));
            tc.addTeardown(@delete, app);
            C = designCases();
            for c = C(ismember({C.name}, {'no design', 'prop moment', 'conflict'}))
                run = runOf(c);
                app.RunFcn = @(varargin) run;
                enterStudy(app);
                compute(app);
                for lang = {'tr', 'en'}
                    setLanguage(app, lang{1});
                    verifyShown(tc, app.StatusLabel.Text, lang{1}, ...
                        sprintf('status %s (%s): %s', c.name, lang{1}, app.StatusLabel.Text), {run.trace.id});
                end
                setLanguage(app, 'tr');
            end
            % the message of a failed check of a shared step (gbd.trace.checkMessage), as
            % the status line and the card show it
            S = studyRegistry().toStruct();
            S.M_tip_cruise = 0.9;
            E = gbd.arch.sharedEntries(S, gbd.arch.m1.toLegacyInputs(S));
            [msg.tr, msg.en] = gbd.trace.checkMessage(E(strcmp({E.id}, 'derived.tip')));
            for lang = {'tr', 'en'}
                verifyShown(tc, gbd.ui.prose(msg.(lang{1}), 'plain'), lang{1}, msg.(lang{1}), {E.id});
                verifyHtml(tc, gbd.ui.prose(msg.(lang{1}), 'html'), lang{1}, msg.(lang{1}), {E.id});
            end
        end
    end

    methods (Test)
        function testInfiniteTraceValueReadsWithItsReason(tc)
            % an infinite value of the calculation trace in the entry the trace page and
            % the report draw (gbd.report.entryHtml), in the report (gbd.report.writeHtml),
            % in the workbook (gbd.report.writeWorkbook) and in the tree of the trace page:
            % ∞ with its reason in the reader's language, read with the cause of the run
            % (gbd.ui.resultCause; a design run has no zero load), never the text Inf; its
            % check is neither passed nor failed but not evaluated (gbd.trace.checkStates),
            % its reason in the badge's tooltip, its node marked – (neither ✓ nor ✗)
            res = designCase('M1');
            tc.assertTrue(res.ok);
            tc.assertEqual(gbd.ui.resultCause(res), 'unbounded');
            % the mass step, which the workbook holds too, has no check of its own: it gets
            % one here, so that the state of its node rests on that check alone
            k = find(strcmp({res.trace.id}, 'mass'));
            tc.assertNotEmpty(k);
            e = res.trace(k);
            tc.assertEmpty(e.checks);
            e.checks = gbd.trace.check('m_total', 1, '<=', 100);
            r = find(cellfun(@(v) isnumeric(v) && isscalar(v), e.outputs.value), 2);
            e.outputs.value{r(1)} = Inf;
            minus = numel(r) > 1;                   % a second value, -Inf, where there is one
            if minus
                e.outputs.value{r(2)} = -Inf;
            end
            e.checks(1).value = Inf;
            res.trace(k) = e;
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            for lang = {'tr', 'en'}
                L = lang{1};
                unbounded = ['∞ (' gbd.ui.str('value_cause_unbounded', L) ')'];
                zero = ['∞ (' gbd.ui.str('value_cause_zero_load', L) ')'];
                html = gbd.report.entryHtml(e, k, L, [], 'lang', 'Steps', {res.trace.id}, ...
                    'Cause', gbd.ui.resultCause(res));
                tc.verifyEqual(count(html, unbounded), 2 + minus, L); % the outputs and the check
                tc.verifySubstring(html, ['<span class="badge na" title="' ...
                    gbd.ui.str('value_reason_unbounded', L) '">' gbd.ui.str('page_state_not_evaluated', L)], L);
                verifyHtml(tc, html, L, [L ' entry']);
                % a zero load reads as such (a calculator's result, gbd.ui.resultCause)
                html = gbd.report.entryHtml(e, k, L, [], 'lang', 'Cause', 'zero_load');
                tc.verifyEqual(count(html, zero), 2, L);
                % -∞ is no zero load: it reads unbounded whatever the cause
                tc.verifyEqual(count(html, unbounded), double(minus), L);
                file = gbd.report.writeHtml(res, fullfile(folder, ['infinite_' L]), L);
                html = fileread(file);
                tc.verifyGreaterThanOrEqual(count(html, unbounded), 2, L);
                tc.verifySubstring(html, gbd.ui.str('page_state_not_evaluated', L), L);
                verifyHtml(tc, html, L, [L ' report']);
                % the workbook: the value as text, the check's result not evaluated
                file = gbd.report.writeWorkbook(fullfile(folder, ['infinite_' L '.xlsx']), res, [], L);
                cells = {};
                for sheet = reshape(sheetnames(file), 1, [])
                    C = readcell(file, 'Sheet', sheet{1});
                    cells = [cells, reshape(C(cellfun(@(x) ischar(x) || isstring(x), C)), 1, [])]; %#ok<AGROW>
                end
                cells = cellfun(@char, cells, 'UniformOutput', false);
                tc.verifyGreaterThanOrEqual(nnz(strcmp(cells, unbounded)), 2, L);
                tc.verifyTrue(any(strcmp(cells, gbd.ui.str('page_state_not_evaluated', L))), L);
                tc.verifyFalse(any(strcmp(cells, 'Inf')), L);
            end
            % the tree of the Calculation trace page
            fig = uifigure('Visible', 'off');
            tc.addTeardown(@() delete(fig));
            ctx = StubContext();
            ctx.Result = res;
            trace = gbd.tools.design.TracePage(uipanel(fig), ctx);
            render(trace, res, false);
            nodes = findall(trace.Root, 'Type', 'uitreenode');
            node = nodes([nodes.NodeData] == k);
            tc.verifyTrue(startsWith(node.Text, '–'), node.Text);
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
C = T(~cellfun(@isempty, {T.calc}));
end

function C = designCases()
% The runs the guard of the design side reads: the shipped examples (gbd.lib.examples,
% automatic runs), three edge cases of the study: no design with an axis offset of
% 2,000 mm (a failed run and its message), the smallest loads the inputs allow (50 kW,
% 100 N thrust) and a flat rating (the power the aircraft needs below the engine's),
% two runs whose design warnings carry symbols and a run of inputs in conflict.
% Each has a name, its inputs (a registry or a struct for gbd.run), whether it gives a
% design ([] for an example: as it comes, a design or the message of none) and whether
% its report and workbook are written too (the images of a report take the time).
ids = gbd.lib.engines('benchmark').id;
C = struct('name', {}, 'inputs', {}, 'ok', {}, 'report', {});
for id = reshape(cellstr(ids), 1, [])
    reg = gbd.params.Registry();
    gbd.lib.applyExample(reg, id{1});
    C(end + 1) = struct('name', id{1}, 'inputs', reg, 'ok', [], 'report', true); %#ok<AGROW>
end
S = gbd.lib.studyCase();
S.offset_min_mm = 2000;
C(end + 1) = struct('name', 'no design', 'inputs', S, 'ok', false, 'report', true);
S = gbd.lib.studyCase();
[S.P_TO_kW, S.P_MC_kW, S.thrust_N, S.mission_F_N] = deal(50, 50, 100, [100 100 100]);
C(end + 1) = struct('name', 'smallest loads', 'inputs', S, 'ok', true, 'report', false);
S = gbd.lib.studyCase();
[S.P_req_kW, S.flat_pct] = deal(700, 15);
C(end + 1) = struct('name', 'flat rating', 'inputs', S, 'ok', true, 'report', true);
% the design warnings that carry symbols: the study at the thrust maximum (a propeller
% bearing beyond the catalogue's ratings) and a 1,500 kW engine at 8,000 -> 2,000 rpm with
% a small propeller, M0 forced (its own moment, the 1P moment scaled with its torque, above
% its limit moment; DesignWarningsTest.testPropellerMomentOnAGearCarryingShaft)
S = gbd.lib.studyCase();
[S.thrust_N, S.K_transient, S.prop_blades, S.mission_F_N] = deal(200000, 2, 2, 10 * S.mission_F_N);
C(end + 1) = struct('name', 'bearing capacity', 'inputs', S, 'ok', true, 'report', false);
S = gbd.lib.studyCase();
[S.engine_id, S.architecture] = deal('custom', 'M0');
[S.P_TO_kW, S.P_MC_kW, S.n_out_rpm, S.n_prop_rpm] = deal(1500, 1500, 8000, 2000);
[S.D_prop_m, S.prop_mass_kg, S.prop_Ip_kgm2, S.prop_blades] = deal(1.5, 8, 0.5, 3);
[S.thrust_N, S.V_cruise_kmh, S.h_cruise_m, S.prop_config] = deal(1000, 300, 3000, 'tractor');
[S.mission_F_N, S.M_1P_Nm] = deal([900 150 100], 2000 * (1500 / 2000) / (895 / 1700));
C(end + 1) = struct('name', 'prop moment', 'inputs', S, 'ok', true, 'report', true);
% inputs in conflict: the continuous power above the take-off power
S = gbd.lib.studyCase();
S.P_MC_kW = S.P_TO_kW + 100;
C(end + 1) = struct('name', 'conflict', 'inputs', S, 'ok', false, 'report', false);
end

function res = runOf(c)
% The run of the case c of designCases, searched once in the session: three tests read it.
persistent kept
if isempty(kept)
    kept = containers.Map();
end
if ~isKey(kept, c.name)
    kept(c.name) = gbd.run(c.inputs);
end
res = kept(c.name);
end

function [C, sources] = withoutSources(C, lang)
% A sheet of the workbook without its source columns, where a file of the T700 example
% may be cited: below each cell that heads a column of sources (html_source), that
% column's text cells are taken out into sources, which the caller checks for their
% notation alone.
head = gbd.ui.str('html_source', lang);
[r, c] = find(cellfun(@(x) (ischar(x) || isstring(x)) && strcmp(char(x), head), C));
sources = {};
for k = 1:numel(r)
    for j = r(k) + 1:size(C, 1)
        if ischar(C{j, c(k)}) || isstring(C{j, c(k)})
            sources{end + 1} = char(C{j, c(k)}); %#ok<AGROW>
            C{j, c(k)} = missing;
        end
    end
end
end

function noteDrawn(f, ~)
% Notes the texts of figure f as it is deleted (figureTexts), for testDesignTexts.
[plain, tex] = figureTexts(f);
setappdata(groot, 'NotationTestDrawn', [getappdata(groot, 'NotationTestDrawn'), ...
    {struct('plain', {plain}, 'tex', {tex})}]);
end

function H = historyOf(res)
% A history of one entry for the run res, as the window keeps it.
s = gbd.history.summaryWith(struct('arch', char(res.arch), 'mode', char(res.mode), 'ok', logical(res.ok), ...
    'message_tr', char(res.message), 'message_en', char(res.message_en)));
if res.ok
    a = gbd.arch.byCode(res.catalog, res.arch);
    d = a.describe(res.R.best, 'tr');
    s.teeth = d.teeth;
    s.mass = gbd.arch.massOf(res.R.best);
end
H = struct('no', 1, 'time', now, 'id', 'x', 'inputs', struct('values', res.params), ...
    'summary', s, 'result', []);
end

function verifyHtml(tc, html, lang, what, steps)
% An HTML part a reader sees: its source places (the source cells, the reference and
% source-note lines) left out, where a file of the T700 example may be cited; then no
% such file anywhere else, not even in code font (Hamit's decision); then its code font
% (the other citations) and style left out, its cells apart, as text.
if nargin < 5
    steps = {};
end
html = regexprep(html, '<td class="src">.*?</td>|<p class="ref">.*?</p>', '');
[~, found] = gbd.report.citationWords(textOf(regexprep(html, '<style>.*?</style>', '')), lang);
tc.verifyEmpty(found, [what ': a file of the T700 example outside a source place']);
html = regexprep(html, '<code>.*?</code>|<style>.*?</style>', '');
html = regexprep(html, '</?(td|th|p|li|h\d|div|span|tr|pre)[^>]*>', ' ');
verifyShown(tc, textOf(html), lang, what, steps);
end

function verifyShown(tc, text, lang, what, steps)
% A text a reader sees in lang: no underscore of a symbol, no Inf, no parameter id, no
% code name of the app and no step of the trace by its id: a dotted one anywhere, and
% each of steps, the ids of the run's traces (stepLeaks).
if nargin < 5
    steps = {};
end
%
% A text found clean is not read again for the same language and steps: the runs share
% most of their texts (labels, guides, headings). One with a leak is reported each time.
persistent clean
if isempty(clean)
    clean = containers.Map('KeyType', 'char', 'ValueType', 'logical');
end
key = sprintf('%s|%s|%s', lang, strjoin(reshape(unique(steps), 1, []), ','), char(text));
if isKey(clean, key)
    return
end
leaks = {notationLeaks(text), {}, rawIds(text, lang), ...
    regexp(text, ['(?<![\w.])(gbd\.\w[\w.]*|(arch|derived|layout|teeth)\.[a-z]+)(?![\w])'], 'match'), ...
    stepLeaks(text, steps)};
[~, leaks{2}] = gbd.report.citationWords(text, lang);   % cited only in a source place
for k = 1:numel(leaks)
    tc.verifyEmpty(leaks{k}, what);
end
if all(cellfun(@isempty, leaks))
    clean(key) = true;
end
end

function leaks = stepLeaks(text, steps)
% The ids of steps a text names its steps by: one with a dot, a digit or an underscore
% (stage1) as a word anywhere; one of letters only (select, mass), which is also a word
% of the language, in parentheses alone or first in a list, "(select)", "(mass, …",
% or before the title of its step in parentheses, "mass (Kütle dökümü)" (not "the
% accessory mass (6 kg)").
leaks = {};
for id = reshape(unique(steps), 1, [])
    name = regexptranslate('escape', id{1});
    if isempty(regexp(id{1}, '[._\d]', 'once'))
        pattern = ['(?<=\()' name '(?=[),])|(?<![\w.])' name '(?= \([A-ZÇĞİÖŞÜ])'];
    else
        pattern = ['(?<![\w.])' name '(?![\w.])'];
    end
    leaks = [leaks, regexp(text, pattern, 'match')]; %#ok<AGROW>
end
end

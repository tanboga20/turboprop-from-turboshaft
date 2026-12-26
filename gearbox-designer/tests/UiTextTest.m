classdef UiTextTest < matlab.unittest.TestCase
%UITEXTTEST Texts of the interface: number formats of its two languages (gbd.ui.fmt and
%   its inverse gbd.ui.parseNum), the Turkish capital of a text (gbd.ui.upperFirst), the
%   dictionary, data/strings.csv with the files of data/strings (gbd.ui.str,
%   gbd.ui.readDictionary), the content of the comparison of the architectures
%   (gbd.ui.architectureRows, without a window), the word of an architecture's label
%   (gbd.arch.labelWord) and the texts of a run's progress.

    methods (Test)
        % ---- gbd.ui.upperFirst
        function testTurkishCapitals(tc)
            % the first letter in capitals, the Turkish way in Turkish: i → İ, ı → I
            tc.verifyEqual(gbd.ui.upperFirst('iç kavrama', 'tr'), 'İç kavrama');
            tc.verifyEqual(gbd.ui.upperFirst('ılık yağ', 'tr'), 'Ilık yağ');
            tc.verifyEqual(gbd.ui.upperFirst('güneş-planet', 'tr'), 'Güneş-planet');
            tc.verifyEqual(gbd.ui.upperFirst('internal mesh', 'en'), 'Internal mesh');
            tc.verifyEqual(gbd.ui.upperFirst('', 'tr'), '');
        end

        % ---- gbd.ui.fmt
        function testLanguageFormats(tc)
            tc.verifyEqual(gbd.ui.fmt(1703.5135, 'tr'), '1.703,5');
            tc.verifyEqual(gbd.ui.fmt(1703.5135, 'en'), '1,703.5');
            tc.verifyEqual(gbd.ui.fmt(1750, 'tr'), '1.750');
            tc.verifyEqual(gbd.ui.fmt(22000, 'en'), '22,000');
            tc.verifyEqual(gbd.ui.fmt(1e6, 'tr'), '1.000.000');
            tc.verifyEqual(gbd.ui.fmt(0.85, 'tr'), '0,85');
            tc.verifyEqual(gbd.ui.fmt(0.85, 'en'), '0.85');
            tc.verifyEqual(gbd.ui.fmt(12, 'tr'), '12');
            tc.verifyEqual(gbd.ui.fmt(-1234.5, 'en'), '−1,234.5');
            tc.verifyEqual(gbd.ui.fmt(-1234.5, 'tr'), '−1.234,5');
            for lang = {'tr', 'en'}                                     % and it is read back
                tc.verifyEqual(gbd.ui.parseNum(gbd.ui.fmt(-1234.5, lang{1}), lang{1}), -1234.5);
            end
        end

        function testSignificantDigits(tc)
            % at most five significant digits by default, never in the integer part,
            % trailing zeros dropped and no exponent
            tc.verifyEqual(gbd.ui.fmt(12345.678, 'tr'), '12.346');
            tc.verifyEqual(gbd.ui.fmt(2954110, 'en'), '2,954,110');
            tc.verifyEqual(gbd.ui.fmt(592.0981806, 'en'), '592.1');
            tc.verifyEqual(gbd.ui.fmt(2.68e-6, 'en'), '0.00000268');
            tc.verifyEqual(gbd.ui.fmt(76.4, 'tr', 'Significant', 10), '76,4');
            tc.verifyEqual(gbd.ui.fmt(1.375, 'tr', 'Significant', 10), '1,375');
            tc.verifyEqual(gbd.ui.fmt(0.1 + 0.2, 'en', 'Significant', 10), '0.3');
        end

        function testFixedDecimals(tc)
            tc.verifyEqual(gbd.ui.fmt(60, 'tr', 'Decimals', 2), '60,00');
            tc.verifyEqual(gbd.ui.fmt(78.7123, 'en', 'Decimals', 2), '78.71');
            tc.verifyEqual(gbd.ui.fmt(1234.56, 'tr', 'Decimals', 1), '1.234,6');
            tc.verifyEqual(gbd.ui.fmt(6.933, 'tr', 'Decimals', 2), '6,93');
            tc.verifyEqual(gbd.ui.fmt(-0.001, 'en', 'Decimals', 2), '0.00');     % no negative zero
        end

        function testDirectedRounding(tc)
            % an upper bound is shown rounded down, a lower bound up, so the shown range
            % lies inside the allowed one
            hi = 0.65 * gbd.phys.isa(0) * 60 / (pi * 2.67);          % 1582.1868 rpm
            tc.verifyEqual(gbd.ui.fmt(hi, 'en'), '1,582.2');
            tc.verifyEqual(gbd.ui.fmt(hi, 'en', 'Round', 'down'), '1,582.1');
            lo = 20000 / 37.156;                                     % 538.2711 rpm
            tc.verifyEqual(gbd.ui.fmt(lo, 'tr'), '538,27');
            tc.verifyEqual(gbd.ui.fmt(lo, 'tr', 'Round', 'up'), '538,28');
            % a value that is exact in its digits is not moved by floating point error
            tc.verifyEqual(gbd.ui.fmt(0.95, 'en', 'Round', 'up'), '0.95');
            tc.verifyEqual(gbd.ui.fmt(0.29, 'en', 'Round', 'down'), '0.29');
            tc.verifyEqual(gbd.ui.fmt(60, 'en', 'Decimals', 2, 'Round', 'up'), '60.00');
        end

        function testVectorsAndSpecialValues(tc)
            tc.verifyEqual(gbd.ui.fmt([3 4 5], 'tr'), '[3 4 5]');
            tc.verifyEqual(gbd.ui.fmt([1.5 2], 'tr'), '[1,5 2]');
            tc.verifyEqual(gbd.ui.fmt(NaN, 'tr'), 'NaN');
            tc.verifyEqual(gbd.ui.fmt(Inf, 'en'), '∞');            % never the text Inf
            tc.verifyEqual(gbd.ui.fmt(-Inf, 'en'), '−∞');
        end

        function testInvalidLanguage(tc)
            tc.verifyError(@() gbd.ui.fmt(1, 'de'), 'gbd:ui:lang');
            tc.verifyError(@() gbd.ui.parseNum('1', 'de'), 'gbd:ui:lang');
            tc.verifyError(@() gbd.ui.str('ui_compute', 'de'), 'gbd:ui:lang');
            tc.verifyError(@() gbd.ui.fmt(1, 'tr', 'Round', 'sideways'), 'gbd:ui:fmt');
        end

        % ---- gbd.ui.parseNum
        function testParseTurkish(tc)
            tc.verifyEqual(gbd.ui.parseNum('1.703,5', 'tr'), 1703.5);
            tc.verifyEqual(gbd.ui.parseNum('1703,5', 'tr'), 1703.5);
            tc.verifyEqual(gbd.ui.parseNum(' 22.000 ', 'tr'), 22000);
            tc.verifyEqual(gbd.ui.parseNum('0,85', 'tr'), 0.85);
            tc.verifyEqual(gbd.ui.parseNum('-12,5', 'tr'), -12.5);
            tc.verifyEqual(gbd.ui.parseNum("2,67", 'tr'), 2.67);
        end

        function testParseEnglish(tc)
            tc.verifyEqual(gbd.ui.parseNum('1,703.5', 'en'), 1703.5);
            tc.verifyEqual(gbd.ui.parseNum('1703.5', 'en'), 1703.5);
            tc.verifyEqual(gbd.ui.parseNum('22,000', 'en'), 22000);
            tc.verifyEqual(gbd.ui.parseNum('.5', 'en'), 0.5);
        end

        function testParseRejectsTheOtherFormat(tc)
            % a group separator must group three digits: '2.67' is no Turkish number
            for s = {'2.67', '1,2,3', '1.70,5', 'abc', '12 kg', '--3', '1.703.5'}
                tc.verifyTrue(isscalar(gbd.ui.parseNum(s{1}, 'tr')) && isnan(gbd.ui.parseNum(s{1}, 'tr')), s{1});
            end
            for s = {'2,67', '1.2.3', '1,70.5', 'abc'}
                tc.verifyTrue(isscalar(gbd.ui.parseNum(s{1}, 'en')) && isnan(gbd.ui.parseNum(s{1}, 'en')), s{1});
            end
        end

        function testParseBlankAndLists(tc)
            tc.verifyEmpty(gbd.ui.parseNum('', 'tr'));
            tc.verifyEmpty(gbd.ui.parseNum('   ', 'en'));
            tc.verifyEqual(gbd.ui.parseNum('3 4 5', 'tr'), [3 4 5]);
            tc.verifyEqual(gbd.ui.parseNum('[3 4 5]', 'tr'), [3 4 5]);
            tc.verifyEqual(gbd.ui.parseNum('3, 4, 5', 'en'), [3 4 5]);
            tc.verifyEqual(gbd.ui.parseNum('3; 4', 'tr'), [3 4]);
            tc.verifyEqual(gbd.ui.parseNum('1,5 2', 'tr'), [1.5 2]);
            tc.verifyTrue(isnan(gbd.ui.parseNum('3 x', 'tr')));
        end

        function testParseInvertsFormat(tc)
            for x = [1703.5135, 0.85, 22000, 2.67, 76.4, 1.375, 12345.678, 0.0065]
                for lang = {'tr', 'en'}
                    s = gbd.ui.fmt(x, lang{1}, 'Significant', 15);
                    tc.verifyEqual(gbd.ui.parseNum(s, lang{1}), x, 'RelTol', 1e-14, s);
                end
            end
        end

        % ---- formulas in the format of the language (gbd.ui.texLocal, gbd.ui.texText)
        function testFormulaLatexInBothLanguages(tc)
            % the LaTeX the app's formula images are drawn from: a point between two
            % digits becomes a braced comma in Turkish; whole numbers and the commas
            % between arguments or in subscripts stay
            tex = 'T = 288.15 - 0.0065\,h,\quad M_{tip,max} = \max(T_{TO},\, T_{lim}),\quad n = 1000/60';
            tc.verifyEqual(gbd.ui.texLocal(tex, 'tr'), ['T = 288{,}15 - 0{,}0065\,h,\quad ' ...
                'M_{tip,max} = \max(T_{TO},\, T_{lim}),\quad n = 1000/60']);
            tc.verifyEqual(gbd.ui.texLocal(tex, 'en'), tex);
            tc.verifyEqual(gbd.ui.texLocal('L_{10,100} = 3.6', 'tr'), 'L_{10,100} = 3{,}6');
            tc.verifyError(@() gbd.ui.texLocal(tex, 'de'), 'gbd:ui:lang');
        end

        function testFormulaTextInBothLanguages(tc)
            % the plain text of a formula tooltip
            tex = 'a = \sqrt{1.4\,R\,T},\quad T = 288.15 - 0.0065\,h,\quad R = 287.05';
            tc.verifyEqual(gbd.ui.texText(tex, 'tr'), 'a = √(1,4 R T), T = 288,15 - 0,0065 h, R = 287,05');
            tc.verifyEqual(gbd.ui.texText(tex, 'en'), 'a = √(1.4 R T), T = 288.15 - 0.0065 h, R = 287.05');
            % whole numbers and argument commas stay in both languages
            tc.verifyEqual(gbd.ui.texText('\omega_{out} = \frac{2\pi\,n_{out}}{60}', 'tr'), 'ω_out = (2π n_out)/60');
            tc.verifyEqual(gbd.ui.texText('y = -2\log_{10}\left(a + b\right)', 'en'), 'y = -2 log10(a + b)');
            tc.verifyEqual(gbd.ui.texText('T_{design} = \max(T_{TO},\, T_{lim})', 'tr'), 'T_design = max(T_TO, T_lim)');
            % delta and Delta as letters; the argument of a function keeps its parentheses
            % before a slash: p(h_TO)/p_0, the pressure at the airfield over that at sea level
            defs = gbd.params.definitions();
            tex = defs(strcmp({defs.id}, 'flat_pct_min')).formula_tex;
            tc.verifyEqual(gbd.ui.texText(tex, 'en'), ['r_flat,min = max(0, 100 (1 - P_hot/P_TO)), ' ...
                'P_hot = min(P_TO, δ P_TO (1 - k (T_ISA + ΔT_hot - T_c))), δ = p(h_TO)/p_0']);
            tc.verifyEqual(gbd.ui.texText('x = (a)/b', 'en'), 'x = a/b');
            tc.verifyEqual(gbd.ui.texText('V = \frac{V_{cruise}}{3.6}', 'tr'), 'V = V_cruise/3,6');
            tc.verifyEqual(gbd.ui.texText('V = \frac{V_{cruise}}{3.6}', 'en'), 'V = V_cruise/3.6');
            % every formula of the definitions reads as text, without LaTeX commands
            defs = gbd.params.definitions();
            for d = defs(strcmp({defs.kind}, 'derived'))
                for lang = {'tr', 'en'}
                    s = gbd.ui.texText(d.formula_tex, lang{1});
                    tc.verifyFalse(contains(s, '\') || contains(s, '{') || contains(s, '}'), [d.id ': ' s]);
                end
            end
        end

        function testFormulaTextMapsEveryCommand(tc)
            % the signs, delimiters, fonts and Greek letters of the app's formulas read as
            % their characters, never as their command names (b_1 = lceil psi_1 d_1
            % rceil, M_tip,0 le M_tip,0,max); the set braces stay, a function keeps its
            % argument whole and stands apart from a name next to it; English, then
            % Turkish where the decimals differ
            cases = {
                'b_1 = \lceil \psi_1 d_1 \rceil',                  'b_1 = ⌈ψ_1 d_1⌉'
                '\lfloor u_{max} z_1 \rfloor',                      '⌊u_max z_1⌋'
                'M_{tip,0} \le M_{tip,0,max}',                      'M_tip,0 ≤ M_tip,0,max'
                'a_{1,k} \ge offset_{min}',                         'a_1,k ≥ offset_min'
                'K = \{k \in D_e:\ m_k \le m_{min} + \Delta m\}',  'K = {k ∈ D_e: m_k ≤ m_min + Δm}'
                'k^{*} = \arg\min_{k \in K} m_k',                   'k^* = argmink ∈ K m_k'
                'K_A K_\gamma K_{H\beta} K_{H\alpha}',              'K_A K_γ K_Hβ K_Hα'
                'Z_\varepsilon Y_{\varepsilon} \vartheta_A K_\varphi', 'Z_ε Y_ε θ_A K_φ'
                'h = 1 \Leftrightarrow \gcd(z_1, z_2) = 1',         'h = 1 ⇔ gcd(z_1, z_2) = 1'
                'LB_k > m_v \vee LB_k > m_b',                       'LB_k > m_v ∨ LB_k > m_b'
                '(x_2 \pm x_1) \mp a',                              '(x_2 ± x_1) ∓ a'
                'M_A \approx F_M \cdot d \times 2',                 'M_A ≈ F_M · d × 2'
                'N \in \mathbf{Z},\quad n \to \infty',              'N ∈ Z, n → ∞'
                '\text{ratio} = \operatorname{round}(x)',           'ratio = round(x)'
                '\mathrm{ratio\_ok}_k',                             'ratio_ok_k'
                '\sin\frac{\pi}{N}',                                'sin(π/N)'
                'a_w\sin\alpha_{wt}',                               'a_w sin α_wt'
                '\tan\varphi = P',                                  'tan φ = P'
                '\tan(\varphi + \rho^\prime),\ 30^\circ',           'tan(φ + ρ′), 30°'
                '\frac{\partial P}{\partial Z}',                    '(∂ P)/(∂ Z)'
                'T_{\max}',                                         'T_max'
                'ω\sin x',                                          'ω sin x'
                '\frac{z_2}{z_1}\left(1 + \frac{z_r}{z_s}\right)',  '(z_2/z_1)(1 + z_r/z_s)'
                '\bigl(\frac{a}{b}\bigr)',                          '(a/b)'
                '\Big[\frac{a}{b}\Big]',                            '[a/b]'
                '\frac{a}{b}\bigl(1 + u\bigr)',                     '(a/b)(1 + u)'
                '\frac{60\,\omega}{2\pi}',                          '(60 ω)/(2π)'
                'D_w^{29/27} + 10^{-6}',                            'D_w^(29/27) + 10^-6'
                'q_s^{1/(1.21 + 2.3/L)}',                           'q_s^(1/(1.21 + 2.3/L))'
                '1.6 \ln\frac{2.242\,h_t}{s_R}',                    '1.6 ln((2.242 h_t)/s_R)'
                '\foo x \\ y',                                      'foo x y'};
            for k = 1:size(cases, 1)
                tc.verifyEqual(gbd.ui.texText(cases{k, 1}, 'en'), cases{k, 2}, cases{k, 1});
            end
            % a Turkish formula row writes its decimals for TeX, 1{,}6: read as 1,6
            tc.verifyEqual(gbd.ui.texText('q_s^{1/(1.21 + 2.3/L)}', 'tr'), 'q_s^(1/(1,21 + 2,3/L))');
            tc.verifyEqual(gbd.ui.texText('1{,}6 \ln\frac{2{,}242\,h_t}{s_R}', 'tr'), '1,6 ln((2,242 h_t)/s_R)');
            tc.verifyEqual(gbd.ui.texText('1{,}6 \ln\frac{2{,}242\,h_t}{s_R}', 'en'), '1.6 ln((2.242 h_t)/s_R)');
            tc.verifyEqual(gbd.ui.texText('R_{p0{,}2},\ \max(a,\, b)', 'tr'), 'R_p0,2, max(a, b)');
        end

        function testEveryShippedFormulaAsText(tc)
            % every formula the app ships reads as plain text in both languages, as the
            % workbook, the tooltips and the report write it: no backslash, no brace but
            % those of a set (\{ \}), and no LaTeX command left as a word. The formulas:
            % those of the definitions, the calculators' formula rows, the dictionary rows
            % with TeX and the traces of a design of every architecture, of an automatic
            % run and of a flat-rated engine (shippedFormulas). The command names are those
            % the formulas use, written out here; a function (min, sin, gcd, ...) stays a
            % word as often as the formula names it.
            commands = {'alpha', 'approx', 'arg', 'beta', 'cdot', 'circ', 'cos', 'delta', ...
                'Delta', 'eta', 'frac', 'gamma', 'gcd', 'ge', 'in', 'kappa', 'lceil', 'ldots', 'le', ...
                'left', 'Leftrightarrow', 'lfloor', 'ln', 'mathbf', 'mathrm', 'max', 'min', 'mp', ...
                'mu', 'nu', 'omega', 'Omega', 'partial', 'Phi', 'pi', 'pm', 'prime', 'prod', 'psi', ...
                'qquad', 'quad', 'rceil', 'rfloor', 'rho', 'right', 'Rightarrow', 'sigma', 'sin', ...
                'sqrt', 'sum', 'tan', 'tau', 'theta', 'varepsilon', 'varphi', 'vartheta', 'vee', ...
                'text', 'operatorname'};
            named = {'arg', 'cos', 'gcd', 'ln', 'max', 'min', 'sin', 'tan'};      % functions
            [F, from] = shippedFormulas();
            tc.assertGreaterThan(numel(F), 100);
            for id = {'derived.flat', 'derived.tip', 'teeth.rules', 'layout.offset', 'arch.select'}
                tc.assertTrue(any(endsWith(from, [', ' id{1}])), ['no formula of ' id{1}]);
            end
            for k = 1:numel(F)
                tex = F{k};
                words = regexprep(tex, ['\\(?!(' strjoin(named, '|') ')(?![a-zA-Z]))[a-zA-Z]+'], ' ');
                for lang = {'tr', 'en'}
                    s = gbd.ui.texText(tex, lang{1});
                    found = {};
                    if contains(s, '\')
                        found{end + 1} = '\'; %#ok<AGROW>
                    end
                    if count(s, '{') ~= count(tex, '\{') || count(s, '}') ~= count(tex, '\}')
                        found{end + 1} = '{ }'; %#ok<AGROW>
                    end
                    for c = commands
                        if timesIn(s, c{1}) > timesIn(words, c{1})
                            found{end + 1} = c{1}; %#ok<AGROW>
                        end
                    end
                    tc.verifyEmpty(found, sprintf('%s (%s): %s', from{k}, lang{1}, s));
                end
            end
        end

        % ---- gbd.ui.str, data/strings.csv and the files of data/strings
        function testDictionaryRows(tc)
            % every row of every file of the dictionary
            [T, files] = readDictionary();
            tc.verifyGreaterThan(numel(files), 1);
            tc.verifyEqual(T.Properties.VariableNames, {'id', 'tr', 'en'});
            tc.verifyEqual(numel(unique(T.id)), height(T), 'every id once');
            tc.verifyTrue(all(arrayfun(@(s) isvarname(char(s)), T.id)), 'ids are names');
            tc.verifyTrue(all(strlength(strtrim(T.tr)) > 0 & ~ismissing(T.tr)), 'Turkish text of every id');
            tc.verifyTrue(all(strlength(strtrim(T.en)) > 0 & ~ismissing(T.en)), 'English text of every id');
            % gbd.ui.str holds them all
            tr = gbd.ui.str('tr');
            % and the names of the materials to choose from, which come from the library
            names = fieldnames(tr);
            tc.verifyEmpty(setdiff(cellstr(T.id), names));
            tc.verifyTrue(all(startsWith(setdiff(names, cellstr(T.id)), 'choice_mat_')));
        end

        function testDictionaryReadsEveryFileOfTheFolder(tc)
            % strings.csv and every file of strings/ in name order, each row in both languages
            folder = dictionaryFolder(tc, {'id;tr;en', 'one;bir;one'}, ...
                {'b.csv', {'id;tr;en', 'b_two;iki;two', 'b_three;"üç; 3";"three; 3"'}
                 'a.csv', {'id;tr;en', 'a_four;dört;four'}});
            D = gbd.ui.readDictionary(folder);
            tc.verifyEqual(fieldnames(D)', {'tr', 'en'});
            tc.verifyEqual(sort(fieldnames(D.tr)), sort({'one'; 'b_two'; 'b_three'; 'a_four'}));
            tc.verifyEqual(fieldnames(D.en), fieldnames(D.tr));
            tc.verifyEqual({D.tr.one, D.tr.b_two, D.tr.b_three, D.tr.a_four}, {'bir', 'iki', 'üç; 3', 'dört'});
            tc.verifyEqual({D.en.one, D.en.b_three, D.en.a_four}, {'one', 'three; 3', 'four'});
            % a folder without strings/ holds strings.csv only
            D = gbd.ui.readDictionary(dictionaryFolder(tc, {'id;tr;en', 'one;bir;one'}, cell(0, 2)));
            tc.verifyEqual(fieldnames(D.tr), {'one'});
        end

        function testDuplicateAcrossFilesNamesBothFiles(tc)
            folder = dictionaryFolder(tc, {'id;tr;en', 'one;bir;one'}, ...
                {'a.csv', {'id;tr;en', 'x_same;a;a'}
                 'b.csv', {'id;tr;en', 'x_same;b;b'}});
            err = verifyThrows(tc, @() gbd.ui.readDictionary(folder), 'gbd:ui:str');
            for part = {'x_same', 'a.csv', 'b.csv'}
                tc.verifySubstring(err, part{1});
            end
            % twice in one file, and between strings.csv and a file of the folder
            folder = dictionaryFolder(tc, {'id;tr;en', 'one;bir;one'}, ...
                {'a.csv', {'id;tr;en', 'x_same;a;a', 'x_same;b;b'}});
            err = verifyThrows(tc, @() gbd.ui.readDictionary(folder), 'gbd:ui:str');
            tc.verifySubstring(err, 'x_same');
            tc.verifySubstring(err, 'a.csv');
            folder = dictionaryFolder(tc, {'id;tr;en', 'one;bir;one'}, {'a.csv', {'id;tr;en', 'one;a;a'}});
            err = verifyThrows(tc, @() gbd.ui.readDictionary(folder), 'gbd:ui:str');
            tc.verifySubstring(err, 'strings.csv');
            tc.verifySubstring(err, 'a.csv');
            % a missing text is named with its file too
            folder = dictionaryFolder(tc, {'id;tr;en', 'one;bir;one'}, {'a.csv', {'id;tr;en', 'a_x;;a'}});
            err = verifyThrows(tc, @() gbd.ui.readDictionary(folder), 'gbd:ui:str');
            tc.verifySubstring(err, 'a_x');
            tc.verifySubstring(err, 'a.csv');
        end

        function testKeysCarryTheirFilePrefix(tc)
            % a key of data/strings/<name>.csv starts with '<name>_' (tools.csv: 'tool_'
            % or 'group_'; advanced.csv also with those of its group) or is the label of a
            % choice, choice_<id>_<value>
            root = fileparts(fileparts(mfilename('fullpath')));
            files = dir(fullfile(root, 'data', 'strings', '*.csv'));
            tc.verifyTrue(all(ismember({'tools.csv', 'page.csv'}, {files.name})));
            for f = reshape(files, 1, [])
                [~, name] = fileparts(f.name);
                prefixes = {[name '_'], 'choice_'};
                if strcmp(name, 'tools')
                    prefixes = {'tool_', 'group_', 'choice_'};
                elseif strcmp(name, 'advanced')
                    prefixes = [prefixes, {'tool_advanced_', 'group_advanced'}]; %#ok<AGROW>
                end
                T = gbd.lib.readLibrary(fullfile(f.folder, f.name), {});
                tc.verifyGreaterThan(height(T), 0, f.name);
                for id = reshape(cellstr(T.id), 1, [])
                    tc.verifyTrue(startsWith(id{1}, prefixes), [f.name ': ' id{1}]);
                end
            end
        end

        function testEveryArchitectureHasItsNames(tc)
            % each code of the catalog has its name and short name, arch_<code>_name and
            % arch_<code>_short, in both languages: its description and the choices of
            % the architecture input read them, and without the short name
            % gbd.arch.genericName would say '—' without an error
            T = readDictionary();
            for code = {gbd.arch.catalog().code}
                for row = strcat('arch_', code{1}, {'_name', '_short'})
                    k = find(T.id == row{1});
                    tc.assertNumElements(k, 1, row{1});
                    tc.verifyGreaterThan(strlength(strtrim([T.tr(k), T.en(k)])), [0 0], row{1});
                end
                for lang = {'tr', 'en'}
                    tc.verifyEqual(gbd.arch.genericName(code{1}, lang{1}), ...
                        [code{1} ' · ' gbd.ui.str(['arch_' code{1} '_short'], lang{1})], [code{1} ' ' lang{1}]);
                end
            end
        end

        function testTextsOfBothLanguages(tc)
            tc.verifyEqual(gbd.ui.str('html_title', 'tr'), 'Hesap adımları raporu');
            tc.verifyEqual(gbd.ui.str('html_title', 'en'), 'Report of the calculation steps');
            tc.verifySubstring(gbd.ui.str('ui_step1', 'tr'), 'Adım 1');
            tc.verifySubstring(gbd.ui.str('ui_step1', 'en'), 'Step 1');
            % a text holding the separator of the file reads whole
            tc.verifyEqual(gbd.ui.str('label_lightest_plv_stage1', 'tr'), ...
                'en hafif geçerli tasarım (çevre hızı sınırının üstünde; iz: stage1)');
            T = gbd.ui.str('en');
            tc.verifyEqual(T.prefix_parameter, 'parameter:');
            tc.verifyTrue(ischar(T.ui_compute));
            tc.verifyError(@() gbd.ui.str('no_such_text', 'tr'), 'gbd:ui:str');
        end

        function testGyroscopicDefaultsAndTheSentenceOnCs23(tc)
            % without a take-off mass and without entries the manoeuvre is that of CS 23, with
            % the load factor of rgb_inputs; the sentence on CS 23 in words, with the MTOW as a number
            in = exampleInputs();
            C = gbd.lib.gyroCase(struct());
            tc.verifyEqual([C.yaw, C.pitch, C.nz], [2.5 1 in.nz_gyro]);
            % a run of the study at another thrust keeps the thrusts of its mission as given
            S = studyRegistry().toStruct();
            S.thrust_use_N = 19000;
            b = gbd.arch.baseInputs(S);
            tc.verifyEqual(b.thrust, 19000);
            tc.verifyEqual(b.thrust_spectrum, in.thrust_spectrum);
            % the sentences on an aeroplane above CS 23, its MTOW in the format of each language
            T = {sprintf(gbd.ui.str('note_study_mtow', 'tr'), '9.000'), sprintf(gbd.ui.str('note_study_mtow', 'en'), '9,000')};
            verifySays(tc, T, {'CS 23', 8618, 9000, 'commuter', struct('tr', 'jiroskopik', 'en', 'gyroscopic')});
        end

        function testMessagesWriteTwoDecimalsWithFmt(tc)
            % the messages and descriptions write two decimals with gbd.ui.fmt itself
            % (its option Decimals), without a helper of their own for it
            root = fileparts(fileparts(mfilename('fullpath')));
            files = dir(fullfile(root, '+gbd', '**', '*.m'));
            for f = reshape(files, 1, [])
                src = fileread(fullfile(f.folder, f.name));
                tc.verifyEmpty(regexp(src, '(function\s+\w+\s*=\s*two\s*\(|\<two\s*=\s*@)', 'match', 'once'), ...
                    fullfile(f.folder, f.name));
            end
        end

        function testReportTextsComeFromTheDictionary(tc)
            % the fixed texts of the report outputs live in data/strings.csv only: the
            % report's text table and the lines of the summary
            root = fileparts(fileparts(mfilename('fullpath')));
            src = fileread(fullfile(root, '+gbd', '+report', 'private', 'texts.m'));
            tc.verifyFalse(contains(src, 'Hesap adımları raporu'));
            tc.verifySubstring(src, 'gbd.ui.str');
            src = readUtf8(fullfile(root, '+gbd', '+report', 'summaryText.m'));
            for t = {'Düzen', 'Arrangement', 'Modül', 'Modules', 'kütle', 'emniyet', 'seçilen', ...
                    'planet kademesi', 'no combination of', 'every valid design', 'Lightest mass per', ...
                    'planetary stage', 'Diş sayıları', 'Tooth counts', 'Eksen kaçıklığı', 'Axis offset', ...
                    'Her grup', 'chosen for each', 'sıra', 'uymuyor', 'bulunamadı', 'deneysel', 'experimental', ...
                    'Smallest gear', 'Shaft safety', 'Pervane mili', 'Propeller shaft', 'Giriş mili', ...
                    'Input shaft', 'Ara mil', 'Intermediate shaft', 'Chosen design'}
                tc.verifyFalse(contains(src, t{1}), t{1});
            end
            tc.verifySubstring(src, 'texts(');
            % the name and short name of M1's description are dictionary rows too
            src = readUtf8(fullfile(root, '+gbd', '+arch', '+m1', 'describe.m'));
            for t = {'kaçık', 'helisel', 'planet kademesi', 'offset first', 'helical first'}
                tc.verifyFalse(contains(src, t{1}), t{1});
            end
            tc.verifySubstring(src, 'arch_M1_name');
            tc.verifySubstring(src, 'arch_M1_short');
        end

        function testPartTextsOfTheViews(tc)
            % the legends of the 3-D view and of its figure name each part of a drawing
            % by the dictionary row fig_<part>, a count of the part through %s (the
            % parts of M1); the pinion and the gear without their tooth type, which the
            % name of the architecture gives
            for lang = {'tr', 'en'}
                T = gbd.ui.str(lang{1});
                for part = {'pinion', 'gear', 'sun', 'planet', 'ring', 'carrier', 'shaft'}
                    tc.verifyTrue(isfield(T, ['fig_' part{1}]), [lang{1} ' ' part{1}]);
                end
                tc.verifyEqual(numel(strfind(T.fig_planet, '%s')), 1, lang{1});
                tc.verifyFalse(any(isfield(T, {'fig_planets', 'fig_shafts'})), lang{1});
            end
            tc.verifyEqual({gbd.ui.str('fig_pinion', 'tr'), gbd.ui.str('fig_gear', 'tr')}, {'pinyon', 'çark'});
            tc.verifyEqual({gbd.ui.str('fig_pinion', 'en'), gbd.ui.str('fig_gear', 'en')}, {'pinion', 'gear'});
            tc.verifyEqual(sprintf(gbd.ui.str('fig_planet', 'tr'), '5'), 'planetler (5)');
            tc.verifyEqual(sprintf(gbd.ui.str('fig_planet', 'en'), '3 + 5'), 'planets (3 + 5)');
            % the title of the figure: the name of the architecture, then its line and mass
            tc.verifyEqual(sprintf(gbd.ui.str('fig_view_title', 'en'), 'M1, x'), 'M1, x (chosen design)');
            tc.verifyEqual(sprintf(gbd.ui.str('fig_view_line', 'tr'), 'z = 1', '2,00'), ...
                'z = 1   |   toplam kütle 2,00 kg');
        end

        function testControlsOfTheView(tc)
            % the mouse actions of the 3-D view in one line under its caption, and the
            % button that gives its default view again, in both languages: drags named
            % as drags, the wheel both ways
            tc.verifyEqual(gbd.ui.str('ui_view_hint', 'tr'), ['Sol tuşla sürükle: döndür · ' ...
                'Tekerlek: yakınlaştır/uzaklaştır · Sağ tuşla sürükle: kaydır · Çift tıklama: sıfırla']);
            tc.verifyEqual(gbd.ui.str('ui_view_hint', 'en'), ...
                'Left-drag: rotate · Wheel: zoom · Right-drag: pan · Double-click: reset');
            tc.verifyEqual(gbd.ui.str('ui_view_reset', 'tr'), 'Görünümü sıfırla');
            tc.verifyEqual(gbd.ui.str('ui_view_reset', 'en'), 'Reset view');
        end

        function testLegendOfADrawing(tc)
            % one function writes the legend of a drawing for the 3-D view of the app and
            % for its figure: the row fig_<part> of each part in the language, its %s
            % from the counts of the drawing; a part without a count as it is
            p = struct('parts', {{'sun', 'planet', 'shaft'}}, 'counts', struct('planet', '3 + 5'));
            tc.verifyEqual(gbd.viz.partTexts(p, 'en'), {'sun gear', 'planets (3 + 5)', ...
                'shafts and propeller flange'});
            tc.verifyEqual(gbd.viz.partTexts(p, 'tr'), {'güneş dişli', 'planetler (3 + 5)', ...
                'miller ve pervane flanşı'});
            tc.verifyEqual(gbd.viz.partTexts(struct('parts', {{'shaft'}}, 'counts', struct()), 'en'), ...
                {'shafts and propeller flange'});
            tc.verifyError(@() gbd.viz.partTexts(p, 'de'), 'gbd:ui:lang');
        end

        function testSymbolsOfParametersAndTraceSymbols(tc)
            % one function writes a parameter id or a trace symbol as HTML: the symbol of
            % a parameter as the trace writes it, typeset; a parameter for a reader with
            % its label; trace and LaTeX symbols with sub- and superscripts and Greek letters
            tc.verifyEqual(gbd.ui.symbolHtml('n_prop_rpm'), 'n<sub>prop</sub>');
            tc.verifyEqual(gbd.ui.symbolHtml('M_tip_max'), 'M<sub>tip,max</sub>');
            tc.verifyEqual(gbd.ui.symbolHtml('D_prop_m'), 'D');
            tc.verifyEqual(gbd.ui.symbolHtml('omega_out_rads'), 'ω<sub>out</sub>');
            tc.verifyEqual(gbd.ui.symbolHtml('axis_layout'), '');          % a choice has none
            tc.verifyEqual(gbd.ui.symbolHtml('n_prop_rpm', 'tr'), 'Pervane devri (n<sub>prop</sub>)');
            tc.verifyEqual(gbd.ui.symbolHtml('M_tip_max', 'en'), ...
                'Cruise tip Mach limit (M<sub>tip,max</sub>)');
            tc.verifyEqual(gbd.ui.symbolHtml('axis_layout', 'en'), 'Propeller axis position');
            tc.verifyEqual(gbd.ui.symbolHtml('u_1,min'), 'u<sub>1,min</sub>');
            tc.verifyEqual(gbd.ui.symbolHtml('n_hunt_1'), 'n<sub>hunt,1</sub>');
            tc.verifyEqual(gbd.ui.symbolHtml('M_{tip,max}'), 'M<sub>tip,max</sub>');
            tc.verifyEqual(gbd.ui.symbolHtml('\Delta T'), 'Δ T');
            tc.verifyEqual(gbd.ui.symbolHtml('\sigma_{H,lim}'), 'σ<sub>H,lim</sub>');
            tc.verifyEqual(gbd.ui.symbolHtml('x^2'), 'x<sup>2</sup>');
            tc.verifyEqual(gbd.ui.symbolHtml('a<b'), 'a&lt;b');
            % every parameter has a readable name in both languages: no underscore, its
            % label in front
            defs = gbd.params.definitions();
            for d = defs
                for lang = {'tr', 'en'}
                    s = gbd.ui.symbolHtml(d.id, lang{1});
                    tc.verifyTrue(startsWith(regexprep(s, '<[^>]*>', ''), ...
                        strrep(gbd.ui.esc(d.(['label_' lang{1}])), '_', '')), d.id);
                    tc.verifyFalse(contains(s, '_'), d.id);
                end
            end
            tc.verifyEqual(gbd.ui.symbolHtml('SH_min', 'en'), ...
                'Smallest pitting safety factor (S<sub>H,min</sub>)');
            tc.verifyError(@() gbd.ui.symbolHtml('n_prop_rpm', 'de'), 'gbd:ui:lang');
        end

        % ---- the comparison of the architectures (gbd.ui.architectureRows)
        function testArchitectureRowsOfAnAutoRun(tc)
            % an automatic run over stand-ins, S1 of 52 kg and S2 of 50 kg ranked, S3
            % screened out by its coaxial axis: one row per candidate in catalog order,
            % every word from the dictionary in the language (no raw status, axis or
            % rotation id; the reason names an input by its label), the short name of a design's description or of the code (a
            % dash for a code without one), numbers in the format of the language, Δm
            % against the lightest candidate, here the selected design, which is the
            % highlighted row; the detail of a row is its code with the candidate's state
            % as the summary writes it
            res = autoRun(stubCatalog(struct('code', {'S1', 'S2', 'S3'}, 'mass', {52, 50, 50}, ...
                'axis', {'offset', 'offset', 'coaxial'}, 'rotation', {'opposite', 'same', 'opposite'})));
            tc.assertTrue(res.ok, res.message_en);
            tc.assertEqual(res.arch, 'S2');
            for lang = {'tr', 'en'}
                L = lang{1};
                T = gbd.ui.str(L);
                [t, selected, detail] = gbd.ui.architectureRows(res, L);
                tc.verifyEqual(t.Properties.VariableNames, {'code', 'name', 'axis', 'rotation', 'status', ...
                    'rank', 'mass', 'dm', 'eta', 'label', 'reason'}, L);
                tc.verifyEqual(t.code', ["S1" "S2" "S3"], L);
                tc.verifyEqual(t.name', string({res.catalog(1).describe(res.candidates(1).R.best, L).short, ...
                    res.catalog(2).describe(res.candidates(2).R.best, L).short, '—'}), L);
                tc.verifyEqual(t.axis', string({T.arch_axis_offset, T.arch_axis_offset, T.arch_axis_coaxial}), L);
                tc.verifyEqual(t.rotation', string({T.arch_rotation_opposite, T.arch_rotation_same, ...
                    T.arch_rotation_opposite}), L);
                tc.verifyEqual(t.status', string({T.arch_status_ranked, T.arch_status_ranked, ...
                    T.arch_status_screened}), L);
                tc.verifyEqual(t.rank', ["2" "1" ""], L);
                two = @(x) string(gbd.ui.fmt(x, L, 'Decimals', 2));
                tc.verifyEqual(t.mass', [two(52), two(50), ""], L);
                tc.verifyEqual(t.dm', [two(2), two(0), ""], L);
                tc.verifyEqual(t.label', repmat(string(T.arch_label_experimental), 1, 3), L);
                % a stand-in design holds no loads: its efficiency is a dash and the
                % reason says why; without a design the dash has the state's own reason
                [~, why] = gbd.calc.efficiency.candidate(res, res.candidates(1));
                why = gbd.ui.byLang(L, why{:});
                tc.verifyNotEmpty(why, L);
                tc.verifyEqual(t.eta', ["–" "–" "–"], L);
                tc.verifyEqual(t.reason', string({why, why, res.candidates(3).(['reason_' L])}), L);
                tc.verifyNotEmpty(t.reason(3), L);
                tc.verifyEqual(selected, 2, L);
                tc.verifyEqual(detail', ["S1: " + sprintf(T.sum_rank_value, '2', two(52)), ...
                    "S2: " + sprintf(T.sum_rank_value, '1', two(50)), ...
                    "S3: " + sprintf('%s. %s', T.arch_status_screened, t.reason(3))], L);
                for v = {'status', 'axis', 'rotation', 'label', 'reason'}
                    tc.verifyFalse(any(contains(t.(v{1}), '_')), [L ' ' v{1}]);
                end
                tc.verifyFalse(any(contains(detail, '_')), [L ' detail']);
                % the screened-out axis names the input by its label and the value asked
                % for by the name of its choice, in the language of the table
                defs = gbd.params.definitions();
                axis = defs(strcmp({defs.id}, 'axis_layout'));
                tc.verifySubstring(t.reason(3), sprintf('%s = %s', axis.(['label_' L]), ...
                    T.choice_axis_layout_offset), L);
            end
            tc.verifyTrue(all(matches(gbd.ui.architectureRows(res, 'tr').mass(1:2), regexpPattern('\d+,\d\d'))));
            tc.verifyTrue(all(matches(gbd.ui.architectureRows(res, 'en').mass(1:2), regexpPattern('\d+\.\d\d'))));
        end

        function testArchitectureRowsMeasureFromTheLightest(tc)
            % S1 of 50 kg is selected over S2 of 50.3 kg with hunting teeth: the lightest
            % wins, and Δm is measured from it, as the report gives it
            res = autoRun(stubCatalog(struct('code', {'S1', 'S2'}, 'mass', {50, 50.3}, ...
                'hunt', {false, true})));
            tc.assertTrue(res.ok, res.message_en);
            tc.assertEqual(res.arch, 'S1');
            [t, selected] = gbd.ui.architectureRows(res, 'tr');
            tc.verifyEqual(selected, 1);
            tc.verifyEqual(t.dm', ["0,00" "0,30"]);
            tc.verifyEqual(gbd.ui.architectureRows(res, 'en').dm', ["0.00" "0.30"]);
        end

        function testArchitectureRowsOfAForcedRun(tc)
            % a forced run holds the forced architecture's row only (not the others it
            % did not request); one that gives no design has its reason, no mass and no
            % highlighted row
            res = gbd.run(gbd.lib.studyCase(), 'Catalog', stubCatalog(struct('code', {'M1', 'S2'})));
            tc.assertTrue(res.ok, res.message_en);
            [t, selected] = gbd.ui.architectureRows(res, 'tr');
            tc.verifyEqual(t.code, "M1");
            tc.verifyEqual([t.status, t.rank, t.mass, t.dm, t.eta], ...
                [string(gbd.ui.str('arch_status_ranked', 'tr')), "1", "50,00", "0,00", "–"]);
            tc.verifyEqual(selected, 1);
            res = gbd.run(gbd.lib.studyCase(), 'Catalog', stubCatalog(struct('code', {'M1', 'S2'}, ...
                'fail', {'noset', ''})));
            tc.assertFalse(res.ok);
            [t, selected] = gbd.ui.architectureRows(res, 'en');
            tc.verifyEqual(t.code, "M1");
            tc.verifyEqual([t.status, t.rank, t.mass, t.dm, t.reason], ...
                [string(gbd.ui.str('arch_status_failed', 'en')), "", "", "", "no tooth set"]);
            tc.verifyEmpty(selected);
        end

        function testArchitectureRowsWithoutCandidates(tc)
            % no result, or a run that stopped at its inputs before the screening: no row
            for res = {[], gbd.run(struct('bogus', 1))}
                [t, selected, detail] = gbd.ui.architectureRows(res{1}, 'tr');
                tc.verifyEqual(height(t), 0);
                tc.verifyEqual(width(t), 11);
                tc.verifyEmpty(selected);
                tc.verifyEmpty(detail);
            end
            tc.verifyError(@() gbd.ui.architectureRows([], 'de'), 'gbd:ui:lang');
        end

        function testAShaftHasOneNameOnEveryPage(tc)
            % the calculators, the size list, the parts list and the drawings, the temperatures and
            % the special cases: the shafts of two planetary stages too, whose parts have ids of
            % their own (quill, inter)
            of = {'in', {'cad_part_quill', 'cadoil_shaft_inp', 'cadoil_shaft_quill', 'special_part_shaft_inp', ...
                    'special_part_shaft_quill', 'thermal_part_quill', 'torsion_link_input_shaft', 'sum_shaft_in'}
                'mid', {'cad_part_mid_shaft', 'cad_part_inter', 'cadoil_shaft_mid', 'cadoil_shaft_inter', ...
                    'special_part_shaft_mid', 'special_part_shaft_inter', 'thermal_part_mid_shaft', 'thermal_part_inter', ...
                    'torsion_link_mid_shaft', 'sum_shaft_mid'}
                'idler', {'cadoil_shaft_idler', 'special_part_shaft_idler'}
                'prop', {'cad_part_prop_shaft', 'cadoil_shaft_prop', 'special_part_shaft_prop', 'thermal_part_prop_shaft', ...
                    'torsion_link_prop_shaft', 'sum_shaft_prop'}};
            for lang = {'tr', 'en'}
                for k = 1:size(of, 1)
                    name = gbd.ui.upperFirst(gbd.ui.str(['calc_part_shaft_' of{k, 1}], lang{1}), lang{1});
                    for id = of{k, 2}
                        tc.verifyEqual(gbd.ui.upperFirst(gbd.ui.str(id{1}, lang{1}), lang{1}), name, id{1});
                    end
                end
            end
        end

        function testLabelWordOfAnArchitecture(tc)
            % one function writes the word of an architecture's label in a language: the
            % dictionary row of the label data/labels.csv records; a code without a record
            % is experimental
            for code = [{gbd.arch.catalog().code}, {'S1'}]
                for lang = {'tr', 'en'}
                    tc.verifyEqual(gbd.arch.labelWord(code{1}, lang{1}), ...
                        gbd.ui.str(['arch_label_' gbd.arch.label(code{1}).label], lang{1}), [code{1} ' ' lang{1}]);
                end
            end
            tc.verifyEqual(gbd.arch.labelWord('S1', 'tr'), 'deneysel');
            tc.verifyEqual(gbd.arch.labelWord("S1", 'en'), 'experimental');
            tc.verifyError(@() gbd.arch.labelWord('M1', 'de'), 'gbd:ui:lang');
        end

        function testProgressTextsOfAnyArchitecture(tc)
            % the progress of a run names the architecture being searched and how far the
            % run is; the line under Compute and the first message of the dialog name none
            tc.verifyEqual(sprintf(gbd.ui.str('ui_progress_msg', 'tr'), 'M2', 2, 3), 'M2 düzeni için tasarım aranıyor (2/3)…');
            tc.verifyEqual(sprintf(gbd.ui.str('ui_progress_msg', 'en'), 'M2', 2, 3), 'Searching for designs in arrangement M2 (2/3)…');
            for lang = {'tr', 'en'}
                for id = {'ui_computing', 'ui_progress_start'}
                    s = gbd.ui.str(id{1}, lang{1});
                    tc.verifyEmpty(regexp(s, 'M\d', 'once'), [id{1} ' ' lang{1}]);
                end
            end
        end

        function testTheSettlingNamesWhatItDoes(tc)
            % the words that gbd.size.settle and the runs in it give while the user waits: a sentence
            % with the number that grows, and for a round why the design is calculated anew
            for lang = {'tr', 'en'}
                said = {};
                for code = {'width_M2', 'weigh_M2', 'size_heat', 'size_grades'}
                    said{end + 1} = gbd.ui.progressText(code{1}, 37, NaN, lang{1}); %#ok<AGROW>
                    tc.verifySubstring(said{end}, '37', code{1});
                    tc.verifyEqual(contains(said{end}, 'M2'), endsWith(code{1}, 'M2'), code{1});
                end
                said{end + 1} = gbd.ui.progressText('size_teeth', NaN, NaN, lang{1}); %#ok<AGROW>
                for why = {'shafts', 'sump', 'materials', 'teeth', 'own', 'lighter', 'others'}
                    said{end + 1} = sprintf(gbd.ui.str(['size_round_' why{1}], lang{1}), 2); %#ok<AGROW>
                    tc.verifySubstring(said{end}, '2', why{1});
                end
                tc.verifyNumElements(unique(said), numel(said));
                tc.verifyTrue(all(strlength(said) > 20), lang{1});
            end
        end

        function testIsaOffsetWithItsSign(tc)
            % a day ISA + dT: a plus above ISA, a true minus (−) below it, the number in
            % the language and rounding of the function given
            tr = @(x) gbd.ui.fmt(x, 'tr');
            tc.verifyEqual(gbd.ui.isaText(20, tr), 'ISA+20 °C');
            tc.verifyEqual(gbd.ui.isaText(-25, tr), 'ISA−25 °C');
            tc.verifyEqual(gbd.ui.isaText(19.94, @(x) gbd.ui.fmt(x, 'tr', 'Significant', 3, 'Round', 'down')), ...
                'ISA+19,9 °C');
            tc.verifyEqual(gbd.ui.isaText(-2.51, @(x) gbd.ui.fmt(x, 'en', 'Significant', 2)), 'ISA−2.5 °C');
            tc.verifyFalse(contains(gbd.ui.isaText(-25, tr), {'+-', '+−', '-'}));
        end

        function testRangeDigitsKeepTheEndsInOrder(tc)
            % the fewest significant digits from the start at which the lower end rounded
            % up is not above the upper end rounded down
            tc.verifyEqual(gbd.ui.rangeDigits(1.1839, 31.42, 3), 3);
            tc.verifyEqual(gbd.ui.rangeDigits(24.8619, 24.8659, 3), 5);     % 24,9 > 24,8 at three
            tc.verifyEqual(gbd.ui.rangeDigits(24.8619, 24.8659, 5), 5);
            tc.verifyEqual(gbd.ui.rangeDigits(5, 5, 3), 3);                 % exact ends do not move
            tc.verifyEqual(gbd.ui.rangeDigits(2, 1, 3), 3);                 % an empty range: no mending
            tc.verifyEqual(gbd.ui.rangeDigits(NaN, 1, 4), 4);
        end
    end
end

function res = autoRun(C)
% The study as an automatic run over the catalog C (stand-ins).
S = gbd.lib.studyCase();
S.architecture = 'auto';
res = gbd.run(S, 'Catalog', C);
end

function [F, from] = shippedFormulas()
% Every TeX formula the app ships, once, and where it was found first: the formulas of
% the definitions, the calculators' formula rows in both languages, the rows of the
% dictionaries with a TeX command or a braced subscript or superscript, and the traces
% of a design of every architecture (designCase, its candidates' too) and of an
% automatic run on stand-ins for a flat-rated engine, whose trace starts with its flat
% rating (derived.flat) and ends with the ranking (arch.select).
F = {};
from = {};
defs = gbd.params.definitions();
for d = defs(~cellfun(@isempty, {defs.formula_tex}))
    F{end + 1} = char(d.formula_tex); %#ok<AGROW>
    from{end + 1} = ['definition ' d.id]; %#ok<AGROW>
end
tools = gbd.tools.catalog();
for t = tools(~cellfun(@isempty, {tools.calc}))
    P = t.calc().panels;
    for lang = {'tr', 'en'}
        rows = P.(['formulas_' lang{1}]);
        for k = 1:numel(rows)
            F{end + 1} = char(rows{k}); %#ok<AGROW>
            from{end + 1} = sprintf('%s formula %d (%s)', t.id, k, lang{1}); %#ok<AGROW>
        end
    end
end
T = readDictionary();
for lang = {'tr', 'en'}
    for k = 1:height(T)
        row = char(T.(lang{1})(k));
        if ~isempty(regexp(row, '\\[A-Za-z]+|[_^]\{', 'once'))
            F{end + 1} = row; %#ok<AGROW>
            from{end + 1} = sprintf('dictionary %s (%s)', T.id(k), lang{1}); %#ok<AGROW>
        end
    end
end
S = gbd.lib.studyCase();
S.architecture = 'auto';
[S.P_req_kW, S.flat_pct] = deal(700, 15);
runs = {'M0', designCase('M0'); 'M1', designCase('M1'); 'M2', designCase('M2'); ...
    'M3', designCase('M3'); 'M4', designCase('M4'); ...
    'auto, flat rating', gbd.run(S, 'Catalog', stubCatalog(struct('code', {'S1', 'S2'}, 'mass', {52, 50})))};
for r = 1:size(runs, 1)
    res = runs{r, 2};
    traces = [{res.trace}, arrayfun(@(c) c.trace, reshape(res.candidates, 1, []), 'UniformOutput', false)];
    for E = traces
        for e = reshape(E{1}, 1, [])
            F{end + 1} = char(e.formula_tex); %#ok<AGROW>
            from{end + 1} = sprintf('trace of %s, %s', runs{r, 1}, e.id); %#ok<AGROW>
        end
    end
end
keep = ~cellfun(@(f) isempty(strtrim(f)), F);
[F, first] = unique(F(keep), 'stable');
from = from(keep);
from = from(first);
end

function n = timesIn(s, word)
% How often word stands in the letters of s: within a run of letters, as a command name
% left without its backslash would (lceil in "lceilx", le in "le").
runs = regexp(s, '[A-Za-z]+', 'match');
n = sum(cellfun(@(r) numel(strfind(r, word)), runs));
end

function [T, files] = readDictionary()
% The rows of data/strings.csv and of every file of data/strings as written, one table,
% independent of gbd.ui.str; files the files read.
root = fileparts(fileparts(mfilename('fullpath')));
list = dir(fullfile(root, 'data', 'strings', '*.csv'));
files = [{fullfile(root, 'data', 'strings.csv')}, fullfile({list.folder}, {list.name})];
parts = cellfun(@(f) gbd.lib.readLibrary(f, {}), files, 'UniformOutput', false);
T = vertcat(parts{:});
end

function folder = dictionaryFolder(tc, main, others)
% A temporary data folder: strings.csv with the lines main and, in strings/, each file
% others{k, 1} with the lines others{k, 2}; none when others is empty. Deleted after
% the test.
folder = tempname;
mkdir(folder);
tc.addTeardown(@() rmdir(folder, 's'));
writeUtf8(fullfile(folder, 'strings.csv'), main);
if ~isempty(others)
    mkdir(fullfile(folder, 'strings'));
end
for k = 1:size(others, 1)
    writeUtf8(fullfile(folder, 'strings', others{k, 1}), others{k, 2});
end
end

function writeUtf8(file, lines)
fid = fopen(file, 'w');
fwrite(fid, unicode2native(sprintf('%s\n', lines{:}), 'UTF-8'), 'uint8');
fclose(fid);
end

function msg = verifyThrows(tc, f, id)
% The message of the error f raises, verified to have the identifier id.
msg = '';
try
    f();
    tc.verifyFail(sprintf('no error %s', id));
catch err
    tc.verifyEqual(err.identifier, id);
    msg = err.message;
end
end

function txt = readUtf8(file)
% A source file as text (UTF-8, independent of the Windows locale).
fid = fopen(file, 'r');
c = onCleanup(@() fclose(fid));
txt = native2unicode(fread(fid, Inf, '*uint8').', 'UTF-8');
end

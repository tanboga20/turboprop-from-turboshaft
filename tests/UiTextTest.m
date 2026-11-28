classdef UiTextTest < matlab.unittest.TestCase
%UITEXTTEST Texts of the interface: number formats of its two languages (gbd.ui.fmt and
%   its inverse gbd.ui.parseNum) and the dictionary data/strings.csv (gbd.ui.str).

    methods (Test)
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
            tc.verifyEqual(gbd.ui.fmt(-1234.5, 'en'), '-1,234.5');
            tc.verifyEqual(gbd.ui.fmt(-1234.5, 'tr'), '-1.234,5');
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
            tc.verifyEqual(gbd.ui.fmt(Inf, 'en'), 'Inf');
            tc.verifyEqual(gbd.ui.fmt(-Inf, 'en'), '-Inf');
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

        % ---- gbd.ui.str and data/strings.csv
        function testDictionaryRows(tc)
            T = readDictionary();
            tc.verifyEqual(T.Properties.VariableNames, {'id', 'tr', 'en'});
            tc.verifyEqual(numel(unique(T.id)), height(T), 'every id once');
            tc.verifyTrue(all(arrayfun(@(s) isvarname(char(s)), T.id)), 'ids are names');
            tc.verifyTrue(all(strlength(strtrim(T.tr)) > 0 & ~ismissing(T.tr)), 'Turkish text of every id');
            tc.verifyTrue(all(strlength(strtrim(T.en)) > 0 & ~ismissing(T.en)), 'English text of every id');
        end

        function testTextsOfBothLanguages(tc)
            tc.verifyEqual(gbd.ui.str('html_title', 'tr'), 'Hesap izi raporu');
            tc.verifyEqual(gbd.ui.str('html_title', 'en'), 'Calculation trace report');
            tc.verifySubstring(gbd.ui.str('ui_step1', 'tr'), 'Adım 1');
            tc.verifySubstring(gbd.ui.str('ui_step1', 'en'), 'Step 1');
            % a text holding the separator of the file reads whole
            tc.verifyEqual(gbd.ui.str('label_lightest', 'tr'), ...
                'en hafif geçerli tasarım (m_max_kg sınırının üstünde; iz: mass)');
            T = gbd.ui.str('en');
            tc.verifyEqual(T.prefix_parameter, 'parameter:');
            tc.verifyTrue(ischar(T.ui_compute));
            tc.verifyError(@() gbd.ui.str('no_such_text', 'tr'), 'gbd:ui:str');
        end

        function testReportTextsComeFromTheDictionary(tc)
            % the fixed texts of the report outputs live in data/strings.csv only
            root = fileparts(fileparts(mfilename('fullpath')));
            src = fileread(fullfile(root, '+gbd', '+report', 'private', 'texts.m'));
            tc.verifyFalse(contains(src, 'Hesap izi raporu'));
            tc.verifySubstring(src, 'gbd.ui.str');
        end
    end
end

function T = readDictionary()
% data/strings.csv as written, independent of gbd.ui.str.
root = fileparts(fileparts(mfilename('fullpath')));
T = gbd.lib.readLibrary(fullfile(root, 'data', 'strings.csv'), {});
end

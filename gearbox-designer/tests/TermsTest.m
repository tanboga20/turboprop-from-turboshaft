classdef TermsTest < matlab.unittest.TestCase
%TERMSTEST The glossary (data/terms.csv) as the pages use it: its words are found in the texts
%   with their endings and in every form a symbol is shown, a word of two meanings by the page
%   it stands on, and its links lead to pages. TermsCoverageTest looks for what it does not
%   explain, TermHelpTest tries the marks in a window.

    methods (Test)
        function testWordsAreFoundAsTheyAreWritten(tc)
            % the endings of both languages, small and capital letters, the forms of a symbol,
            % the year and the part of a standard; not a word that only begins alike
            cases = {
                'tr', 'Rulmanlar istenen ömre (L10) ulaşır.',             {'L_10'}, {}
                'tr', 'L_{10h}, L<sub>10</sub> ve L_10,req',              {'L_10'}, {}
                'tr', 'Çukurlaşmaya karşı emniyet katsayısı (SH) yeterli.', {'çukurlaşma', 'S_H'}, {}
                'tr', 'Dayanım payları ve limit yükün etkisi',            {'dayanım payı', 'limit yük'}, {}
                'tr', 'K_{\gamma}, K_γ ya da Kγ',                         {'K_γ'}, {}
                'tr', 'ISO 281:2007’ye göre',                             {'ISO 281'}, {}
                'tr', 'S_{H,min} ile S_F1',                               {'S_H', 'S_F'}, {}
                'tr', 'Girişimi önlemek için',                            {'girişim'}, {}
                'en', 'The critical speeds of two shafts',                {'kritik devir'}, {}
                'en', 'Pitting and DN',                                   {'çukurlaşma', 'DN değeri'}, {}
                'tr', 'Düzenleme, düzenli bakım, ISO 2810, SHA',          {}, {'düzen', 'ISO 281', 'S_H'}
                'en', 'The shafted key, kisoH',                           {}, {'a_ISO', 'S_H'}};
            T = gbd.terms.list();
            for k = 1:size(cases, 1)
                found = {T(gbd.terms.find(cases{k, 2}, cases{k, 1})).tr};
                tc.verifyTrue(all(ismember(cases{k, 3}, found)), [cases{k, 2} ': ' strjoin(found, ', ')]);
                tc.verifyFalse(any(ismember(cases{k, 4}, found)), [cases{k, 2} ': ' strjoin(found, ', ')]);
            end
        end

        function testAWordOfTwoMeaningsHasThatOfItsPage(tc)
            % "interference" on the page of the gear pair and on that of the shaft-hub joints
            T = gbd.terms.list();
            word = @(page) {T(gbd.terms.find('The interference is too large.', 'en', page)).tr};
            tc.verifyEqual(word('calc.gearpair'), {'girişim'});
            tc.verifyEqual(word('calc.shafthub'), {'sıkılık'});
            tc.verifyEqual(word(''), {'girişim'});
            % and a word with pages of its own only is no word of the glossary elsewhere
            tc.verifyEmpty(gbd.terms.find('Sıkılık yeterli.', 'tr', 'calc.gearpair'));
        end

        function testAPageExplainsItsOwnSymbols(tc)
            % the same letters mean the pitting of a gear and the slipping of a flange: each
            % calculator explains its symbols by its own names, with the values of its result,
            % and takes the text of the glossary only where that means the same
            for lang = {'tr', 'en'}
                gear = explained('gearpair', lang{1});
                bolt = explained('bolt', lang{1});
                T = gbd.terms.list();
                common = T(strcmp({T.tr}, 'S_H') & cellfun(@isempty, {T.where}));
                pitting = gbd.ui.esc(common.(['explain_' lang{1}]));
                tc.verifySubstring(gear('S_H'), pitting);
                tc.verifyTrue(isKey(bolt, 'S_H') && ~contains(bolt('S_H'), pitting), lang{1});
                S = gbd.calc.gearpair.spec();
                d = S.inputs(strcmp({S.inputs.id}, 'KA'));
                tc.verifySubstring(gear('K_A'), d.(['label_' lang{1}]));
                tc.verifySubstring(gear('K_A'), ['= ' gbd.ui.fmt(d.default, lang{1})]);
            end
            % the forms find the symbols as the page shows them, and no page has an error
            for e = gbd.tools.catalog()
                if ~isempty(e.calc)
                    m = explained(extractAfter(e.id, '.'), 'tr', e);
                    tc.verifyGreaterThan(m.Count, 0, e.id);
                end
            end
        end

        function testNoFormStandsForTwoEntries(tc)
            % two entries with the same word, or a further form that is the word of another,
            % would hide one of them; two meanings each name their pages
            T = gbd.terms.list();
            for lang = {'tr', 'en'}
                words = cell(0, 2);
                for k = 1:numel(T)
                    for f = T(k).(['forms_' lang{1}])
                        words(end + 1, :) = {f.pattern, k}; %#ok<AGROW>
                    end
                end
                [~, ~, same] = unique(words(:, 1));
                for j = reshape(find(accumarray(same, 1) > 1), 1, [])
                    k = unique([words{same == j, 2}]);
                    own = ~cellfun(@isempty, {T(k).where});
                    pages = [T(k(own)).where];
                    tc.verifyTrue(isscalar(k) || (nnz(~own) <= 1 && numel(unique(pages)) == numel(pages)), ...
                        sprintf('%s: %s', lang{1}, strjoin({T(k).tr}, ', ')));
                end
            end
        end

        function testEveryLinkLeadsToAPage(tc)
            T = gbd.terms.list();
            ids = {gbd.tools.catalog('All').id};
            pages = [{T.page}, T.where];
            tc.verifyEmpty(setdiff(pages(~cellfun(@isempty, pages)), ids));
        end

        function testTheSearchPutsTheWordFirst(tc)
            T = gbd.terms.list();
            tc.verifyEqual(numel(gbd.terms.search('', 'tr')), numel(T));
            for query = {'l10', 'L_10', 'Iso 281', 'çukur', 'fea'}
                k = gbd.terms.search(query{1}, 'tr');
                tc.assertNotEmpty(k, query{1});
                tc.verifyTrue(startsWith(gbd.tools.searchKey(strrep(T(k(1)).tr, '_', '')), ...
                    gbd.tools.searchKey(strrep(query{1}, '_', ''))), query{1});
            end
            tc.verifyEmpty(gbd.terms.search('qwertz', 'tr'));
        end

        function testThePageOfTheGlossary(tc)
            ctx = StubContext();
            f = uifigure('Visible', 'off');
            tc.addTeardown(@() delete(f));
            P = gbd.tools.help.GlossaryPage(uipanel(f, 'Position', [1 1 900 600]), ctx);
            T = gbd.terms.list();
            tc.verifyEqual(sort(shownEntries(P)), 1:numel(T));
            lookFor(P, 'goodman');
            shown = shownEntries(P);
            tc.verifyEqual(T(shown(1)).tr, 'Goodman');
            tc.verifyLessThan(numel(shown), numel(T));
            tc.verifySubstring(P.Entries.HTMLSource, 'data-open="calc.shaft"');
            P.Kind.Value = 'symbol';
            lookFor(P, '');
            tc.verifyEqual(unique({T(shownEntries(P)).kind}), {'symbol'});
            showEntry(P, 'L_10');
            tc.verifyEqual({T(shownEntries(P)).tr}, {'L_10'});
            tc.verifySubstring(P.Entries.HTMLSource, 'L<sub>10</sub>');
            lookFor(P, 'qwertz');
            tc.verifySubstring(P.Entries.HTMLSource, gbd.ui.str('terms_notfound', 'tr'));
            ctx.Lang = 'en';
            relabel(P);
            tc.verifySubstring(P.Entries.HTMLSource, gbd.ui.str('terms_notfound', 'en'));
        end
    end
end

function M = explained(name, lang, e)
% The explanations of the symbols of a calculator with its default inputs, by symbol.
if nargin < 3
    T = gbd.tools.catalog();
    e = T(strcmp({T.id}, ['calc.' name]));
end
spec = e.calc();
in = gbd.calc.defaults(spec);
out = [];
if startsWith(e.id, 'calc.')
    out = e.compute(in);
end
D = gbd.terms.local(gbd.terms.symbolsOf(e.id, spec, in, out, lang), lang, e.id);
M = containers.Map('KeyType', 'char', 'ValueType', 'char');
for k = 1:numel(D.symbols)
    M(D.symbols{k}{1}) = D.entries{D.symbols{k}{2}{1} + 1}.text;
end
end

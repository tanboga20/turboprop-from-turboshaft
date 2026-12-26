classdef TermHelpTest < matlab.unittest.TestCase
%TERMHELPTEST The explanations in the window (gbd.tools.TermHelp, data/terms.js): the words of the
%   glossary are marked in the labels, the tables and the cards of a page without any mark-up
%   in its texts, a click opens the explanation inside the window, the list of the page and
%   the keys work, and a look over the whole window takes no time a user would notice.
%   The script runs in a window that is drawn, so the window here is a visible one; where no
%   screen draws it the tests are left out.

    properties
        App
    end

    methods (TestClassSetup)
        function openTheWindow(tc)
            tc.App = GearboxDesigner('Visible', 'on', 'HistoryFile', '', 'SettingsFile', '', 'RecoveryFolder', '');
            tc.addTeardown(@() delete(tc.App));
            tc.App.UIFigure.Position = [20 60 980 640];
            openTool(tc.App, 'calc.gearpair');
            P = toolPage(tc.App, 'calc.gearpair');
            setInput(P, 'z1', 12);
            setInput(P, 'x1', -0.4);                % the pinion is undercut: a warning
            compute(P);
            drawnow;
            pause(3);
            tc.assumeNotEmpty(ask(termHelp(tc.App)), 'No screen draws the window.');
        end
    end

    methods (TestMethodSetup)
        function startInTurkish(tc)
            setLanguage(tc.App, 'tr');
            openTool(tc.App, 'calc.gearpair');
            hide(termHelp(tc.App));
        end
    end

    methods (Test)
        function testWordsAreMarkedByThemselves(tc)
            % in the window's labels and in the HTML parts, each known to the MATLAB side too
            for lang = {'tr', 'en'}
                setLanguage(tc.App, lang{1});
                R = look(tc, 'girişim');
                tc.verifyEmpty(R.error);
                tc.verifyTrue(all(ismember({'S_H', 'S_F', 'çukurlaşma', 'kısa süreli tork'}, R.marks(:, 2))), ...
                    [lang{1} ': ' strjoin(unique(R.marks(:, 2)), ', ')]);
                T = gbd.terms.list();
                for k = find(ismember(R.marks(:, 2), {T(~strcmp({T.kind}, 'symbol')).tr}))'
                    found = {T(gbd.terms.find(R.marks{k, 1}, lang{1}, 'calc.gearpair')).tr};
                    tc.verifyTrue(any(strcmp(found, R.marks{k, 2})), sprintf('%s: %s is marked as %s, found as %s', ...
                        lang{1}, R.marks{k, 1:2}, strjoin(found, ', ')));
                end
                % a calm page: a word is underlined once in a table or card, the rest at the mouse
                tc.verifyLessThan(nnz([R.marks{:, 3}]), size(R.marks, 1));
            end
        end

        function testAClickExplainsInsideTheWindow(tc)
            T = gbd.terms.list();
            t = T(strcmp({T.tr}, 'S_H'));
            for lang = {'tr', 'en'}
                setLanguage(tc.App, lang{1});
                look(tc, 'S_H');
                R = ask(termHelp(tc.App), struct('click', 'S_H'));
                tc.verifySubstring(R.box, extractBefore(t.(['explain_' lang{1}]), ':'));
                tc.verifySubstring(R.box, gbd.ui.str('terms_more', lang{1}));
                p = R.place;                        % left, top, width, height, of the window
                tc.verifyTrue(p(1) >= 0 && p(2) >= 0 && p(1) + p(3) <= p(5) && p(2) + p(4) <= p(6), mat2str(p));
            end
            hide(termHelp(tc.App));
            pause(0.5);
            R = ask(termHelp(tc.App));
            tc.verifyEmpty(R.box);
        end

        function testAWordInACardDoesNotLeadToTheField(tc)
            % the click on the word explains it; only one beside it goes to the input
            P = toolPage(tc.App, 'calc.gearpair');
            look(tc, 'girişim');
            R = ask(termHelp(tc.App), struct('click', 'girişim', 'within', '.card'));
            tc.verifySubstring(R.box, 'girişim');
            pause(0.5);
            tc.verifyEmpty(P.Highlighted);
        end

        function testTheListOfThePage(tc)
            look(tc, 'girişim');
            R = ask(termHelp(tc.App), struct('list', true));
            tc.verifySubstring(R.box, gbd.ui.str('terms_list', 'tr'));
            tc.verifySubstring(R.box, 'girişim');
            tc.verifyFalse(contains(R.box, 'aISO'));
        end

        function testASymbolHasItsNameAndValueOfThePage(tc)
            % K_A in the results: its label on this page and the value of this calculation
            look(tc, 'K_A');
            R = ask(termHelp(tc.App), struct('click', 'K_A'));
            P = toolPage(tc.App, 'calc.gearpair');
            d = P.Spec.inputs(strcmp({P.Spec.inputs.id}, 'KA'));
            tc.verifySubstring(R.box, gbd.ui.str('terms_here', 'tr'));
            tc.verifySubstring(R.box, sprintf('%s = %s', d.label_tr, gbd.ui.fmt(P.In.KA, 'tr')));
            % the symbols drawn beside the fields too, and every mark leads to its own word
            % after a calculation brought new symbols
            tc.verifyTrue(all(ismember({'z_1', 'm_n', 'b'}, R.marks(:, 2))), strjoin(unique(R.marks(:, 2)), ', '));
            compute(P);
            R = look(tc, 'σ_H');
            letters = @(s) regexprep(s, '[_{},\s]', '');
            T = gbd.terms.list();
            for k = reshape(find(contains(R.marks(:, 2), '_')), 1, [])
                words = R.marks(k, 2);              % and the further forms of its entry
                t = T(strcmp({T.tr}, words{1}));
                if ~isempty(t)
                    words = [words, {t(1).forms_tr.word}]; %#ok<AGROW>
                end
                tc.verifyTrue(any(startsWith(letters(R.marks{k, 1}), cellfun(letters, words, 'UniformOutput', false))), ...
                    sprintf('%s is marked as %s', R.marks{k, 1:2}));
            end
        end

        function testTheLinksOpenTheirPages(tc)
            openTerm(tc.App, 'help.glossary', 'S_H');
            tc.verifyEqual(currentTool(tc.App), 'help.glossary');
            T = gbd.terms.list();
            tc.verifyEqual({T(shownEntries(toolPage(tc.App, 'help.glossary'))).tr}, {'S_H'});
            openTerm(tc.App, 'calc.bearing', '');
            tc.verifyEqual(currentTool(tc.App), 'calc.bearing');
        end

        function testTheWordsAreMarkedAgainWhenThePageComesBack(tc)
            % the window holds only the pages opened last: a page that comes back is drawn anew,
            % and MATLAB may write a label a second time after its words were marked
            before = underlined();
            tc.assertGreaterThan(numel(before), 3);
            P = toolPage(tc.App, 'calc.gearpair');
            for id = {'calc.planetary', 'calc.bearing', 'calc.shafthub', 'calc.lube', 'calc.stack'}
                openTool(tc.App, id{1});
            end
            tc.assertEmpty(P.Root.Parent);                      % out of the window
            openTool(tc.App, 'calc.gearpair');
            after = underlined();
            tc.verifyEmpty(setdiff(before, after), ['not marked again: ' strjoin(setdiff(before, after), ', ')]);

            function names = underlined()
                drawnow;
                pause(4);
                R = ask(termHelp(tc.App));
                tc.assertNotEmpty(R);
                tc.verifyEmpty(R.error);
                names = unique(R.marks([R.marks{:, 3}] == 1, 2));
            end
        end

        function testALookIsQuick(tc)
            % with many pages built; the look runs beside MATLAB, after a page has opened
            for id = {'calc.bearing', 'calc.shaft', 'calc.bolt', 'design.validation'}
                openTool(tc.App, id{1});
            end
            drawnow;
            pause(1);
            ask(termHelp(tc.App));
            R = ask(termHelp(tc.App));
            tc.verifyLessThan(R.ms, 300);
        end
    end

    methods (Access = private)
        function R = look(tc, word)
            % The marks of the window once word is among them: its HTML parts load on their own.
            for k = 1:20
                R = ask(termHelp(tc.App));
                if any(strcmp(R.marks(:, 2), word))
                    return
                end
                pause(0.5);
            end
        end
    end
end

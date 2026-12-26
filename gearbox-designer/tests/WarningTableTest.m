classdef WarningTableTest < matlab.unittest.TestCase
%WARNINGTABLETEST The parts of a page that show their texts whole: the warning cards
%   (gbd.tools.WarningTable), the wrapped tables (gbd.tools.TextTable and those built on it)
%   and the height they give their grid row (gbd.tools.HtmlPart). No list of a page may cut
%   a message or its remedy, whatever its length, the size of the window or the language.

    methods (Test)
        function testEveryTextIsWhole(tc)
            % a long message and a long remedy stand in full in the card, their symbols
            % typeset, with the severity by word and the field they lead to
            [W, g] = list(tc, 900);
            w = warningsOf(3);
            for lang = {'tr', 'en'}
                update(W, w, lang{1}, @(id) ['Label of ' strrep(id, '_', ' ')]);
                html = W.Table.HTMLSource;
                for k = 1:numel(w)
                    for f = {'msg_', 'action_'}
                        tc.verifySubstring(html, gbd.ui.prose(w(k).([f{1} lang{1}]), 'html'));
                    end
                end
                tc.verifySubstring(html, 'σ<sub>H</sub>');
                tc.verifySubstring(html, gbd.ui.str('page_col_action', lang{1}));
                tc.verifyEqual(numel(strfind(html, 'Label of ')), 2);   % the third has no field
                tc.verifyEmpty(notationLeaks(textOf(regexprep(html, '<(style|script)>.*?</\1>', ''))));
            end
            tc.verifyGreaterThan(g.RowHeight{1}, 200);
        end

        function testWorstFirst(tc)
            % the errors, then the warnings, then the notes, each in the order of the
            % result; rows and click count the warnings as they were given
            [W, ~, clicked] = list(tc, 900);
            w = warningsOf(6);                          % error, warning, info, error, ...
            update(W, w, 'tr', @(id) id);
            tc.verifyEqual(order(W), [1 4 2 5 3 6]);
            html = W.Table.HTMLSource;
            at = arrayfun(@(k) strfind(html, w(k).msg_tr(1:12)), [1 4 2 5 3 6]);
            tc.verifyTrue(issorted(at, 'strictascend'));
            R = rows(W);
            tc.verifyEqual(R(:, 1)', repmat({'Hata', 'Uyarı', 'Bilgi'}, 1, 2));
            for k = 1:6
                tc.verifySubstring(R{k, 2}, w(k).msg_tr(1:12));
            end
            click(W, 2);
            tc.verifyEqual(clicked(), 'mn_mm');
            % a click in the page names the same number
            tc.verifySubstring(html, 'data-click="5"');
            W.Table.HTMLEventReceivedFcn(W.Table, struct('HTMLEventName', 'click', 'HTMLEventData', '4'));
            tc.verifyEqual(clicked(), 'KA');
            % a number of each severity, to show one alone
            for s = {'Hata 2', 'Uyarı 2', 'Bilgi 2'}
                tc.verifySubstring(html, s{1});
            end
        end

        function testNoneAndOne(tc)
            % no warning says so, before a result that they come later; one warning has no
            % count above it
            [W, g] = list(tc, 900);
            none = gbd.calc.warn();
            for lang = {'tr', 'en'}
                update(W, none, lang{1}, @(id) id);
                tc.verifySubstring(W.Table.HTMLSource, gbd.ui.str('page_warnings_none', lang{1}));
                update(W, none, lang{1}, @(id) id, false);
                tc.verifySubstring(W.Table.HTMLSource, gbd.ui.str('page_warnings_later', lang{1}));
            end
            tc.verifyEmpty(rows(W));
            tc.verifyLessThan(g.RowHeight{1}, 40);
            update(W, warningsOf(1), 'tr', @(id) id);
            tc.verifyFalse(contains(W.Table.HTMLSource, 'class="counts"'));
            tc.verifySize(rows(W), [1 4]);
        end

        function testHeightFollowsTheText(tc)
            % more warnings take more height; the height the page reports is taken, whatever
            % height the row was given; a row '1x' keeps its own. (A hidden window is not
            % laid out: the narrow one stands in the pictures)
            [W, g] = list(tc, 1000);
            update(W, warningsOf(2), 'tr', @(id) id);
            two = g.RowHeight{1};
            update(W, warningsOf(10), 'tr', @(id) id);
            ten = g.RowHeight{1};
            tc.verifyGreaterThan(ten, 3 * two);
            g.RowHeight{1} = 170;                       % as a page that knew only tables did
            W.Table.HTMLEventReceivedFcn(W.Table, struct('HTMLEventName', 'height', 'HTMLEventData', 640));
            tc.verifyEqual(g.RowHeight{1}, 642);
            g.RowHeight{1} = '1x';
            W.Table.HTMLEventReceivedFcn(W.Table, struct('HTMLEventName', 'height', 'HTMLEventData', 900));
            tc.verifyEqual(g.RowHeight{1}, '1x');
        end

        function testTablesWrap(tc)
            % the cells of a table are whole and escaped, its state in the color of its
            % word; an empty table shows a dash
            fig = uifigure('Visible', 'off', 'Position', [60 60 800 500]);
            tc.addTeardown(@() delete(fig));
            g = uigridlayout(fig, [2 1], 'RowHeight', {'fit', 'fit'});
            T = gbd.tools.TextTable(g, {'main', 'number', 'state', 'text'});
            long = repmat('uzun bir açıklama & devamı ', 1, 12);
            show(T, {'Ad', 'Değer', 'Durum', 'Açıklama'}, {'x', '1,2', 'Uygun', long; 'y', '3', 'Uygun değil', 'kısa'}, ...
                {'pass', 'finding'});
            html = T.Component.HTMLSource;
            tc.verifySubstring(html, gbd.ui.esc(long));
            tc.verifySubstring(html, '<span class="pill pass">Uygun</span>');
            tc.verifySubstring(html, '<span class="pill finding">Uygun değil</span>');
            tc.verifyEqual(T.Data{1, 4}, long);
            tc.verifySubstring(html, 'data-head="Açıklama"');      % its heading in a narrow page
            tc.verifyGreaterThan(g.RowHeight{1}, 100);
            show(T, {'Ad', 'Değer', 'Durum', 'Açıklama'}, cell(0, 4));
            tc.verifySubstring(T.Component.HTMLSource, 'class="none"');
        end

        function testStateWords(tc)
            % the three words of a state, one place for every table
            word = @(s) {gbd.ui.stateWord(s, 'tr'), gbd.ui.stateWord(s, 'en')};
            tc.verifyEqual(word('pass'), {'Uygun', 'Passed'});
            tc.verifyEqual(word(true), word('pass'));
            tc.verifyEqual(word('finding'), {'Uygun değil', 'Failed'});
            tc.verifyEqual(word('fail'), word('finding'));
            tc.verifyEqual(word(false), word('finding'));
            tc.verifyEqual(word('not_evaluated'), {'Değerlendirilemedi', 'Not evaluated'});
            tc.verifyError(@() gbd.ui.stateWord('ok', 'tr'), 'gbd:ui:state');
        end

        function testShortNumbers(tc)
            % three digits in a sentence, more when the rounding would cross the limit
            f = @gbd.ui.fmtShort;
            tc.verifyEqual({f(1.5439, 'tr'), f(1.5439, 'en'), f(5231.4, 'tr')}, {'1,54', '1.54', '5.231'});
            tc.verifyEqual(f(1.198, 'tr', 1.2), '1,198');
            tc.verifyEqual(f(1.19996, 'en', 1.2), '1.19996');
            tc.verifyEqual(f(1.2004, 'en', 1.2), '1.2004');
            tc.verifyEqual(f(1.2, 'tr', 1.2), '1,2');
            tc.verifyEqual(f(Inf, 'tr', 1.2), '∞');
        end
    end
end

function [W, g, clicked] = list(tc, width)
% An empty list in a hidden window of the given width, its grid, and what was clicked last.
fig = uifigure('Visible', 'off', 'Position', [60 60 width 700]);
tc.addTeardown(@() delete(fig));
g = uigridlayout(fig, [1 1], 'RowHeight', {'fit'}, 'Padding', [0 0 0 0]);
last = containers.Map('KeyType', 'char', 'ValueType', 'any');
last('last') = '';
W = gbd.tools.WarningTable(g, @(field) keep(last, field));
drawnow;                                        % the width of the list
clicked = @() last('last');
end

function keep(map, field)
map('last') = field;
end

function w = warningsOf(n)
% n warnings, in turn an error, a warning and a note without a field; each with a long
% message (a symbol in it) and a long remedy in both languages.
kinds = {'error', 'warning', 'info'};
fields = {'z1', 'mn_mm', '', 'KA', 'b_mm', ''};
w = gbd.calc.warn();
for k = 1:n
    j = mod(k - 1, 6) + 1;
    w(k) = gbd.calc.warn(sprintf('w%d', k), fields{j}, kinds{mod(k - 1, 3) + 1}, ...
        {sprintf(['Uyarı no %d: temas gerilmesi (σ_H) izin verilen değeri aşıyor. Diş yanağı ' ...
        'zamanla çukurlaşır ve dişli gürültülü çalışır.'], 10 + k), ...
        sprintf(['Warning no %d: the contact stress (σ_H) exceeds the allowable one. The tooth flank ' ...
        'pits with time and the gear runs with noise.'], 10 + k)}, ...
        {'Diş genişliğini artır, en az 48 mm olmalı. Bu mümkün değilse modülü ya da diş sayısını artır.', ...
        'Raise the face width to at least 48 mm. If you cannot, raise the module or the number of teeth.'});
end
end

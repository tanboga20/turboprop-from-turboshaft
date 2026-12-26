classdef FailurePageTest < matlab.unittest.TestCase
%FAILUREPAGETEST The page "Failure analysis" (gbd.tools.design.FailurePage).

    methods (Test)
        function testPageWithoutADesign(tc)
            % the rules and the cases of service are there before any design, the rest is not
            P = page(tc, StubContext());
            tc.verifyEqual(P.StateLabel.Text, gbd.ui.str('failure_why_no_design', 'tr'));
            tc.verifyFalse(logical(P.Modes.Component.Visible));
            tc.verifySubstring(P.Levels.Body, 'CS-E 510');
            tc.verifyEqual(exportWhy(P), 'page_export_no_design');
            tc.verifyEmpty(document(P));
            tc.verifyEmpty(datasets(P));
        end

        function testPageOfADesignInBothLanguages(tc)
            ctx = StubContext();
            P = page(tc, ctx);
            ctx.Result = designCase('M1');
            designChanged(P);
            tc.verifyEmpty(P.StateLabel.Text);
            tc.verifySubstring(P.Answer.Body, 'Pervane mili');
            tc.verifySubstring(P.Modes.Body, gbd.ui.str('failure_state_waiting', 'tr'));
            ctx.Check = auditSample('fail');
            for lang = {'tr', 'en'}
                ctx.Lang = lang{1};
                relabel(P);
                t = @(key) gbd.ui.esc(gbd.ui.str(key, lang{1}));
                tc.verifySubstring(P.Answer.Body, t('failure_doc_note'));
                tc.verifyFalse(contains(P.Modes.Body, t('failure_state_waiting')));
                tc.verifyEqual(count(P.Single.Body, 'data-click="part:'), numel(P.F.single));
                tc.verifySubstring(P.Open.Body, t('failure_open_crack'));
                tc.verifyNotEmpty(findall(P.Axes, 'Tag', 'name'));
                B = document(P);
                tc.verifyNotEmpty(B);
                D = datasets(P);
                tc.verifyNotEmpty(D);
            end
        end

        function testAPartAndACalculationArePressed(tc)
            ctx = StubContext();
            ctx.Result = designCase('M1');
            ctx.Check = auditSample('pass');
            P = page(tc, ctx);
            tc.verifyEqual(P.Part, 'teeth');
            press(P, 'part:prop_shaft');
            tc.verifyEqual(P.Part, 'prop_shaft');
            own = P.F.modes(strcmp({P.F.modes.part}, 'prop_shaft'));
            tc.verifySubstring(P.Modes.Body, gbd.ui.esc(own(1).name_tr));
            tc.verifyFalse(contains(P.Modes.Body, gbd.ui.esc(P.F.modes(1).name_tr)));
            press(P, 'part:');
            tc.verifyEqual(count(P.Modes.Body, '<tr><td>'), numel(P.F.modes));
            press(P, 'tool:design.audit');
            tc.verifyEqual(ctx.Opened, 'design.audit');
            % a part that the next design does not have gives way to one it has
            press(P, 'part:planets');
            ctx.Result = designCase('M0');
            designChanged(P);
            tc.verifyEqual(P.Part, P.F.single(1).part);
        end

        function testAnOldResultIsMarked(tc)
            ctx = StubContext();
            ctx.Result = designCase('M1');
            ctx.Stale = true;
            P = page(tc, ctx);
            tc.verifyEqual(P.StateLabel.Text, gbd.ui.str('failure_why_stale', 'tr'));
            tc.verifyNotEmpty(exportWhy(P));
        end

        function testChainFitsASmallPage(tc)
            % the chain is drawn again when the page changes its size, and its words stay in their boxes
            ctx = StubContext();
            ctx.Result = designCase('M1');
            for w = [820 1100 1600]
                P = page(tc, ctx, w);
                fig = ancestor(P.Root, 'figure');
                fig.Visible = 'on';                     % only a window that is shown tells its size
                tc.assertTrue(waitFor(@() fits(P)), sprintf('%d px: the picture is drawn for another size than it has', w));
                box = getpixelposition(P.Axes);
                names = findall(P.Axes, 'Tag', 'name');
                tc.verifyNumElements(names, numel([P.F.tree.groups.items]));
                for t = names.'
                    tc.verifyLessThan(t.Position(2), box(4) - 40, sprintf('%d px: %s lies on the legend', w, strjoin(cellstr(t.String), ' ')));
                end
                for t = findall(P.Axes, 'Type', 'text').'
                    e = t.Extent;
                    tc.verifyLessThanOrEqual(e(1) + e(3), box(3) + 3, sprintf('%d px: %s', w, strjoin(cellstr(t.String), ' ')));
                end
            end
            P.Root.Position(3) = 1000;                  % the window is made smaller
            tc.verifyTrue(waitFor(@() fits(P)), 'the picture does not follow the window');
            at = getpixelposition(P.Axes);
            tc.verifyLessThan(at(3), 1000);
        end
    end
end

function P = page(tc, ctx, w)
if nargin < 3
    w = 1100;
end
fig = uifigure('Visible', 'off', 'Position', [40 40 w 760]);
tc.addTeardown(@() delete(fig));
P = gbd.tools.design.FailurePage(uipanel(fig, 'Position', [0 0 w 760], 'BorderType', 'none'), ctx);
end

function tf = fits(P)
% Whether the chain is drawn for the room it has: one unit is one pixel and the panel is filled.
at = getpixelposition(P.Axes);
panel = getpixelposition(P.Axes.Parent);
tf = panel(3) > 500 && abs(panel(3) - at(3) - 12) < 2 && all(abs([P.Axes.XLim(2) P.Axes.YLim(2)] - at(3:4)) < 2);
end

function tf = waitFor(test)
for k = 1:400                       % 100 s: a busy machine draws a window late
    drawnow;
    tf = test();
    if tf
        return
    end
    pause(0.25);
end
end

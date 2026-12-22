function zz_html(n, what)
% no app: n HTML parts ('html': gbd.tools.HtmlPart with a table, 'raw': bare uihtml) or n tables ('table') in a plain window,
% ten in a panel, every panel shown once and then hidden; after each panel a progress window and a drawnow
zz_log('=== %s %d', what, n); zz_mark('start', 120);
f = uifigure('Position', [100 100 1100 750]); drawnow; pause(2); W = matlab.internal.webwindowmanager.instance().windowList; zz_cpu(W(end).RemoteDebuggingPort); zz_log('%s', zz_js('hook'));
g = uigridlayout(f, [1 1]); old = [];
rows = strjoin(repmat({'<tr><td>S_H = 1,25</td><td>contact stress of the ring</td><td>1234 MPa</td></tr>'}, 1, 20), '');
for k = 1:ceil(n / 10)
    zz_mark(sprintf('panel %d', k)); t = tic; if ~isempty(old), old.Visible = 'off'; end
    p = uipanel(g); p.Layout.Row = 1; p.Layout.Column = 1; g.RowHeight = {'1x'}; g.ColumnWidth = {'1x'}; old = p; q = uigridlayout(p, [10 1], 'Scrollable', 'on', 'RowHeight', repmat({'fit'}, 1, 10));
    for j = 1:10
        switch what
            case 'raw', uihtml(q, 'HTMLSource', ['<html><body><table>' rows '</table></body></html>']);
            case 'html', H = gbd.tools.HtmlPart(q); show(H, ['<table>' rows '</table>']);
            case 'table', uitable(q, 'Data', repmat({'a', 'b', 3}, 20, 1));
        end
    end
    drawnow; a = toc(t); d = uiprogressdlg(f, 'Indeterminate', 'on'); drawnow; close(d); drawnow; zz_log('%d built %.1f all %.1f s %s', k * 10, a, toc(t), zz_js());
end
zz_log('   %s', zz_procs()); zz_cpu(); pause(12); zz_log('@@ GOOD'); zz_mark('');
end

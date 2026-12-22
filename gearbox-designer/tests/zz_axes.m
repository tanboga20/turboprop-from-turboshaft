function zz_axes(n, how, vis)
% no app at all: n uiaxes in a plain window, each in its own panel; how: 'shown' (every panel seen once, then hidden),
% 'never' (hidden from the start), 'all' (all seen at once); after each a progress window and a drawnow
if nargin < 3, vis = 'on'; end
fast = endsWith(how, '-fast'); how = erase(how, '-fast');      % -fast: nothing drawn before the last one is there
zz_log('=== axes %d %s %s', n, how, vis); zz_mark('start', 90);
f = uifigure('Visible', vis, 'Position', [100 100 900 600]); drawnow; pause(2); zz_log('%s', zz_js('hook'));
g = uigridlayout(f, [1 1]); h = gobjects(1, n);
for k = 1:n
    zz_mark(sprintf('axes %d', k)); t = tic;
    if strcmp(how, 'all'), if k == 1, g.RowHeight = repmat({'1x'}, 1, ceil(n / 4)); g.ColumnWidth = repmat({'1x'}, 1, 4); end, h(k) = uipanel(g);
    else
        if k > 1, h(k - 1).Visible = 'off'; end
        h(k) = uipanel(g, 'Visible', matlab.lang.OnOffSwitchState(strcmp(how, 'shown'))); h(k).Layout.Row = 1; h(k).Layout.Column = 1; g.RowHeight = {'1x'}; g.ColumnWidth = {'1x'};
    end
    ax = uiaxes(uigridlayout(h(k), [1 1])); plot(ax, rand(50, 3)); title(ax, sprintf('%d', k));
    if fast, continue, end
    drawnow; if strcmp(vis, 'on'), d = uiprogressdlg(f); drawnow; close(d); drawnow; end
    zz_log('%d %.2f s %s', k, toc(t), zz_js());
end
if fast, zz_mark('drawnow after all'); t = tic; if strcmp(vis, 'on'), d = uiprogressdlg(f); end, drawnow; zz_log('all drawn %.2f s %s', toc(t), zz_js()); if strcmp(vis, 'on'), close(d); end, end
zz_mark('again'); t = tic; for k = 1:n, title(h(k).Children(1).Children(1), 'new'); end, drawnow; zz_log('all changed %.2f s %s', toc(t), zz_js());
zz_mark('show first'); t = tic; h(n).Visible = 'off'; h(1).Visible = 'on'; drawnow; zz_log('first shown %.2f s %s', toc(t), zz_js());
zz_log('   %s', zz_procs()); zz_log('@@ GOOD'); zz_mark('');
end

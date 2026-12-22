function zz_app(varargin)
% every page in one window, a progress window and a drawnow after each; then the user's steps
o = struct('Visible', 'on', 'Order', 'menu', 'Real', false, 'Dialog', true, 'Only', '', 'Not', '', 'Limit', 120, 'Js', true, 'Draw', true, 'Terms', true, 'Strip', '');
for k = 1:2:numel(varargin), o.(varargin{k}) = varargin{k + 1}; end
zz_log('=== app %s', jsonencode(o)); zz_mark('start', o.Limit);
if ~o.Terms, setenv('ZZ_NOTERMS', '1'); end
app = GearboxDesigner('Visible', o.Visible, 'RecoveryFolder', tempname);
W = matlab.internal.webwindowmanager.instance().windowList; if ~isempty(W), zz_cpu(W(end).RemoteDebuggingPort); end
if o.Js, drawnow; pause(2); zz_log('%s', zz_js('hook')); end
if ~o.Real
    if exist('zz_res.mat', 'file'), S = load('zz_res.mat'); res = S.res; else, zz_mark('designCase', 600); res = designCase('M1'); save('zz_res.mat', 'res', '-v7'); zz_mark('start', o.Limit); end
    app.RunFcn = @(varargin) res;
end
enterStudy(app); step('first compute', @() compute(app)); info();
T = gbd.tools.catalog(); id = {T.id};
if ~isempty(o.Only), id = id(~cellfun(@isempty, regexp(id, o.Only, 'once'))); end
if ~isempty(o.Not), id = id(cellfun(@isempty, regexp(id, o.Not, 'once'))); end
if strcmp(o.Order, 'reverse'), id = flip(id); end
for k = 1:numel(id)
    if mod(k, 12) == 0, zz_cpu(), end              % the busy functions while this page opens
    zz_mark(['open ' id{k}]); t = tic; openTool(app, id{k}); a = toc(t);
    zz_mark(['drawnow after ' id{k}]); t = tic;
    if ~o.Draw, zz_log('%2d %-22s open %.1f', k, id{k}, a); continue, end      % the next page at once, nothing drawn between
    if o.Dialog && strcmp(o.Visible, 'on'), d = uiprogressdlg(app.UIFigure, 'Indeterminate', 'on'); drawnow; close(d); end
    drawnow; b = toc(t); zz_mark(['js after ' id{k}]);
    if o.Js, j = zz_js(); else, j = ''; end
    zz_log('%2d %-22s open %.1f drawnow %.1f %s%s', k, id{k}, a, b, zz_state(), j);
    if ~isempty(o.Strip), zz_mark(['strip after ' id{k}]); R = pageRoot(app, id{k});   % what the page leaves behind, taken away
        if strcmp(o.Strip, 'page'), delete(R.Children); else, delete(findall(R, 'Type', o.Strip)); end, drawnow; end
    if mod(k, 10) == 0, zz_log('   %s', zz_procs()); end
end
info(); zz_cpu(); pause(12); zz_log('   that was the browser while MATLAB did nothing');
if ~isempty(o.Strip), for k = 1:3, zz_mark('dialog'); t = tic; d = uiprogressdlg(app.UIFigure, 'Indeterminate', 'on'); drawnow; close(d); drawnow; zz_log('dialog %.1f s', toc(t)); end, zz_log('@@ GOOD'); zz_mark(''); return, end
step('compute 2', @() compute(app)); info(); step('compute 3', @() compute(app));
folder = tempname; mkdir(folder); saved = saveProject(app, fullfile(folder, 'toolbox'));
step('project', @() openProject(app, saved)); step('language', @() setLanguage(app, 'en')); step('compute 4', @() compute(app)); info();
zz_log('@@ GOOD'); zz_mark('');
    function step(name, f)
        zz_mark(name); t = tic; f(); drawnow; zz_log('%s %.1f s', name, toc(t));
    end
    function info()
        zz_mark('info'); zz_log('   %s', zz_procs()); zz_log('   %s', zz_state()); if o.Js, zz_log('   %s', zz_js()); end
    end
end

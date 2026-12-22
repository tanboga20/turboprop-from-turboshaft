function glook(what, langs)
% Pictures of the explanations, from the real screen (exportapp leaves the box out).
if nargin < 1, what = {'time', 'bearing', 'result', 'trace', 'glossary'}; end
if nargin < 2, langs = {'tr', 'en'}; end
out = fullfile(pwd, 'ci_out'); if ~isfolder(out), mkdir(out); end
diary(fullfile(out, 'look.txt'));
if any(strcmp(what, 'time'))
    t = tic; gbd.tools.catalog(); fprintf('catalog %.2f s\n', toc(t));
    t = tic; T = gbd.terms.list(); fprintf('list of %d entries %.2f s\n', numel(T), toc(t));
    t = tic; D = gbd.terms.windowData(); fprintf('window data %.2f s\n', toc(t));
    t = tic; s = jsonencode(D); fprintf('json %.2f s, %d letters\n', toc(t), numel(s));
end
folder = tempname; mkdir(folder);
t = tic;
app = GearboxDesigner('Visible', 'on', 'HistoryFile', '', 'SettingsFile', '', 'RecoveryFolder', '');
fprintf('window %.2f s\n', toc(t));
closer = onCleanup(@() delete(app));
app.UIFigure.Position = [10 45 1004 690];
drawnow; pause(6);
H = termHelp(app);
fprintf('ready %d\n', H.Ready);
if any(strcmp(what, 'time'))
    for id = {'calc.gearpair', 'calc.bearing', 'calc.shaft', 'design.validation'}
        t = tic; openTool(app, id{1}); drawnow; a = toc(t); R = ask(H); R2 = ask(H);
        fprintf('%s: opened in %.2f s; first look %.0f ms, next %.0f ms, %d marks, %d documents, %s\n', id{1}, a, R.ms, R2.ms, size(R.marks, 1), R.docs, R.error);
    end
end
for lang = langs
    setLanguage(app, lang{1});
    if any(strcmp(what, 'own'))
        openTool(app, 'calc.gearpair'); P = toolPage(app, 'calc.gearpair'); compute(P); pause(3);
        R = ask(H, struct('click', 'K_A')); report('own symbol', R); shot(out, ['own_symbol_' lang{1}]); hide(H);
        if ~isPanelOpen(P, 'formulas'), togglePanel(P, 'formulas'); end, pause(8);
        scroll(P.Warnings.Table.Parent, P.Panels.formulas.Body); pause(2);
        R = ask(H, struct('formula', true, 'which', 5)); report('own formula', R); shot(out, ['own_formula_' lang{1}]); hide(H);
        openTool(app, 'calc.bolt'); P = toolPage(app, 'calc.bolt'); compute(P); pause(3);
        R = ask(H, struct('click', 'S_H')); report('bolt S_H', R); shot(out, ['bolt_SH_' lang{1}]); hide(H);
        openTool(app, 'design.validation'); pause(3); P = toolPage(app, 'design.validation');
        R = ask(H); report('validation', R); shot(out, ['validation1_' lang{1}]);
        d = P.DeviationTable.Data; P.DeviationTable.Data = d(end:-1:1, :); pause(2);
        R = ask(H); report('validation turned', R); shot(out, ['validation2_' lang{1}]); P.DeviationTable.Data = d; pause(1);
        app.UIFigure.Position = [10 45 900 600]; openTool(app, 'calc.bearing'); P = toolPage(app, 'calc.bearing'); compute(P); pause(3);
        R = ask(H, struct('click', 'L_10')); report('small', R); shot(out, ['small_' lang{1}]); hide(H);
        app.UIFigure.Position = [10 45 1004 690]; pause(1);
    end
    if any(strcmp(what, 'bearing'))
        openTool(app, 'calc.bearing'); P = toolPage(app, 'calc.bearing'); compute(P); pause(3);
        R = ask(H, struct('click', 'L_10')); report('bearing', R); shot(out, ['bearing_' lang{1}]);
        hide(H); R = ask(H, struct('list', true)); report('list', R); shot(out, ['list_' lang{1}]); hide(H);
        scroll(P.Warnings.Table.Parent, P.ResultsTable.Component); pause(1);
        R = ask(H, struct('click', 'ISO 281')); report('results', R); shot(out, ['results_' lang{1}]); hide(H);
        openTool(app, 'calc.gearpair'); P = toolPage(app, 'calc.gearpair');
        setInput(P, 'x1', -0.4); setInput(P, 'z1', 12); compute(P); pause(3);
        scroll(P.Warnings.Table.Parent, P.Warnings.Table); pause(1);
        R = ask(H, struct('click', 'S_H')); report('warning', R); shot(out, ['warning_' lang{1}]); hide(H);
        if ~isPanelOpen(P, 'formulas'), togglePanel(P, 'formulas'); end, pause(6);
        scroll(P.Warnings.Table.Parent, P.Panels.formulas.Body); pause(2);
        R = ask(H, struct('formula', true)); report('formula', R); shot(out, ['formula_' lang{1}]); hide(H);
    end
    if any(strcmp(what, 'glossary'))
        openTerm(app, 'help.glossary', ''); pause(2); shot(out, ['glossary_' lang{1}]);
        openTerm(app, 'help.glossary', 'L_10'); pause(2); shot(out, ['glossary1_' lang{1}]);
    end
end
if any(strcmp(what, 'result')) || any(strcmp(what, 'trace'))
    addpath(fullfile(pwd, 'tests'));
    enterStudy(app); compute(app); pause(2);
    for lang = langs
        f = fullfile(out, ['rapor_' lang{1}]); mkdir(f); gbd.report.writeHtml(app.Result, f, lang{1});
        P = toolPage(app, 'design.result'); setLanguage(app, lang{1});
        t = tic; h = gbd.report.doc.html(document(P), lang{1}); fprintf('document %.1f s, %d letters\n', toc(t), numel(h));
        gbd.io.writeAtomic(fullfile(out, ['belge_' lang{1} '.html']), h);
        [ok, why] = gbd.report.printPdf(fullfile(out, ['belge_' lang{1} '.html']), fullfile(out, ['belge_' lang{1} '.pdf'])); disp(ok); disp(why);
        openTool(app, 'design.result'); P = toolPage(app, 'design.result'); pause(3);
        shot(out, ['result_' lang{1}]);
        scroll(P.ResultCard.Parent, 'bottom'); pause(2);
        R = ask(H, struct('click', 'L_10')); report('scope', R); shot(out, ['scopeL10_' lang{1}]); hide(H);
        openTool(app, 'design.trace'); pause(3);
        for k = 1:numel(app.Result.trace)
            if contains(app.Result.trace(k).id, 'bearing'), showTraceStep(app, k); break, end
        end
        pause(3);
        R = ask(H, struct('click', 'L_10')); report('trace', R); shot(out, ['trace_' lang{1}]); hide(H);
        R = ask(H, struct('formula', true)); report('trace formula', R); shot(out, ['traceformula_' lang{1}]); hide(H);
    end
end
diary off
end
function report(name, R)
if isempty(R), fprintf('%s: NO ANSWER\n', name); return, end
fprintf('%s: %d marks (%d underlined), %.0f ms, box: %s | place %s | %s\n', name, size(R.marks, 1), nnz([R.marks{:, 3}]), R.ms, strrep(R.box, newline, ' / '), mat2str(round(getf(R))), R.error);
[u, ~, j] = unique(strcat(R.marks(:, 2), ' <- ', R.marks(:, 1))); n = accumarray(j, 1);
fprintf('   %s\n', strjoin(compose('%s x%d', string(u), n), '; '));
end
function p = getf(R)
p = []; if isfield(R, 'place'), p = R.place(:)'; end
end
function shot(out, name)
pause(0.8); drawnow;
r = java.awt.Robot(); d = java.awt.Toolkit.getDefaultToolkit().getScreenSize();
im = r.createScreenCapture(java.awt.Rectangle(0, 0, d.width, d.height));
javax.imageio.ImageIO.write(im, 'png', java.io.File(fullfile(out, [name '.png'])));
end

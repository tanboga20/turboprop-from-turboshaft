function ownPages(id, which, folder, shots)
%OWNPAGES An engine of the user through the pages of the open app, as he goes through them.
%   ownPages(id, which, folder) opens GearboxDesigner in a hidden window, enters the inputs of
%   ownEngine(id, which) one after the other in the order of the pages, computes the design and
%   then opens every tool of the menu in both languages. A page that takes values from the
%   design takes the first set and computes. The outputs are written into folder, the project is
%   saved and opened in a new window. What was seen stands in folder/sayfalar.txt: the texts of
%   the status bar, an error of a page, every text on a page that names an engine of the library.
%   shots   ids of tools to take pictures of (exportScreenshot), {} for none
%   Shared helper of the tests (not a test itself).

if nargin < 4
    shots = {};
end
if ~isfolder(folder)
    mkdir(folder);
end
out = fopen(fullfile(folder, 'sayfalar.txt'), 'w', 'n', 'UTF-8');
closing = onCleanup(@() fclose(out));
app = GearboxDesigner('Visible', 'off');
ending = onCleanup(@() delete(app));
S = ownEngine(id, which).toStruct();
defs = gbd.params.definitions();
defs = defs(~strcmp({defs.kind}, 'derived'));
[~, ~, T] = ownEngine(id, which);
given = [{'engine_id'}, cellstr(T.param).'];
for d = defs(ismember({defs.id}, given))
    try
        setValue(app, d.id, S.(d.id));
    catch err
        say(out, 'input %s: %s\n', d.id, err.message);
    end
end
say(out, 'before the run, computing possible %d: %s\n', isComputeEnabled(app), app.StatusLabel.Text);
start = tic;
compute(app);
say(out, 'after the run (%.0f s): %s\n', toc(start), app.StatusLabel.Text);
if isempty(app.Result) || ~app.Result.ok
    exportScreenshot(app, fullfile(folder, 'sonuc_yok.png'));
    return
end
seen = containers.Map();
last = app.LastError;
for lang = {'tr', 'en'}
    setLanguage(app, lang{1});
    for e = gbd.tools.catalog()
        start = tic;
        note = '';
        try
            openTool(app, e.id);
            P = toolPage(app, e.id);
            if ~isempty(e.calc) && ~isempty(e.calc().fromDesign) && strcmp(lang{1}, 'tr')
                sets = e.calc().fromDesign(app.Result);
                if isempty(sets)
                    note = 'no set of the design';
                else
                    takeFromDesign(P, 1);
                    compute(P);
                    r = toolResult(app, e.id);
                    if isempty(r)
                        note = 'NO RESULT';
                    else
                        note = r.headline.state;
                    end
                end
            end
        catch err
            note = ['ERROR ' getReport(err, 'extended', 'hyperlinks', 'off')];
        end
        if ~isequal(app.LastError, last)
            last = app.LastError;
            note = [note ' LAST ERROR ' getReport(last, 'extended', 'hyperlinks', 'off')]; %#ok<AGROW>
        end
        say(out, '%s %s %.1f s %s | %s\n', lang{1}, e.id, toc(start), regexprep(note, '\s+', ' '), app.StatusLabel.Text);
        for t = texts(pageRoot(app, e.id))
            for h = regexp(t{1}, '.{0,80}(?<![A-Za-z0-9])(?:T700|CT7|PT6|T56)(?![0-9]).{0,60}', 'match')
                if ~isKey(seen, h{1})
                    seen(h{1}) = true;
                    say(out, '    names "%s"\n', regexprep(h{1}, '\s+', ' '));
                end
            end
        end
        if any(strcmp(shots, e.id))
            exportScreenshot(app, fullfile(folder, [e.id '_' lang{1} '.png']));
        end
    end
end
setLanguage(app, 'tr');
write = {@() exportScript(app, folder), @() exportReport(app, folder), @() exportFigures(app, folder), ...
    @() exportWorkbook(toolPage(app, 'reports.excel'), folder)};
for f = write
    try
        x = f{1}();
        say(out, 'written: %s\n', strjoin(string(x), ', '));
    catch err
        say(out, 'not written: %s\n', getReport(err, 'extended', 'hyperlinks', 'off'));
    end
end
mass = gbd.arch.massOf(app.Result.R.best);
saved = saveProject(app, fullfile(folder, 'proje'));
delete(app);
app = GearboxDesigner('Visible', 'off');
openProject(app, saved);
if isempty(app.Result) || ~app.Result.ok
    say(out, 'opened again: no result, %s\n', app.StatusLabel.Text);
else
    say(out, 'opened again: %.6f kg, before %.6f kg, %s\n', gbd.arch.massOf(app.Result.R.best), mass, app.StatusLabel.Text);
end
end

function c = texts(root)
% Every text a page shows: labels, HTML, tables, drop-downs, buttons.
c = {};
for h = reshape(findall(root), 1, [])
    for f = {'Text', 'HTMLSource', 'Items', 'Data', 'String', 'Title'}
        if ~isprop(h, f{1})
            continue
        end
        v = h.(f{1});
        if istable(v)
            v = table2cell(v);
        end
        if ischar(v) || isstring(v)
            c = [c, reshape(cellstr(v), 1, [])]; %#ok<AGROW>
        elseif iscell(v)
            v = v(cellfun(@(x) ischar(x) || (isstring(x) && isscalar(x)), v));
            c = [c, reshape(cellfun(@char, v, 'UniformOutput', false), 1, [])]; %#ok<AGROW>
        end
    end
end
end

function say(out, form, varargin)
fprintf(out, form, varargin{:});
fprintf(form, varargin{:});
end

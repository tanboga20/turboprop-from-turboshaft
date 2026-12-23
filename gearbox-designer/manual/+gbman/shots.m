function S = shots(lang, outDir, names, opts)
%SHOTS The screenshots of the manual, taken from the app itself.
%   S = gbman.shots(lang, outDir) takes every screenshot of the written chapters
%   (gbman.shotList; manual/README.md) in lang, 'tr' or 'en', and writes each as
%   outDir/<shot>.png (the folder made when missing).
%   S = gbman.shots(lang, outDir, names) takes those of the cellstr names alone.
%   S = gbman.shots(lang, outDir, 'tools') takes one of each tool of gbd.tools.catalog
%   instead, <id with _ for .>.png: a calculator computed with its default inputs, any other
%   tool with the T700 study.
%   S = gbman.shots(..., Name, Value):
%     'Root'     the folder of the sources (manual of the app)
%     'Before'   f(app, name), called just before a picture is taken (tests)
%
%   The app opens in a hidden window of a fixed size and is brought to the state of each
%   screenshot (gbman.setups). Those of the same state share a window until it is crowded:
%   exportapp takes a second more for every hundred components, those of hidden pages too,
%   and did not come back from a window of fifteen hundred.
%   A screenshot of the chapter of a tool shows the title and the page of the tool, without
%   the empty part at its right and lower edge (the buttons at the right end of the title go
%   with it when nothing of the page reaches them); one of any other chapter, or with a callout
%   beside the page, the whole window. The callouts are numbered in their order; the place of
%   each is where the window draws the component it names, the page scrolled to show them.
%   The files hold the pixels alone: no time, no name of a program. A window that shows a
%   folder other than the example of gbman.setups, or the date of today, gives no picture.
%   The window needs a screen at least as large; a machine of GitHub gets one (largeScreen).
%
%   S is a struct array in the order taken: name, tool, setup, file, size [wide high],
%   scale (pixels of the image per pixel of the window), texts (what the window showed) and
%   callouts, a struct array with key, box [left top right bottom] of the control and at
%   [x y], the centre of its number, in pixels of the image.
%   Errors: gbman:shots for a list that does not hold, naming the file; gbman:setups and
%   gbman:callout, naming the screenshot; gbman:private for a window that shows something of
%   this computer; gbman:screen for a screen too small.

arguments
    lang {mustBeMember(lang, {'tr', 'en'})}
    outDir {mustBeTextScalar}
    names = {}
    opts.Root = manualFolder()
    opts.Before = []
end
CROWDED = 900;                                      % components of a window that is closed
[lang, outDir, root] = deal(char(lang), char(outDir), char(opts.Root));
if isequal(names, 'tools')
    R = toolRows();
else
    R = listedRows(root, cellstr(names));
end
S = struct('name', {}, 'tool', {}, 'setup', {}, 'file', {}, 'size', {}, 'scale', {}, 'texts', {}, 'callouts', {});
if isempty(R)
    return
end
if ~isfolder(outDir)
    mkdir(outDir);
end
for k = numel(R):-1:1
    try
        R(k).state = gbman.setups(R(k).setup, lang, R(k).chapter, root);
    catch err
        fail(err, R(k).name);
    end
end
largeScreen();
windows = arrayfun(@(r) r.state.window, R, 'UniformOutput', false);
for w = unique(windows, 'stable')
    app = [];
    for r = R(strcmp(windows, w{1}))
        try
            if isempty(app)
                app = r.state.open();
                closer = onCleanup(@() delete(app));
            end
            fig = r.state.page(app, r.tool);
            if ~isempty(opts.Before)
                opts.Before(app, r.name);
            end
            S(end + 1) = take(app, fig, r, lang, outDir); %#ok<AGROW>
            if numel(findall(app.UIFigure)) > CROWDED
                clear closer
                app = [];
            end
        catch err
            fail(err, r.name);
        end
    end
    clear closer
end
end

function s = take(app, fig, r, lang, outDir)
% One screenshot of the figure fig.
P = [];
if isequal(fig, app.UIFigure)
    P = toolPage(app, r.tool);
end
H = cellfun(@(key) controlOf(fig, P, key, lang), r.callouts, 'UniformOutput', false);
texts = shownTexts(fig);
refuseOwn(texts);
rest = holdStill(app); %#ok<NASGU>
[img, scale, B] = pictureWith(fig, H);
clear rest
page = false;
if ~isempty(P) && r.page                            % the title and the page of the tool
    high = fig.Position(4);
    p = getpixelposition(app.PageTitle.Parent.Parent, true);
    p = round([p(1), high - p(2) - p(4) + 2, p(1) + p(3) - 1, high - p(2) + 1] * scale);
    page = all(B(:, 1) >= p(1) & B(:, 2) >= p(2) - 1);
end
margin = round(14 * scale);                         % room for the numbers
if page
    img = img(p(2):min(p(4), size(img, 1)), [repmat(p(1), 1, margin), p(1):min(p(3), size(img, 2))], :);
    img(end + (1:margin), :, :) = repmat(img(end, 1, :), margin, size(img, 2));
    B = B + [margin 0 margin 0] - (p([1 2 1 2]) - 1);
end
[img, at] = markControls(img, B, scale);
if page
    bar = getpixelposition(app.TermsButton.Parent, true);       % the first of the buttons beside the title
    bar = round([bar(1), high - bar(2) + 1] * scale) + [margin 0] - (p(1:2) - 1);
    img = trimmed(img, margin, bar, any(B(:, 3) >= bar(1) & B(:, 2) <= bar(2)));
end
s = struct('name', r.name, 'tool', r.tool, 'setup', r.setup, 'file', fullfile(outDir, [r.name '.png']), ...
    'size', [size(img, 2), size(img, 1)], 'scale', scale, 'texts', {texts}, ...
    'callouts', struct('key', r.callouts, 'box', rowsOf(round(B)), 'at', rowsOf(at)));
gbd.io.writeAtomic(s.file, @(part) writePixels(part, img));
end

function c = rowsOf(A)
% The rows of a matrix as a 1xN cell, N 0 for none.
c = reshape(num2cell(A, 2), 1, []);
end

function img = trimmed(img, margin, bar, called)
% The image without the columns at its right edge that are all alike and the rows at its
% lower edge that are, a margin kept. bar [left bottom] is the corner of the buttons beside
% the title: they keep no empty page in the picture, unless a callout names one of them
% (called), and are whole or not there at all.
[high, wide, ~] = size(img);
x = double(img);
if ~called
    x(1:bar(2), bar(1):end, :) = repmat(x(1:bar(2), end, :), 1, wide - bar(1) + 1);
end
right = max([1, find(any(any(abs(x - x(:, end, :)) > 2, 1), 3), 1, 'last')]);
low = max([1; find(any(any(abs(x - x(end, :, :)) > 2, 2), 3), 1, 'last')]);
if right + margin >= bar(1)
    right = wide;
end
img = img(1:min(high, low + margin), 1:min(wide, right + margin), :);
end

% ---------------------------------------------------------------- the lists

function R = listedRows(root, names)
% The screenshots of the written chapters, all or those named, in the order of the manual.
R = newRow('', '', '', '', '');
R(1) = [];
T = gbman.shotList(root);
T = fillmissing(T, 'constant', "");
if ~isempty(names)
    other = setdiff(names, T.shot);
    if ~isempty(other)
        error('gbman:shots', 'No written chapter lists the screenshot %s.', strjoin(other, ', '));
    end
    T = T(ismember(T.shot, names), :);
end
tools = gbd.tools.catalog();
for k = 1:height(T)
    r = newRow(char(T.shot(k)), char(T.chapter(k)), char(T.tool(k)), char(T.setup(k)), char(T.callouts(k)));
    r.page = strcmp(r.chapter, strrep(r.tool, '.', '_'));
    if ~startsWith(r.name, [r.chapter '_'])
        error('gbman:shots', 'shots/%s.csv: the name %s does not start with that of the chapter.', r.chapter, r.name);
    elseif ~any(strcmp({tools.id}, r.tool))
        error('gbman:shots', 'shots/%s.csv: the app has no tool %s (%s).', r.chapter, r.tool, r.name);
    end
    R(end + 1) = r; %#ok<AGROW>
end
end

function R = toolRows()
% One screenshot of each tool the app has.
R = newRow('', '', '', '', '');
R(1) = [];
for e = gbd.tools.catalog()
    setup = 'study_done';
    if ~isempty(e.calc)
        setup = 'calc_default';
    end
    name = strrep(e.id, '.', '_');
    R(end + 1) = newRow(name, name, e.id, setup, ''); %#ok<AGROW>
    R(end).page = true;
end
end

function r = newRow(name, chapter, tool, setup, callouts)
keys = strtrim(strsplit(callouts, ','));
keys = reshape(keys(~cellfun(@isempty, keys)), 1, []);
r = struct('name', name, 'chapter', chapter, 'tool', tool, 'setup', setup, ...
    'callouts', {keys}, 'page', false, 'state', []);
end

function fail(err, name)
% The error of a screenshot with its name.
if ~startsWith(err.identifier, 'gbman:')
    err = MException('gbman:setups', '%s', getReport(err, 'extended', 'hyperlinks', 'off'));
end
error(err.identifier, '%s: %s', name, err.message);
end

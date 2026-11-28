function [file, info] = texImage(tex, file, maxWidth)
%TEXIMAGE PNG image of a formula, drawn by MATLAB's own LaTeX interpreter.
%   file = gbd.report.texImage(tex, file)
%   file = gbd.report.texImage(tex, file, maxWidth)
%   [file, info] = gbd.report.texImage(...)
%
%   tex is LaTeX math without the $ delimiters (the formula_tex of a trace entry), file
%   the PNG to write. The formula is drawn with text(..., 'Interpreter', 'latex') in an
%   invisible figure sized from the text extent and saved with exportgraphics at twice
%   the screen resolution (192 dpi), so shown at half its pixel size it has the font
%   size FONT_PT. A figure cannot be wider than the screen, and what lies outside it is
%   clipped, so a wide formula is broken into lines rather than drawn on one.
%   maxWidth is the widest line in screen pixels: by default MAX_WIDTH_PX, the formula
%   width of the HTML report; the trace view of the app, which is narrower, gives its own.
%
%   The formula is split at its top-level \quad and \qquad separators (outside braces
%   and \left ... \right pairs; a comma before a separator stays with its part) when
%     'width'    it is wider on one line than maxWidth,
%     'limit'    it is longer than the interpreter's limit of 1200 characters, or
%     'refused'  the interpreter refuses it as a whole (a parse error or one of its
%                internal limits, which some formulas under 1200 characters reach).
%   The parts are packed into lines no wider than maxWidth (a wider part gets a line of
%   its own) and drawn line by line, left-aligned; a line the interpreter refuses is
%   split again. A part the interpreter cannot draw on its own, or one wider than the
%   screen, raises gbd:report:tex and no file is written: a formula is never shown as
%   raw LaTeX.
%
%   info is a struct with the fields
%     lines    LaTeX of each drawn line (cell row); joined with '\quad ' they give the
%              formula back, but for its spacing
%     reason   '' when the formula is drawn on one line, else 'width', 'limit' or
%              'refused' (above)
%     width, height   size of the drawn formula in screen pixels (96 per inch); the
%              PNG is about twice as large
%     refused  how many times the interpreter refused a text here: the whole formula
%              and packed lines that had to be split again (0 when every text it was
%              given was drawn)
%   The interpreter's warning for a refused text is handled here: it is not printed and
%   lastwarn is left as it was, so info.refused is the way to see it. No figure stays
%   open.

FONT_PT = 13;          % formula font size
MAX_WIDTH_PX = 900;    % widest line by default (the HTML report), screen pixels
LIMIT = 1200;          % the interpreter's limit, characters with the $ delimiters
DPI = 192;             % twice the 96 pixels per inch of the screen
PAD = 4;               % pixels around the formula
GAP = 6;               % pixels between lines
SEP = '\quad ';        % separator of the parts on one line
SCENE = 'MATLAB:handle_graphics:exceptions:SceneNode';   % warning of a refused text

if ~((ischar(tex) && (isrow(tex) || isempty(tex))) || (isstring(tex) && isscalar(tex))) ...
        || strlength(strtrim(tex)) == 0
    error('gbd:report:tex', 'The formula must be non-empty LaTeX text.');
end
if nargin < 3
    maxWidth = MAX_WIDTH_PX;
end
tex = strtrim(char(tex));
file = char(file);

[lastMsg, lastId] = lastwarn;
state = warning('off', SCENE);
screen = get(groot, 'ScreenSize');
fig = figure('Visible', 'off', 'Units', 'pixels', 'Position', [0 0 400 200], ...
    'Color', 'w', 'HandleVisibility', 'off');
ax = axes(fig, 'Units', 'pixels', 'Position', [0 0 400 200], 'Visible', 'off');
cleanup = onCleanup(@() restore(fig, state, lastMsg, lastId, SCENE));
widest = screen(3) - 2 * PAD - 60;                % what a figure can hold
tallest = screen(4) - 2 * PAD - 120;
maxWidth = min(maxWidth, widest);

% ---- one line, or the parts of the formula packed into lines
reason = '';
refused = 0;
parts = {tex};
groups = {1};
if numel(tex) + 2 > LIMIT
    reason = 'limit';
else
    [w, ok] = measure(tex);
    if ~ok
        reason = 'refused';
        refused = refused + 1;
    elseif w > maxWidth
        reason = 'width';
    end
end
if ~isempty(reason)
    parts = splitTopLevel(tex);
    if numel(parts) == 1 && ~strcmp(reason, 'width')
        error('gbd:report:tex', 'The LaTeX interpreter cannot draw this formula (%s): %s', ...
            reason, tex);
    end
    pw = zeros(1, numel(parts));
    for k = 1:numel(parts)
        if numel(parts{k}) + 2 > LIMIT
            error('gbd:report:tex', 'A part of the formula is longer than %d characters: %s', ...
                LIMIT, parts{k});
        end
        [pw(k), ok] = measure(parts{k});
        if ~ok
            error('gbd:report:tex', 'The LaTeX interpreter cannot draw this part of the formula: %s', ...
                parts{k});
        end
    end
    groups = pack(pw, cellfun(@numel, parts));
end

% ---- draw the lines; a line the interpreter refuses is split in two
lines = cellfun(@(g) joinParts(parts(g)), groups, 'UniformOutput', false);
k = 1;
h = gobjects(1, 0);
while k <= numel(lines)
    [~, ok, hk] = measure(lines{k}, true);
    if ok
        h(k) = hk;
        k = k + 1;
        continue
    end
    delete(hk);
    refused = refused + 1;
    g = groups{k};
    if numel(g) == 1
        error('gbd:report:tex', 'The LaTeX interpreter cannot draw this part of the formula: %s', ...
            lines{k});
    end
    half = floor(numel(g) / 2);
    groups = [groups(1:k - 1), {g(1:half)}, {g(half + 1:end)}, groups(k + 1:end)];
    lines = [lines(1:k - 1), {joinParts(parts(g(1:half)))}, {joinParts(parts(g(half + 1:end)))}, ...
        lines(k + 1:end)];
end
E = reshape([h.Extent], 4, []);
widths = E(3, :);
heights = E(4, :);
W = max(widths) + 2 * PAD;
H = sum(heights) + GAP * (numel(lines) - 1) + 2 * PAD;
if max(widths) > widest || H > tallest
    error('gbd:report:tex', ['The formula does not fit the screen (%.0f x %.0f pixels) even ' ...
        'when split into lines: %s'], max(widths), H, tex);
end
fig.Position = [0 0 W H];
ax.Position = [0 0 W H];
y = H - PAD;
for k = 1:numel(h)
    y = y - heights(k);
    h(k).Position = [PAD, y, 0];
    y = y - GAP;
end
drawnow;
exportgraphics(fig, file, 'Resolution', DPI, 'BackgroundColor', 'white');
info = struct('lines', {lines}, 'reason', reason, 'width', max(widths), 'height', H - 2 * PAD, ...
    'refused', refused);

    function [w, ok, h] = measure(str, keep)
        % Width of one line drawn on its own (pixels) and whether the interpreter drew
        % it; h is the text, deleted unless keep.
        lastwarn('');
        h = text(ax, PAD, PAD, ['$' str '$'], 'Interpreter', 'latex', 'FontSize', FONT_PT, ...
            'Units', 'pixels', 'VerticalAlignment', 'bottom');
        drawnow;
        [~, id] = lastwarn;
        ok = ~strcmp(id, SCENE);
        w = h.Extent(3);
        if nargin < 2 || ~keep
            delete(h);
        end
    end

    function groups = pack(pw, nchar)
        % Parts in order on lines no wider than maxWidth and within LIMIT characters;
        % groups{j} holds the part numbers of line j.
        sepWidth = FONT_PT * 96 / 72;       % \quad is one em
        groups = {1};
        lineWidth = pw(1);
        lineChars = nchar(1) + 2;
        for j = 2:numel(pw)
            if lineWidth + sepWidth + pw(j) <= maxWidth && lineChars + numel(SEP) + nchar(j) <= LIMIT
                groups{end}(end + 1) = j;
                lineWidth = lineWidth + sepWidth + pw(j);
                lineChars = lineChars + numel(SEP) + nchar(j);
            else
                groups{end + 1} = j; %#ok<AGROW>
                lineWidth = pw(j);
                lineChars = nchar(j) + 2;
            end
        end
    end

    function s = joinParts(p)
        % Parts on one line, separated by \quad (strjoin would read the backslash as an
        % escape character).
        s = p{1};
        for j = 2:numel(p)
            s = [s SEP p{j}]; %#ok<AGROW>
        end
    end
end

function parts = splitTopLevel(tex)
% Pieces of tex between its top-level \quad and \qquad separators: outside braces and
% \left ... \right pairs. Escaped braces \{ \} do not count; spaces around a separator
% are dropped.
depth = 0;
cuts = zeros(0, 2);                    % first and last character of each separator
k = 1;
n = numel(tex);
while k <= n
    c = tex(k);
    if c == '\'
        j = k + 1;
        while j <= n && isAsciiLetter(tex(j))
            j = j + 1;
        end
        if j == k + 1                  % a control symbol such as \{ \, \\
            k = k + 2;
            continue
        end
        switch tex(k + 1:j - 1)
            case 'left'
                depth = depth + 1;
            case 'right'
                depth = depth - 1;
            case {'quad', 'qquad'}
                if depth == 0
                    cuts(end + 1, :) = [k, j - 1]; %#ok<AGROW>
                end
        end
        k = j;
    else
        if c == '{'
            depth = depth + 1;
        elseif c == '}'
            depth = depth - 1;
        end
        k = k + 1;
    end
end
edges = [0, reshape(cuts.', 1, []), n + 1];
parts = cell(1, size(cuts, 1) + 1);
for j = 1:numel(parts)
    parts{j} = strtrim(tex(edges(2 * j - 1) + 1:edges(2 * j) - 1));
end
parts = parts(~cellfun(@isempty, parts));
end

function tf = isAsciiLetter(c)
tf = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z');
end

function restore(fig, state, lastMsg, lastId, scene)
% Closes the figure, restores the warning state and, when the last warning is the
% handled one of a refused formula, the caller's lastwarn.
close(fig);
warning(state);
[~, id] = lastwarn;
if isempty(id) || strcmp(id, scene)
    lastwarn(lastMsg, lastId);
end
end

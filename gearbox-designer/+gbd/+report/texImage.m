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
%   As the last resort, a part still wider than maxWidth is broken at its top-level
%   binary + and - (outside braces and \left ... \right pairs): its terms follow each
%   other, each starting with its operator; a line that starts with one puts {} before
%   the operator, so TeX spaces it as a binary one, not a sign. The parts are packed into
%   lines no wider than maxWidth (a part or term wider than that gets a line of its own)
%   and drawn line by line, left-aligned; a line the interpreter refuses is split in
%   two, and a line drawn wider than maxWidth gives its last part to a line of its own.
%   A part the interpreter cannot draw on its own, or one wider than the screen, raises
%   gbd:report:tex and no file is written: a formula is never shown as raw LaTeX.
%
%   info is a struct with the fields
%     lines    LaTeX of each drawn line (cell row); joined with '\quad ' they give the
%              formula back, but for its spacing (inside a line, the parts follow each
%              other after a \quad, the terms of a broken part after a space) and the {}
%              before the operator of a line that starts with a term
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
TERM = ' ';            % separator of the terms of a broken part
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
seps = {''};           % what stands before each part on a line (nothing at a line start)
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
    seps = [{''}, repmat({SEP}, 1, numel(parts) - 1)];
    breakWideParts();
    groups = pack(pw, cellfun(@numel, parts));
end

% ---- draw the lines; a line the interpreter refuses is split in two, a line drawn
% wider than maxWidth (the packing estimates widths) puts its last part on a new line
lines = cellfun(@joinParts, groups, 'UniformOutput', false);
k = 1;
h = gobjects(1, 0);
while k <= numel(lines)
    [w, ok, hk] = measure(lines{k}, true);
    g = groups{k};
    if ok && (w <= maxWidth || numel(g) == 1)
        h(k) = hk;
        k = k + 1;
        continue
    end
    delete(hk);
    if ok
        cut = numel(g) - 1;
    else
        refused = refused + 1;
        if numel(g) == 1
            error('gbd:report:tex', 'The LaTeX interpreter cannot draw this part of the formula: %s', ...
                lines{k});
        end
        cut = floor(numel(g) / 2);
    end
    groups = [groups(1:k - 1), {g(1:cut)}, {g(cut + 1:end)}, groups(k + 1:end)];
    lines = [lines(1:k - 1), {joinParts(g(1:cut))}, {joinParts(g(cut + 1:end))}, lines(k + 1:end)];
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
        % groups{j} holds the part numbers of line j. Widths are estimated: a \quad is
        % one em, the space before a term about half an em (a binary operator's spaces).
        em = FONT_PT * 96 / 72;
        groups = {1};
        lineWidth = pw(1);
        lineChars = nchar(1) + 2;
        for j = 2:numel(pw)
            sepWidth = em;
            if strcmp(seps{j}, TERM)
                sepWidth = 0.5 * em;
            end
            if lineWidth + sepWidth + pw(j) <= maxWidth && lineChars + numel(seps{j}) + nchar(j) <= LIMIT
                groups{end}(end + 1) = j;
                lineWidth = lineWidth + sepWidth + pw(j);
                lineChars = lineChars + numel(seps{j}) + nchar(j);
            else
                groups{end + 1} = j; %#ok<AGROW>
                lineWidth = pw(j);
                lineChars = nchar(j) + 2;
            end
        end
    end

    function s = joinParts(g)
        % The parts numbered g on one line, each after its separator (strjoin would read
        % the backslash of \quad as an escape character); a line that starts with a term
        % of a broken part puts {} before its operator, for the spacing of a binary one.
        s = parts{g(1)};
        if strcmp(seps{g(1)}, TERM)
            s = ['{}' s];
        end
        for j = 2:numel(g)
            s = [s seps{g(j)} parts{g(j)}]; %#ok<AGROW>
        end
    end

    function breakWideParts()
        % The last resort: a part wider than maxWidth is replaced by its terms
        % (splitTerms), the first keeping the part's separator. A part with one term,
        % or with a term the interpreter cannot draw on its own, stays whole.
        j = 1;
        while j <= numel(parts)
            terms = {};
            if pw(j) > maxWidth
                terms = splitTerms(parts{j});
            end
            drawn = numel(terms) > 1;
            tw = zeros(1, numel(terms));
            t = 1;
            while drawn && t <= numel(terms)
                [tw(t), drawn] = measure(terms{t});
                t = t + 1;
            end
            if ~drawn
                j = j + 1;
                continue
            end
            parts = [parts(1:j - 1), terms, parts(j + 1:end)];
            seps = [seps(1:j), repmat({TERM}, 1, numel(terms) - 1), seps(j + 1:end)];
            pw = [pw(1:j - 1), tw, pw(j + 1:end)];
            j = j + numel(terms);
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

function terms = splitTerms(part)
% Terms of a part, cut before each binary + and - outside braces and \left ... \right
% pairs; each term after the first starts with its operator. A sign is binary after a
% letter, a digit or a closing ) ] } |; at the start, after an operator, an opening
% bracket or a control symbol (\, \{) it is unary and stays with what follows.
depth = 0;
cuts = zeros(1, 0);
last = '';                             % the last character that is not a space
n = numel(part);
k = 1;
while k <= n
    c = part(k);
    if c == '\'
        j = k + 1;
        while j <= n && isAsciiLetter(part(j))
            j = j + 1;
        end
        if j == k + 1                  % a control symbol such as \{ \} \, \;
            last = part(min(k + 1, n));
            k = k + 2;
            continue
        end
        switch part(k + 1:j - 1)
            case 'left'
                depth = depth + 1;
            case 'right'
                depth = depth - 1;
        end
        last = part(j - 1);
        k = j;
        continue
    end
    if c == '{'
        depth = depth + 1;
    elseif c == '}'
        depth = depth - 1;
    elseif any(c == '+-') && depth == 0 && ~isempty(last) && ...
            (isAsciiLetter(last) || (last >= '0' && last <= '9') || any(last == ')]}|'))
        cuts(end + 1) = k; %#ok<AGROW>
    end
    if c ~= ' '
        last = c;
    end
    k = k + 1;
end
edges = [1, cuts, n + 1];
terms = cell(1, numel(edges) - 1);
for j = 1:numel(terms)
    terms{j} = strtrim(part(edges(j):edges(j + 1) - 1));
end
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

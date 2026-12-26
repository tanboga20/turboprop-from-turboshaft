function S = readSettings(file)
%READSETTINGS The settings of the app window, read from its settings file.
%   S = gbd.io.readSettings(file) reads the JSON file file (gbd.io.writeSettings writes
%   it) and returns a struct with
%     lastTool          the id of the tool open when the window closed, '' for none
%     menuCollapsed     the menu was collapsed (Ctrl+B), false
%     collapsedGroups   the ids of the menu groups that were collapsed, 1xN cell, {}
%     windowPosition    [left bottom width height] of the window in pixels, [] for the
%                       window's own default (the middle of the screen); its normal
%                       position when it was maximised
%     windowMaximized   the window was maximised, false
%     recovered         true when file was damaged (see below), else false
%   Without the file (or with file '') every field is its default; so it is when the
%   file is there but cannot be opened (another program holds it), which is left as it
%   is. A file whose text is no JSON object is renamed <file>.bad (replacing an earlier one), the defaults are
%   returned and recovered is true, so the window can say so once. A field of the
%   wrong kind takes its default; a field the settings do not know is ignored. A window
%   position that falls on no screen (get(groot, 'MonitorPositions')) gives the
%   default position, so the window never opens out of sight.

S = struct('lastTool', '', 'menuCollapsed', false, 'collapsedGroups', {cell(1, 0)}, ...
    'windowPosition', [], 'windowMaximized', false, 'recovered', false);
file = char(file);
if isempty(file) || ~isfile(file)
    return
end
fid = fopen(file, 'r', 'n', 'UTF-8');
if fid < 0                                  % there but not to be opened now (another
    return                                  % program holds it): left as it is
end
text = fread(fid, [1 Inf], '*char');
fclose(fid);
try
    J = jsondecode(text);
catch
    J = [];
end
if ~(isstruct(J) && isscalar(J))
    S.recovered = true;
    try
        movefile(file, [file '.bad'], 'f');
    catch
    end
    return
end
if isfield(J, 'lastTool') && ischar(J.lastTool) && (isrow(J.lastTool) || isempty(J.lastTool))
    S.lastTool = J.lastTool;
    if isempty(S.lastTool)
        S.lastTool = '';
    end
end
if isfield(J, 'menuCollapsed') && islogical(J.menuCollapsed) && isscalar(J.menuCollapsed)
    S.menuCollapsed = J.menuCollapsed;
end
if isfield(J, 'collapsedGroups') && iscellstr(J.collapsedGroups)
    S.collapsedGroups = reshape(J.collapsedGroups, 1, []);
elseif isfield(J, 'collapsedGroups') && ischar(J.collapsedGroups) && isrow(J.collapsedGroups)
    S.collapsedGroups = {J.collapsedGroups};
end
if isfield(J, 'windowMaximized') && islogical(J.windowMaximized) && isscalar(J.windowMaximized)
    S.windowMaximized = J.windowMaximized;
end
if isfield(J, 'windowPosition') && isnumeric(J.windowPosition) && numel(J.windowPosition) == 4
    p = reshape(double(J.windowPosition), 1, []);
    if all(isfinite(p)) && all(p(3:4) > 0) && onScreen(p)
        S.windowPosition = p;
    end
end
end

function tf = onScreen(p)
% The window p overlaps a screen by at least 100 pixels across and 40 pixels up (or
% by the whole window, when it is smaller), enough to reach and move it.
tf = false;
M = get(groot, 'MonitorPositions');
for k = 1:size(M, 1)
    m = M(k, :);
    w = min(p(1) + p(3), m(1) + m(3)) - max(p(1), m(1));
    h = min(p(2) + p(4), m(2) + m(4)) - max(p(2), m(2));
    if w >= min(100, p(3)) && h >= min(40, p(4))
        tf = true;
        return
    end
end
end

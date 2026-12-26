function writeSettings(file, S)
%WRITESETTINGS The settings of the app window written to its settings file.
%   gbd.io.writeSettings(file, S) writes the fields lastTool, menuCollapsed,
%   collapsedGroups, windowPosition and windowMaximized of S (gbd.io.readSettings reads
%   them) as
%   indented JSON in UTF-8, through gbd.io.writeAtomic, its folder made when it is
%   missing. A field S lacks is written with its default; nothing else is written.

D = gbd.io.readSettings('');                % the defaults
for f = {'lastTool', 'menuCollapsed', 'collapsedGroups', 'windowPosition', 'windowMaximized'}
    if isfield(S, f{1})
        D.(f{1}) = S.(f{1});
    end
end
doc = struct('lastTool', char(D.lastTool), 'menuCollapsed', logical(D.menuCollapsed), ...
    'collapsedGroups', {reshape(cellstr(D.collapsedGroups), 1, [])}, ...
    'windowPosition', reshape(double(D.windowPosition), 1, []), ...
    'windowMaximized', logical(D.windowMaximized));
if isempty(doc.collapsedGroups)
    doc.collapsedGroups = {};               % an empty array
end
file = char(file);
folder = fileparts(file);
if ~isempty(folder) && ~isfolder(folder)
    mkdir(folder);
end
gbd.io.writeAtomic(file, jsonencode(doc, 'PrettyPrint', true));
end

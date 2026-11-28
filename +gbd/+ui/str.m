function out = str(id, lang)
%STR Texts of the interface dictionary data/strings.csv.
%   s = gbd.ui.str(id, lang)   the text of id in lang, 'tr' or 'en' (char)
%   T = gbd.ui.str(lang)       every text of lang: a struct with one field per id
%
%   data/strings.csv holds one row per text, 'id;tr;en': its id (a MATLAB name), the
%   Turkish and the English text; a text that holds ';' is double-quoted. Some texts are
%   sprintf formats that their callers fill. The app, the HTML report, the figures and
%   the MATLAB script take their fixed texts from here. The file is read once, as UTF-8
%   and independent of the Windows locale (gbd.lib.readLibrary), and kept for the MATLAB
%   session ('clear functions' reads it again).
%   Errors: gbd:ui:str (unknown id; a malformed dictionary), gbd:ui:lang (lang not 'tr'
%   or 'en').

persistent D
if isempty(D)
    D = readDictionary();
end
if nargin == 1
    out = D.(checkLang(id));
    return
end
T = D.(checkLang(lang));
if ~((ischar(id) && isrow(id)) || (isstring(id) && isscalar(id))) || ~isfield(T, char(id))
    if ~(ischar(id) || isstring(id))
        id = ['<' class(id) '>'];
    end
    error('gbd:ui:str', 'Unknown text id: %s.', char(id));
end
out = T.(char(id));
end

function D = readDictionary()
% The dictionary as D.tr and D.en, structs of the texts by id.
file = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'strings.csv');
T = gbd.lib.readLibrary(file, {});
ids = cellstr(T.id);
bad = ~cellfun(@isvarname, ids) | ismissing(T.tr) | ismissing(T.en) ...
    | strlength(strtrim(T.tr)) == 0 | strlength(strtrim(T.en)) == 0;
if any(bad)
    error('gbd:ui:str', 'strings.csv: an id that is no name or a missing text: %s.', ...
        strjoin(ids(bad), ', '));
end
[~, first] = unique(ids, 'stable');
if numel(first) < numel(ids)
    error('gbd:ui:str', 'strings.csv: ids used twice: %s.', ...
        strjoin(unique(ids(setdiff(1:numel(ids), first))), ', '));
end
D.tr = cell2struct(cellstr(T.tr), ids, 1);
D.en = cell2struct(cellstr(T.en), ids, 1);
end

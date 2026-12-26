function out = str(id, lang)
%STR Texts of the interface dictionary: data/strings.csv and the files of data/strings.
%   s = gbd.ui.str(id, lang)   the text of id in lang, 'tr' or 'en' (char)
%   T = gbd.ui.str(lang)       every text of lang: a struct with one field per id
%
%   The dictionary holds one row per text, 'id;tr;en': its id (a MATLAB name), the
%   Turkish and the English text; a text that holds ';' is double-quoted. Some texts are
%   sprintf formats that their callers fill. The app, the HTML report, the figures and
%   the MATLAB script take their fixed texts from here. data/strings.csv (the texts of the
%   window) and every file of data/strings (a tool's own texts, or those of one group of
%   texts, such as srcnote, val or ui_arch) are read once (gbd.ui.readDictionary) and kept
%   for the MATLAB session ('clear functions' reads them again).
%   Errors: gbd:ui:str (unknown id; a malformed dictionary or an id in two files),
%   gbd:ui:lang (lang not 'tr' or 'en').

persistent D
if isempty(D)
    D = gbd.ui.readDictionary(fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data'));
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

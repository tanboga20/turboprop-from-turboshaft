function D = readDictionary(dataFolder)
%READDICTIONARY The interface dictionary: strings.csv and the files of strings/.
%   D = gbd.ui.readDictionary(dataFolder) reads dataFolder/strings.csv, then every
%   dataFolder/strings/*.csv in name order (a folder without strings/ gives
%   strings.csv alone), and returns D.tr and D.en, structs of the Turkish and English
%   texts by id.
%
%   Every file has the columns of strings.csv, 'id;tr;en': the id (a MATLAB name), the
%   Turkish and the English text; a text that holds ';' is double-quoted. A tool, or a
%   group of texts, has a file of its own, strings/<name>.csv, whose ids start with
%   <name>_ (or choice_), so texts written in parallel never meet in one file. The files are read as UTF-8, independent of the Windows
%   locale (gbd.lib.readLibrary). gbd.ui.str reads the dictionary of the data folder
%   with this function once per MATLAB session.
%   Error gbd:ui:str for an id that is no name or a missing text (naming the id and its
%   file) and for an id used twice, in one file or in two (naming the id and both files).

files = {'strings.csv'};
list = dir(fullfile(dataFolder, 'strings', '*.csv'));
names = sort({list.name});
files = [files, strcat('strings/', names)];
ids = {};
tr = {};
en = {};
from = {};
for k = 1:numel(files)
    T = gbd.lib.readLibrary(fullfile(dataFolder, files{k}), {});
    rowIds = cellstr(T.id);
    bad = ~cellfun(@isvarname, rowIds) | ismissing(T.tr) | ismissing(T.en) ...
        | strlength(strtrim(T.tr)) == 0 | strlength(strtrim(T.en)) == 0;
    if any(bad)
        error('gbd:ui:str', '%s: an id that is no name or a missing text: %s.', files{k}, ...
            strjoin(rowIds(bad), ', '));
    end
    for j = 1:numel(rowIds)
        before = find(strcmp(ids, rowIds{j}), 1);
        if ~isempty(before)
            error('gbd:ui:str', 'The text id %s is used twice: in %s and in %s.', rowIds{j}, ...
                from{before}, files{k});
        end
        ids{end + 1} = rowIds{j}; %#ok<AGROW>
        from{end + 1} = files{k}; %#ok<AGROW>
    end
    tr = [tr; cellstr(T.tr)]; %#ok<AGROW>
    en = [en; cellstr(T.en)]; %#ok<AGROW>
end
if ismember('materials_auto', ids)                     % the choices of materials are those of the library
    for p = gbd.mat.inputs()
        ids = [ids, strcat('choice_', p.id, '_', p.values)]; %#ok<AGROW>
        G = gbd.mat.data('grades');
        [~, at] = ismember(p.grades, G.id);
        auto = strcmp(ids, 'materials_auto');
        tr = [tr; tr(auto); cellstr(G.name_tr(at))]; %#ok<AGROW>
        en = [en; en(auto); cellstr(G.name_en(at))]; %#ok<AGROW>
    end
end
D.tr = cell2struct(tr, ids, 1);
D.en = cell2struct(en, ids, 1);
end

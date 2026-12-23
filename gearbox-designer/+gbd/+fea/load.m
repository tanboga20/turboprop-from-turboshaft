function D = load(folder)
%LOAD The FEA (T700) display set: audited finite-element results of the earlier project.
%   D = gbd.fea.load()          the set of the app, data/fea_t700 of the repository
%   D = gbd.fea.load(folder)    a set in another folder ('' for the app's)
%
%   The set holds the finite-element results of the T700 example of the earlier project
%   (turboprop-from-turboshaft, commit 0c5336e, its corrected version) that an
%   independent audit found reliable or conditional, or whose audit defect was fixed,
%   rerun and then checked independently, and whose every number traces to a stored
%   result, a test row, a report page or a closed form of those; the results of the
%   report it does not show are listed with their reasons. Its KAYNAK.md describes the
%   files and fields.
%   D.folder     the folder, an absolute path (the app's is found from this package,
%                not from the working folder)
%   D.items      items.csv (gbd.lib.readLibrary: order a number, the other columns text,
%                an empty field ""), sorted by order, with the columns png_tr and png_en
%                added: the full path of the figure of that language, "" when the item
%                has no PNG ('none', or 'app-drawn': gbd.fea.drawFigure draws it)
%   D.excluded   excluded.csv, the results not shown
%   Error gbd:fea:data, naming the file, the id and the column, when the set is not as
%   KAYNAK.md describes it: its columns; ids used twice (items and excluded results are
%   one list); orders other than 1..N; an empty _tr or _en text; value, unit (and
%   analytic_value when given) with different numbers of ' | ' groups; a figure that is
%   not 'none', 'app-drawn' (only the figures drawFigure draws, whose figure_source holds
%   their 'Drawing spec:') or the two PNG files of the set, one ending in _tr.png and
%   one in _en.png (the language goes by that ending, not by the order); a report_ref
%   not of the form 'EN <pages> | TR <pages>'.

if nargin < 1 || isempty(folder)
    folder = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'fea_t700');
end
folder = char(folder);
if isempty(regexp(folder, '^([A-Za-z]:)?[\\/]', 'once'))
    folder = fullfile(pwd, folder);
end
D.folder = folder;
D.items = gbd.lib.readLibrary(fullfile(folder, 'items.csv'), {'order'});
D.excluded = gbd.lib.readLibrary(fullfile(folder, 'excluded.csv'), {});
checkColumns('items.csv', D.items, {'id', 'order', 'title_tr', 'title_en', 'value', 'unit', ...
    'value_names_tr', 'value_names_en', 'value_source', 'analytic_value', 'analytic_method_tr', 'analytic_method_en', 'analytic_source', ...
    'design_state_tr', 'design_state_en', 'figure', 'figure_source', 'caption_tr', 'caption_en', ...
    'caveat_tr', 'caveat_en'});
checkColumns('excluded.csv', D.excluded, {'id', 'item_tr', 'item_en', 'report_ref', 'reason_tr', 'reason_en'});
checkIds(D);
D.items = sortrows(D.items, 'order');
bad = find(D.items.order' ~= 1:height(D.items), 1);
if ~isempty(bad)
    fail('items.csv', D.items.id(bad), 'order', sprintf('the orders are not 1 to %d', height(D.items)));
end
checkTexts('items.csv', D.items);
checkTexts('excluded.csv', D.excluded);
D.items.png_tr = strings(height(D.items), 1);
D.items.png_en = strings(height(D.items), 1);
for k = 1:height(D.items)
    item = D.items(k, :);
    groups = @(name) numel(split(item.(name), " | "));
    if groups('value') ~= groups('unit') || (strlength(item.analytic_value) > 0 ...
            && groups('analytic_value') ~= groups('value'))
        fail('items.csv', item.id, 'value, unit, analytic_value', 'their numbers of '' | '' groups differ');
    end
    [tr, en] = figureFiles(folder, item);
    D.items.png_tr(k) = tr;
    D.items.png_en(k) = en;
end
pages = '\d+(–\d+)?(, \d+(–\d+)?)*';
bad = find(cellfun(@isempty, regexp(cellstr(D.excluded.report_ref), ['^EN ' pages ' \| TR ' pages '$'], 'once')), 1);
if ~isempty(bad)
    fail('excluded.csv', D.excluded.id(bad), 'report_ref', 'not of the form ''EN <pages> | TR <pages>''');
end
end

function checkColumns(file, T, names)
if ~isequal(T.Properties.VariableNames, names)
    error('gbd:fea:data', '%s: the columns are %s, not those of the set (%s).', file, ...
        strjoin(T.Properties.VariableNames, ';'), strjoin(names, ';'));
end
end

function checkIds(D)
% Every id once, over the items and the excluded results together.
ids = [D.items.id; D.excluded.id];
[~, first] = unique(ids, 'stable');
twice = setdiff(1:numel(ids), first);
if ~isempty(twice)
    file = 'items.csv';
    if twice(1) > height(D.items)
        file = 'excluded.csv';
    end
    fail(file, ids(twice(1)), 'id', 'used twice (in items.csv and excluded.csv together)');
end
end

function checkTexts(file, T)
% Every Turkish and English text given.
for name = T.Properties.VariableNames(endsWith(T.Properties.VariableNames, {'_tr', '_en'}))
    bad = find(strlength(strtrim(T.(name{1}))) == 0, 1);
    if ~isempty(bad)
        fail(file, T.id(bad), name{1}, 'empty');
    end
end
end

function [tr, en] = figureFiles(folder, item)
% The full path of the PNG of each language of an item, "" when it has none, after the
% checks of its figure field.
[tr, en] = deal("");
switch item.figure
    case "none"
    case "app-drawn"                        % the figures gbd.fea.drawFigure draws
        if ~any(item.id == ["FE-06", "FE-10"]) || ~contains(item.figure_source, "Drawing spec:")
            fail('items.csv', item.id, 'figure', ...
                '''app-drawn'' only for the figures gbd.fea.drawFigure draws (FE-06, FE-10)');
        end
    otherwise
        files = split(item.figure, " | ");
        outside = startsWith(files, ["/", "\"]) | contains(files, [":", ".."]);
        tr = files(endsWith(files, "_tr.png"));
        en = files(endsWith(files, "_en.png"));
        if numel(files) ~= 2 || any(outside) || ~isscalar(tr) || ~isscalar(en)
            fail('items.csv', item.id, 'figure', ...
                'neither ''none'', ''app-drawn'' nor two PNG files of the set, _tr.png and _en.png');
        end
        for file = [tr en]
            if ~isfile(fullfile(folder, file))
                fail('items.csv', item.id, 'figure', sprintf('no file %s in the set', file));
            end
        end
        tr = string(fullfile(folder, tr));
        en = string(fullfile(folder, en));
end
end

function fail(file, id, column, what)
error('gbd:fea:data', '%s, %s, %s: %s.', file, id, column, what);
end

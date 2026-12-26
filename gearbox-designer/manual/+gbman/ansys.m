function [heads, rows] = ansys(name, lang, root)
%ANSYS One table of the comparison of the housing with ANSYS, as texts.
%   [heads, rows] = gbman.ansys(name, lang, root) reads the rows of the table name in
%   root/ansys.csv (root the folder of the sources, manual when not given): 'same' for the
%   model of the app solved in both programs, 'stress' and 'tilt' for the housing drawn in CATIA,
%   solved in ANSYS, against the model of the app. heads is a 1x5 cellstr, rows an n x 5
%   one: engine, value, the app, ANSYS and the difference of the app; lang 'tr' or 'en'. The
%   manual ({{ansys <name>}}) and update_readme.m show it. The numbers stand in ansys.csv
%   alone: after a new run in ANSYS only that file is changed.
%   A row with apart says by which part of the largest value the two programs differ at most.
%   Error gbman:placeholder for an unknown table.

if nargin < 3
    root = manualFolder();
end
T = gbd.lib.readLibrary(fullfile(root, 'ansys.csv'), {'digits', 'app', 'ansys', 'apart'});
T = T(T.table == name, :);
if isempty(T)
    error('gbman:placeholder', 'ansys.csv has no table %s', name);
end
W = gbman.texts(lang);
E = gbd.lib.engines();
other = W.ansys_col_drawn;
if strcmp(name, 'same')
    other = W.ansys_col_ansys;
end
heads = {W.ansys_col_engine, W.ansys_col_value, W.ansys_col_app, other, W.ansys_col_difference};
rows = cell(height(T), 5);
for k = 1:height(T)
    unit = [' ' char(T.unit(k))];
    rows(k, :) = {char(E.(['name_' lang])(E.id == T.engine(k))), W.(['ansys_' char(T.what(k))]), ...
        [number(T.app(k), T.digits(k), lang) unit], [number(T.ansys(k), T.digits(k), lang) unit], ...
        difference(T(k, :), W, lang)};
end
end

function s = difference(row, W, lang)
% In a thousand millionths where the two programs solve the same equations, else in per cent.
if isfinite(row.apart)
    s = sprintf(W.ansys_billion, number(row.apart * 1e9, 1, lang));
    return
end
d = 100 * (row.app / row.ansys - 1);
s = W.ansys_larger;
if d < 0
    s = W.ansys_smaller;
end
s = sprintf(s, number(abs(d), 1, lang));
end

function s = number(x, digits, lang)
% With its decimals, the thousands apart.
part = strsplit(sprintf('%.*f', digits, x), '.');
marks = struct('tr', '.,', 'en', ',.');
mark = marks.(lang);
part{1} = regexprep(part{1}, '\d(?=(\d{3})+$)', ['$0' mark(1)]);
s = strjoin(part, mark(2));
end

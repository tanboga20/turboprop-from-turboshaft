function list = files(root)
%FILES The program and data files the result of a run depends on.
%   list = gbd.results.files() is a sorted string column of paths from the root folder of the app, with
%   forward slashes: every program file of +gbd and of the sizing (folder sizing), every
%   table and every dictionary of data, without the parts that only show, check or write a finished
%   result (LEFT_OUT and WINDOW_TEXTS) and without the results that come with the app.
%   The dictionaries count, because a result holds sentences: with other words it is another result.
%   What a result can hold beside the design counts too: the sizes found for the housing.
%   Better a file too many than one too few: a file that counts for nothing only makes the app calculate
%   once more. ResultsStoreTest follows the calls of the files listed: none leads to a file left out but
%   where a document, a drawing or a page is made.

if nargin < 1
    root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
end
code = under(root, '+gbd', '*.m');
code = code(~startsWith(code, "+gbd/" + leftOut() + "/") | ismember(code, counted()));
sizing = under(root, 'sizing', '*.m');
tables = under(root, 'data', '*.csv');
tables = tables(~startsWith(tables, "data/" + ["results/", "fea/", "status/", "changelog", "terms", "validation"]) & ~ismember(tables, "data/strings/" + windowTexts() + ".csv"));
list = unique([code; sizing; tables]);
end

function p = leftOut()
p = ["+tools", "+report", "+about", "+accept", "+project", "+validate", "+viz", "+sketch", "+history", ...
    "+results", "+status", "+terms"];
end

function c = counted()
% The files of those folders that a result holds something of: its messages name sources in words, and
% the housing sized for it.
c = ["+gbd/+report/" + ["quantityText", "citationWords", "sourceText"], ...
    "+gbd/+tools/+cad/" + ["sizedDesign", "stepTables", "designMark", "withDetail", "carriersOpen", ...
    "chosenBearings", "bearingMark"]] + ".m";
end

function n = windowTexts()
% The dictionaries only a page, a document or the window reads.
n = ["accept", "accessorypage", "cadrun", "calcdoc", "comparepage", "drawpage", "drwmodel", "export", "group", "html", ...
    "pagedoc", "prodreport", "prodsheet", "prodviews", "project", "script", "shell", "sketchpage", "statuspage", ...
    "stored", "tools", "ui_card", "ui_hist", "ui_out", "ui_step", "val"];
end

function f = under(root, folder, mask)
d = dir(fullfile(root, folder, '**', mask));
f = string(fullfile({d.folder}, {d.name})).';
f = strrep(extractAfter(f, strlength(root) + 1), '\', '/');
end

function x = example()
%EXAMPLE The gearbox the special cases page opens with (data/special/example).
%   x = example() has the eleven tables of the page and the numbers that belong to them: kover,
%   Thot_C, rise_K, Tin_C, Tair_C, Tref_C and liner_mm. The files hold what
%   gbd.calc.special.designSets gives for one design of the app, 9,000 to 1,500 rpm in one
%   planetary stage, so that the page opens without calculating one. The five tables of the thermal
%   network have the form of those of the temperature page. The files are read once.

persistent kept
if isempty(kept)
    folder = fullfile(fileparts(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))))), 'data', 'special', 'example');
    y = struct();
    for name = {'teeth', 'shafting', 'carriers', 'rotors', 'rollers', 'joints'}
        y.(name{1}) = pageTable(name{1}, rowsOf(fullfile(folder, [name{1} '.csv']), pageTable(name{1}), {'part'}));
    end
    d = gbd.calc.defaults(gbd.calc.thermal.spec());
    for name = {'nodes', 'links', 'oilways', 'pairs', 'bearings'}
        form = d.(name{1});
        columns = form.Properties.VariableNames;
        words = columns(varfun(@iscell, form, 'OutputFormat', 'uniform'));
        rows = rowsOf(fullfile(folder, [name{1} '.csv']), columns, words);
        t = cell2table(rows, 'VariableNames', columns);
        t.Properties = settled(t.Properties, form.Properties);
        t = addprop(t, {'label_tr', 'label_en', 'words'}, {'variable', 'variable', 'variable'});
        for p = {'label_tr', 'label_en', 'words'}
            t.Properties.CustomProperties.(p{1}) = form.Properties.CustomProperties.(p{1});
        end
        y.(name{1}) = t;
    end
    numbers = {'kover', 'Thot_C', 'rise_K', 'Tin_C', 'Tair_C', 'Tref_C', 'liner_mm'};
    v = gbd.lib.readLibrary(fullfile(folder, 'point.csv'), numbers);
    for name = numbers
        y.(name{1}) = v.(name{1});
    end
    kept = y;
end
x = kept;
end

function rows = rowsOf(file, columns, words)
% The rows of a file as a cell, its texts as char.
T = gbd.lib.readLibrary(file, setdiff(columns, words, 'stable'));
rows = table2cell(T(:, columns));
for k = find(ismember(columns, words))
    text = T.(columns{k});
    text(ismissing(text)) = "";
    rows(:, k) = cellstr(text);
end
end

function p = settled(p, from)
p.VariableUnits = from.VariableUnits;
end

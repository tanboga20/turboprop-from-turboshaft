function x = example()
%EXAMPLE The gearbox the temperature page opens with (data/thermal/example).
%   x = example() has the six tables of the page as pageTable makes them and the numbers that
%   belong to them: Tref_C, Tin_C, Tair_C and margin. The files hold the tables of
%   gbd.calc.thermal.designSets for one design of the app, 4,560 to 1,500 rpm in one offset
%   stage, so that the page opens without calculating one. It takes the remedies the page names:
%   cooler oil at the inlet and ball bearings on shafts of the classes m5 and n5. They are written to
%   six digits, the oil flows to twelve: what flows into a place has to flow out of it. The files are
%   read once.

persistent kept
if isempty(kept)
    y = struct();
    folder = fullfile(fileparts(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))))), 'data', 'thermal', 'example');
    for name = {'nodes', 'links', 'oilways', 'pairs', 'bearings', 'shafts'}
        columns = pageTable(name{1});
        words = {'part', 'spot', 'way', 'share', 'pair', 'kind', 'type'};
        T = gbd.lib.readLibrary(fullfile(folder, [name{1} '.csv']), setdiff(columns, words, 'stable'));
        rows = table2cell(T(:, columns));
        for k = find(ismember(columns, words))
            text = T.(columns{k});
            text(ismissing(text)) = "";
            rows(:, k) = cellstr(text);
        end
        y.(name{1}) = pageTable(name{1}, rows);
    end
    numbers = {'Tref_C', 'Tin_C', 'Tair_C', 'margin'};
    v = gbd.lib.readLibrary(fullfile(folder, 'point.csv'), numbers);
    for name = numbers
        y.(name{1}) = v.(name{1});
    end
    kept = y;
end
x = kept;
end

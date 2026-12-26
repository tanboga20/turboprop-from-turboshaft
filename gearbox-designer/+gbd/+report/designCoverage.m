function K = designCoverage()
%DESIGNCOVERAGE What the design tools cover: each item with its state and the reason.
%   K = gbd.report.designCoverage() is a struct array in the order of
%   data/design_coverage.csv (columns item_tr;item_en;state;reason_tr;reason_en, read
%   as UTF-8 whatever the Windows locale by gbd.lib.readLibrary) with the fields of the
%   coverage of a calculator (gbd.calc spec): item_tr, item_en, state ('supported',
%   'partial' or 'unsupported') and reason_tr, reason_en (char; '' where the file
%   gives none). The Design result page shows it under the card
%   (gbd.tools.CoverageTable).
%   Error gbd:report:coverage for a row with another state.

file = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'design_coverage.csv');
T = gbd.lib.readLibrary(file, {});
names = {'item_tr', 'item_en', 'state', 'reason_tr', 'reason_en'};
K = struct('item_tr', {}, 'item_en', {}, 'state', {}, 'reason_tr', {}, 'reason_en', {});
for k = 1:height(T)
    row = cell(1, numel(names));
    for j = 1:numel(names)
        v = T.(names{j})(k);
        if ismissing(v)
            v = "";
        end
        row{j} = char(v);
    end
    K(k) = cell2struct(row, names, 2);
    if ~any(strcmp(K(k).state, {'supported', 'partial', 'unsupported'}))
        error('gbd:report:coverage', 'design_coverage.csv: the state of "%s" is "%s".', ...
            K(k).item_en, K(k).state);
    end
end
end

function D = engineData(engine)
%ENGINEDATA The own data of an engine (data/engine_data.csv), each value with its document.
%   D = gbd.lib.engineData(engine) is a 1xN struct array, one element per quantity of the
%   engine id of the engine library (gbd.lib.engines), in the order of the file:
%     quantity     the id of the input it fills, or of a value of the torsional line
%     value        a number, or the row of its steps in the order of seq (the duty)
%     unit         of the value ('–' for a share)
%     applies_to   the model the document describes
%     relation     'same' (this engine) or 'family' (another model of its family)
%     kind         'published', 'study' (the earlier T700 study) or 'estimate' (the
%                  document itself calls it one)
%     source, source_en, source_url, read_date   the document, its page, the day it was read
%     others       the values of the same quantity that were not chosen (kind 'other' in
%                  the file), a struct array with the fields above
%   A quantity no document gives has no row. An engine without rows, or an unknown one,
%   gives an empty D with these fields: no value of another engine stands in for it.
%   A new engine or quantity is a new row of the file.

file = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'engine_data.csv');
T = gbd.lib.readLibrary(file, {'seq'});
T = T(T.engine == string(engine), :);
chosen = T(T.kind ~= "other", :);
D = entry(T([], :));
D(1).others = D([]);
D = D([]);
for q = reshape(unique(chosen.quantity, 'stable'), 1, [])
    d = entry(sortrows(chosen(chosen.quantity == q, :), 'seq'));
    rest = T(T.quantity == q & T.kind == "other", :);
    d.others = repmat(entry(rest), 1, 0);
    for k = 1:height(rest)
        d.others(k) = entry(rest(k, :));
    end
    D(end + 1) = d; %#ok<AGROW>
end
end

function d = entry(R)
% The rows R of one quantity as a struct; its steps share everything but the value.
d = struct('quantity', '', 'value', str2double(R.value)', 'unit', '', 'applies_to', '', ...
    'relation', '', 'kind', '', 'source', '', 'source_en', '', 'source_url', '', 'read_date', '');
for v = setdiff(fieldnames(d), {'value'})'
    if height(R) > 0
        d.(v{1}) = char(R.(v{1})(1));
    end
end
end

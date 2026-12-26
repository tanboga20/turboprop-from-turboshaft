function r = timeRange(op)
%TIMERANGE How far the real time of an operation can lie from the calculated one.
%   r = gbd.prod.timeRange(op) is the row of data/production/time_ranges.csv that holds for the
%   machine time of the operation op (data/production/operations.csv), a struct:
%     id                    of the row
%     lo, hi                the factors on the calculated time
%     name_tr, name_en      the kind of work
%     text_tr, text_en      a line with the kind of work, the factors, what they rest on and the
%                           source
%   r = gbd.prod.timeRange('fixed') is the row for loading, measuring and set-up times.
%   The factors come from published times over the calculated ones where there are any, else
%   they are an assumption of the app that the text names.

O = gbd.prod.data('operations');
T = gbd.prod.data('time_ranges');
id = 'fixed';
if ~strcmp(op, 'fixed')
    model = char(O.time_model(O.op == string(op)));
    id = 'cut';
    if any(strcmp(model, {'gear_grind', 'hob', 'fixed', 'heat'}))
        id = model;
    elseif strcmp(model, 'shape')
        id = 'hob';
    elseif endsWith(op, '_grind')
        id = 'grind';
    end
end
x = T(T.id == id, :);
r = struct('id', id, 'lo', x.lo, 'hi', x.hi, 'name_tr', char(x.name_tr), 'name_en', char(x.name_en));
for lang = {'tr', 'en'}
    L = lang{1};
    r.(['text_' L]) = sprintf(gbd.ui.str('production_time_range', L), r.(['name_' L]), gbd.ui.fmt(r.lo, L), ...
        gbd.ui.fmt(r.hi, L), x.(['basis_' L]), x.(['source_' L]));
end
end

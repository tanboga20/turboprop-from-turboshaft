function r = record(id, part, unit, size, cond, value)
%RECORD One size that the app has set itself so that a condition holds.
%   r = gbd.size.record(id, part, unit, [from to], cond, [was is limit]): the size id
%   ('size_<id>' in data/strings/size.csv) of the part or the shaft part went from the first to
%   the second value [unit]. The condition cond ('size_cond_<cond>' there, which has its unit)
%   had the value was and has the value is, limit is its limit. NaN where a value is not known.
%   r = gbd.size.record() is an empty array of such records.
%
%   gbd.size.list puts the records of a design together.

r = struct('id', {}, 'part', {}, 'unit', {}, 'from', {}, 'to', {}, 'cond', {}, 'was', {}, 'is', {}, 'limit', {});
if nargin > 0
    r(1) = struct('id', id, 'part', part, 'unit', unit, 'from', size(1), 'to', size(2), ...
        'cond', cond, 'was', value(1), 'is', value(2), 'limit', value(3));
end
end

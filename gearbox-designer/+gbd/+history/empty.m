function H = empty()
%EMPTY A run history without runs: the fields of its entries.
%   H = gbd.history.empty() is a 1x0 struct array with the fields of an entry of the
%   window's history (GearboxDesigner History): no, time (a datenum), id (random text),
%   inputs (values and sources), summary (gbd.history.summaryWith) and result.

H = reshape(struct('no', {}, 'time', {}, 'id', {}, 'inputs', {}, 'summary', {}, 'result', {}), 1, 0);
end

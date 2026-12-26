function H = empty()
%EMPTY A run history without runs: the fields of its entries.
%   H = gbd.history.empty() is a 1x0 struct array with the fields of an entry of the
%   window's history (GearboxDesigner History): no, time (a datenum), id (random text),
%   inputs (values and sources), summary (gbd.history.summaryWith), digest
%   (gbd.diff.digest, what a comparison reads of a run; [] when there is none), seconds (how
%   long the run took, NaN when unknown) and result.

H = reshape(struct('no', {}, 'time', {}, 'id', {}, 'inputs', {}, 'summary', {}, 'digest', {}, 'seconds', {}, ...
    'result', {}), 1, 0);
end

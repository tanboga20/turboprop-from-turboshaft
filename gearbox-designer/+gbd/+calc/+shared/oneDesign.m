function res = oneDesign(res)
%ONEDESIGN The result of a run without the lists of its search: the design alone.
%   res = gbd.calc.shared.oneDesign(res) empties R.designs and candidates of a gbd.run result, which
%   hold thousands of designs. A calculation of one design needs neither, and a function handle that
%   keeps them costs a tenth of a second each time it is made.

if isfield(res, 'candidates') && isstruct(res.candidates)
    res.candidates = res.candidates([]);
end
if isfield(res, 'R') && isfield(res.R, 'designs') && isstruct(res.R.designs)
    res.R.designs = res.R.designs([]);
end
end

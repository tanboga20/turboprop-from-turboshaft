function ids = withSizes(ids, res)
%WITHSIZES The steps of a run, with layout.sizes before mass where the app made a shaft larger.
%   ids = withSizes(ids, res) for the step ids of a run without larger shafts and its result res.
%
%   Shared helper of the tests (not a test itself).

if ~isempty(fieldnames(res.R.sized.shafts))
    k = find(strcmp(ids, 'mass'), 1);
    ids = [ids(1:k - 1), {'layout.sizes'}, ids(k:end)];
end
end

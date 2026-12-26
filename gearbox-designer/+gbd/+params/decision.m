function out = decision(x)
%DECISION What the user decided about a value that is not given.
%   source = gbd.params.decision('without')    go on without the value
%   source = gbd.params.decision('estimated')  take the app's estimate
%   The decision is kept as the source text of the empty input, so it travels with it:
%   the registry (gbd.params.Registry), a run, the history and the project file.
%   how = gbd.params.decision(source) reads it back: 'without' or 'estimated', '' for the
%   source of a value or an empty source, which holds no decision.
known = struct('without', 'karar: onsuz', 'estimated', 'karar: tahmin');
x = char(x);
if isfield(known, x)
    out = known.(x);
    return
end
out = '';
for how = fieldnames(known)'
    if strcmp(x, known.(how{1}))
        out = how{1};
    end
end
end

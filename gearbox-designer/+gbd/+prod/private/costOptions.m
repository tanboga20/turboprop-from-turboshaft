function opts = costOptions(opts)
%COSTOPTIONS The options of gbd.prod.cost with their defaults.
%   A batch that is no number above 0 counts as 1; an empty price list has no rows.

D = struct('rate_mode', 'general', 'rates', [], 'currency', 'TRY', 'batch', 1, 'times', [], 'furnace', [], 'grade', []);
for f = fieldnames(D).'
    if ~isfield(opts, f{1}) || isempty(opts.(f{1}))
        opts.(f{1}) = D.(f{1});
    end
end
if ~any(strcmp(opts.rate_mode, {'general', 'shop'}))
    error('gbd:prod:cost', 'Unknown source of the prices: %s.', char(opts.rate_mode));
end
if ~(isnumeric(opts.batch) && isscalar(opts.batch) && isfinite(opts.batch) && opts.batch > 0)
    opts.batch = 1;
end
if isempty(opts.rates)
    opts.rates = table(strings(0, 1), zeros(0, 1), strings(0, 1), 'VariableNames', {'item', 'price', 'source'});
end
end

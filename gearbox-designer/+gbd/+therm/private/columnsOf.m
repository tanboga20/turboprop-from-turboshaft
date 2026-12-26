function T = columnsOf(T, names)
% The temperatures names of T as columns of one length; a number is repeated.
% Error gbd:therm:temperature for one that is missing or of another length.
n = 1;
for f = names
    if ~isfield(T, f{1}) || isempty(T.(f{1}))
        error('gbd:therm:temperature', 'The temperature %s is missing.', f{1});
    end
    T.(f{1}) = double(T.(f{1})(:));
    n = max(n, numel(T.(f{1})));
end
for f = names
    if isscalar(T.(f{1}))
        T.(f{1}) = repmat(T.(f{1}), n, 1);
    elseif numel(T.(f{1})) ~= n
        error('gbd:therm:temperature', 'The temperature %s has %d values, others have %d.', f{1}, ...
            numel(T.(f{1})), n);
    end
end
end

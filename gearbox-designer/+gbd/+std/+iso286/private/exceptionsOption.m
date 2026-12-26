function useExceptions = exceptionsOption(opts)
%EXCEPTIONSOPTION The option 'exceptions' of gbd.std.iso286.it and limits.
%   useExceptions = exceptionsOption(opts) reads the optional arguments opts (a cell):
%   none gives true, {'exceptions', tf} gives tf (logical, or 0 or 1). Anything else is
%   error gbd:iso286:range.

useExceptions = true;
if isempty(opts)
    return
end
if numel(opts) ~= 2 || ~(ischar(opts{1}) || isstring(opts{1})) || ~strcmp(opts{1}, 'exceptions') ...
        || ~((islogical(opts{2}) || isnumeric(opts{2})) && isscalar(opts{2}) && any(opts{2} == [0 1]))
    error('gbd:iso286:range', 'The only option is ''exceptions'' with true or false.');
end
useExceptions = logical(opts{2});
end

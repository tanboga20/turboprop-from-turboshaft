function k = check(quantity, value, op, limit)
%CHECK  Build one pass/fail check for a trace entry (the only way the app does so).
%   k = gbd.trace.check(quantity, value, op, limit) returns a struct with fields
%   quantity, value, op, limit, pass. op is '>=', '<=', '==', or the strict '<' or '>'.
%   pass is computed here; a NaN value (or limit) gives pass = false.
op = char(op);
if ~ismember(op, {'>=', '<=', '==', '<', '>'})
    error('gbd:trace:field', ['Check field "op" must be ''>='', ''<='', ''=='', ''<'' or ' ...
        '''>''; got "%s".'], op);
end
if isnan(value) || isnan(limit)
    pass = false;
else
    switch op
        case '>=', pass = value >= limit;
        case '<=', pass = value <= limit;
        case '==', pass = value == limit;
        case '<',  pass = value < limit;
        case '>',  pass = value > limit;
    end
end
k = struct('quantity', char(quantity), 'value', value, 'op', op, ...
    'limit', limit, 'pass', logical(pass));
end

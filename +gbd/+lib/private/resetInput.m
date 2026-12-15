function resetInput(reg, d)
%RESETINPUT An input of the registry back where a new registry starts it.
%   resetInput(reg, d) for the definition d of an input (gbd.params.definitions): its
%   default with the source 'varsayılan', else blank (an optional input not given, any
%   other unfilled). gbd.lib.applyEngine and gbd.lib.applyPropeller use it for an empty
%   cell of their library, so no value of an earlier choice stays in force.

x = d.default;
if isempty(x) || (isnumeric(x) && isscalar(x) && isnan(x))
    reg.set(d.id, []);
else
    reg.set(d.id, x, 'varsayılan');
end
end

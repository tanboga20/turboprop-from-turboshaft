function resetInput(reg, d)
%RESETINPUT An input of the registry back where a new registry starts it.
%   resetInput(reg, d) for the definition d of an input (gbd.params.definitions): its
%   default with the source 'varsayılan', else blank (an optional input not given, any
%   other unfilled). gbd.lib.applyEngine and gbd.lib.applyPropeller use it for what their
%   library does not give, so no value of an earlier choice stays in force. An input that
%   is there already is left alone.

x = d.default;
blank = isempty(x) || (isnumeric(x) && isscalar(x) && isnan(x));
src = 'varsayılan';
if blank
    src = '';
end
if isequaln(reg.value(d.id), x) && strcmp(reg.source(d.id), src)
    return
end
if blank
    reg.set(d.id, []);
else
    reg.set(d.id, x, src);
end
end

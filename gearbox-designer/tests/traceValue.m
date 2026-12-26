function x = traceValue(res, entry, name)
%TRACEVALUE The value of a named row of a trace entry of a run.
%   x = traceValue(res, entry, name) is the value of the one row name of the trace entry
%   entry of the gbd.run result res: from its outputs, or from its inputs when the
%   outputs hold no such row (entryOf, valueOf); an error when there is no single row.
%
%   Shared helper of the tests (not a test itself).

e = entryOf(res.trace, entry);
if any(strcmp(e.outputs.name, name))
    x = valueOf(e.outputs, name);
else
    x = valueOf(e.inputs, name);
end
end

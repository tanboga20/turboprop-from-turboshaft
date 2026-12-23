function e = entryOf(E, id)
%ENTRYOF The trace entry with the given id.
%   e = entryOf(E, id) is the one entry of the trace entries E (gbd.trace.Recorder
%   entries, the trace of a gbd.run result) whose id is id; an error when E holds none or
%   more than one.
%
%   Shared helper of the tests (not a test itself).

e = E(strcmp({E.id}, id));
assert(isscalar(e), 'entryOf: no single trace entry %s', id);
end

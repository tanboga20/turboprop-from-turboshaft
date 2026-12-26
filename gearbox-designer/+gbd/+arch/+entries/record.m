function [ok, tr, en] = record(rec, steps)
%RECORD Adds the trace entries of an architecture run in turn until one fails a check.
%   [ok, tr, en] = gbd.arch.entries.record(rec, steps)
%
%   steps is an nx2 cell, one row per trace entry in trace order: a function handle
%   that builds the entry, and the message of a failed check of it: a function handle
%   that returns [tr, en], or [] for the message naming the entry's first failed check
%   (gbd.trace.checkMessage). The entries are built and added to the gbd.trace.Recorder
%   rec in turn; an entry that comes back empty is left out. When one fails a check, the run stops there: the entries after it are
%   neither built nor added, ok is false, and tr (Turkish) and en (English) are its
%   message. Otherwise ok is true, and tr and en are ''. The architecture runs
%   (gbd.arch.m1.run, gbd.arch.m4.run) record their entries with it, so the trace of a
%   run ends with the entry that stopped it.

ok = true;
tr = '';
en = '';
for k = 1:size(steps, 1)
    [build, onFail] = steps{k, :};
    e = build();
    if isempty(e)                           % a step this design does not have
        continue
    end
    rec.add(e);
    if all([e.checks.pass])
        continue
    end
    ok = false;
    if isempty(onFail)
        [tr, en] = gbd.trace.checkMessage(e);
    else
        [tr, en] = onFail();
    end
    return
end
end

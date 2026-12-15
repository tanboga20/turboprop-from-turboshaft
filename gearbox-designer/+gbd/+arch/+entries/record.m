function [ok, tr, en] = record(rec, steps)
%RECORD Adds the trace entries of an architecture run in turn until one fails a check.
%   [ok, tr, en] = gbd.arch.entries.record(rec, steps)
%
%   steps is an nx2 cell, one row per trace entry in trace order: a function handle
%   that builds the entry, and what a failed check of the entry does. A function handle
%   that returns [tr, en] (its message) or [] (the message naming the entry's first
%   failed check, gbd.trace.checkMessage) stops the run there; false lets the run go on
%   (a check of a limit the run stops on later, gbd.arch.select.apply). The entries are
%   built and added to the gbd.trace.Recorder rec in turn. When one fails a check that
%   stops the run, the entries after it are neither built nor added, ok is false, and tr
%   (Turkish) and en (English) are its message. Otherwise ok is true when every check
%   passed, and tr and en are ''; when only checks that let the run go on failed, ok is
%   false and tr and en name the first of them (gbd.trace.checkMessage). The
%   architecture runs (gbd.arch.m1.run, gbd.arch.m4.run) record their entries with it,
%   so the trace of a run ends with the entry that stopped it.

ok = true;
tr = '';
en = '';
first = [];
for k = 1:size(steps, 1)
    [build, onFail] = steps{k, :};
    e = build();
    rec.add(e);
    if all([e.checks.pass])
        continue
    elseif isequal(onFail, false)
        if isempty(first)
            first = e;
        end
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
if ~isempty(first)
    ok = false;
    [tr, en] = gbd.trace.checkMessage(first);
end
end

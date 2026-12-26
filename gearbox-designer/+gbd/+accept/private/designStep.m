function r = designStep(C)
%DESIGNSTEP The design of the engine; its value is the gbd.run result when it has a design.
%   The entries are the architectures the run looked at: 'ok' with a design, 'finding'
%   without one, 'error' when the search of one stopped on an error of the app (an automatic
%   run goes on without it, so only this entry shows it), 'skipped' when it does not suit the
%   engine.

res = gbd.size.run(C.reg);
say = @gbd.calc.shared.say;
items = gbd.accept.item();
for c = reshape(res.candidates, 1, [])
    label = {gbd.arch.genericName(c.code, 'tr'), gbd.arch.genericName(c.code, 'en')};
    switch c.status
        case 'ranked'
            items(end + 1) = gbd.accept.item(label, 'ok', say('accept_design_mass', c.mass)); %#ok<AGROW>
        case 'failed'
            state = 'finding';
            if startsWith(c.reason_en, 'the run raised an error')
                state = 'error';
            end
            items(end + 1) = gbd.accept.item(label, state, reasons(c)); %#ok<AGROW>
        case 'screened'
            items(end + 1) = gbd.accept.item(label, 'skipped', reasons(c)); %#ok<AGROW>
        case 'not_run'
            items(end + 1) = gbd.accept.item(label, 'error', reasons(c)); %#ok<AGROW>
    end
end
if ~res.ok
    state = 'finding';
    if startsWith(res.message_en, 'Unexpected error')
        state = 'error';
    end
    message = {res.message, res.message_en};
    if any(cellfun(@isempty, message))              % a check of the trace failed
        [tr, en] = failedCheck(res);
        message = {tr, en};
    end
    r = gbd.accept.outcome(state, message);
    r.items = items;
    return
end
r = gbd.accept.outcome('ok', designText(res), res);
r.items = items;
if any(strcmp({items.state}, 'error'))
    bad = gbd.accept.outcome(items);
    [r.state, r.reason_tr, r.reason_en] = deal(bad.state, bad.reason_tr, bad.reason_en);
end
end

function why = reasons(c)
% The reason of a candidate; in words when the run gave none.
why = {c.reason_tr, c.reason_en};
if any(cellfun(@(s) isempty(strtrim(s)), why))
    why = gbd.calc.shared.say('accept_design_no_reason');
end
end

function [tr, en] = failedCheck(res)
% The message of the first check of the trace that failed.
for e = reshape(res.trace, 1, [])
    if ~all([e.checks.pass])
        [tr, en] = gbd.trace.checkMessage(e);
        return
    end
end
both = gbd.calc.shared.say('accept_design_no_reason');
[tr, en] = deal(both{:});
end

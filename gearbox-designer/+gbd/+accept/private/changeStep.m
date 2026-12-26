function r = changeStep(C, ids, factor)
%CHANGESTEP The design again with the inputs ids multiplied by factor.
%   The value is the gbd.size.run result, also one without a design. Inputs that then contradict
%   each other are not run: the reason is their message.

say = @gbd.calc.shared.say;
reg = copy(C.reg);
for id = ids
    reg.set(id{1}, reg.value(id{1}) * factor);
end
X = reg.conflicts();
if ~isempty(X)
    r = gbd.accept.outcome('not_evaluated', say('accept_change_conflict', ...
        {gbd.ui.readableText(X(1).msg_tr, 'tr'), gbd.ui.readableText(X(1).msg_en, 'en')}));
    return
end
old = C.got.design;
res = gbd.size.run(reg);
if ~res.ok
    state = 'finding';
    if startsWith(res.message_en, 'Unexpected error')
        state = 'error';
    end
    r = gbd.accept.outcome(state, say('accept_change_no_design', {res.message, res.message_en}), res);
    return
end
r = gbd.accept.outcome('ok', say('accept_change_text', old.arch, round(gbd.arch.massOf(old.R.best), 2), ...
    res.arch, round(gbd.arch.massOf(res.R.best), 2)), res);
end

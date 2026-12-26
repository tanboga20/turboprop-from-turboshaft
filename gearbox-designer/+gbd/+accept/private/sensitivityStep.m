function r = sensitivityStep(C)
%SENSITIVITYSTEP The sensitivity of the design to every input its page can change.
%   An entry per variant: 'not_evaluated' where the changed input contradicts another one,
%   'finding' where no design was found; one for a value that is not given, which is not moved.

V = gbd.sens.variables();
R = gbd.sens.run(C.got.design, {V.id});
if ~R.ok
    r = gbd.accept.outcome('finding', {R.message_tr, R.message_en});
    return
end
items = gbd.accept.item();
states = struct('ok', 'ok', 'no_design', 'finding', 'conflict', 'not_evaluated', 'cancelled', 'skipped');
for w = reshape(R.rows, 1, [])
    v = V(strcmp({V.id}, w.id));
    label = {[v.label_tr ' ' gbd.sens.valueText(v, w.value, 'tr')], ...
        [v.label_en ' ' gbd.sens.valueText(v, w.value, 'en')]};
    why = {w.reason_tr, w.reason_en};
    if strcmp(w.status, 'ok')
        why = gbd.calc.shared.say('accept_design_mass', round(w.mass, 2));
    end
    items(end + 1) = gbd.accept.item(label, states.(w.status), why); %#ok<AGROW>
end
for w = R.not_given
    v = V(strcmp({V.id}, w.id));
    items(end + 1) = gbd.accept.item({v.label_tr, v.label_en}, 'not_evaluated', ...
        {w.reason_tr, w.reason_en}); %#ok<AGROW>
end
r = gbd.accept.outcome(items, [], R);
end

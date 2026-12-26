function N = notGiven(res)
%NOTGIVEN The variables of the sensitivity that the design res has no value of its own for.
%   N = gbd.sens.notGiven(res) takes a gbd.run result and gives a 1xK struct array with the
%   fields id (of gbd.sens.variables), reason_tr and reason_en. The app put an estimate, an
%   upper bound or a rule in the place of such a value, or left it out
%   (gbd.lib.origins). Moving it by ten per cent would show how the design follows a number
%   that nobody gave for this engine, so it is not calculated.
N = reshape(struct('id', {}, 'reason_tr', {}, 'reason_en', {}), 1, 0);
if ~isfield(res, 'params') || ~isfield(res.params, 'mission_mode') || isempty(res.params.mission_mode)
    return                                          % a run of a version that did not ask
end
O = gbd.lib.origins(res.params, res.sources);
O = O(~strcmp({O.choice}, 'entered'));
for v = gbd.sens.variables()
    if any(ismember(v.inputs, {O.id}))
        N(end + 1) = struct('id', v.id, ...
            'reason_tr', sprintf(gbd.ui.str('sensitivity_reason_not_given', 'tr'), v.label_tr), ...
            'reason_en', sprintf(gbd.ui.str('sensitivity_reason_not_given', 'en'), v.label_en)); %#ok<AGROW>
    end
end
end

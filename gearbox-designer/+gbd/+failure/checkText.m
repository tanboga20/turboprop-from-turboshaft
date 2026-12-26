function [state, text] = checkText(c, lang)
%CHECKTEXT What the full check says about one condition, in words.
%   [state, text] = gbd.failure.checkText(c, lang) for a check c of gbd.failure.analysis: the word for its
%   state ('Passed') and the value beside its limit with the part it is about, or the reason why
%   there is no value.

if strcmp(c.state, 'waiting')
    state = gbd.ui.str('failure_state_waiting', lang);
    text = gbd.ui.str('failure_waiting_text', lang);
    return
end
if strcmp(c.cause, 'none')
    state = gbd.ui.str('failure_state_none', lang);
else
    state = gbd.ui.str(['auditpage_word_' c.state], lang);
end
if isnan(c.value)
    text = c.(['reason_' lang]);
    return
end
text = gbd.ui.amountText(c.value, c.unit, lang);
if ~isnan(c.limit)
    key = 'failure_value_min';
    if strcmp(c.sense, 'max')
        key = 'failure_value_max';
    end
    text = sprintf(gbd.ui.str(key, lang), text, gbd.ui.amountText(c.limit, c.unit, lang));
end
if ~isempty(c.(['part_' lang]))
    text = [text ' · ' c.(['part_' lang])];
end
if strcmp(c.state, 'not_evaluated') && ~isempty(c.(['reason_' lang]))
    text = [text '. ' c.(['reason_' lang])];        % a value beside its limit that is not judged says why
end
end

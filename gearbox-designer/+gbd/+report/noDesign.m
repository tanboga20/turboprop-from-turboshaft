function N = noDesign(res, lang)
%NODESIGN How a run without a design ended, and what to do next.
%   N = gbd.report.noDesign(res, lang) for a gbd.run result with ok false gives, in lang, 'tr'
%   or 'en', a struct with
%     kind    'not_started'  an input is in conflict or missing, so nothing was calculated
%             'error'        the calculation stopped with an unexpected error
%             'none'         the calculation ran and no design fits the inputs
%     title   that in a heading ("Bu girdilere uygun tasarım bulunamadı")
%     next    the next step; the reason itself is the message of the result
%   The texts are the dictionary rows ui_card_fail_*, ui_card_start_* and ui_card_error_*.
%   Error gbd:ui:lang for another language.

T = gbd.ui.str(lang);
tools = @(varargin) cellfun(@(id) T.(['tool_' id '_title']), varargin, 'UniformOutput', false);
forced = strcmp(res.mode, 'forced');
stopped = {'stopped with an error', 'calculation could not be completed'};      % gbd.run, an arrangement's run
if startsWith(res.message_en, 'Unexpected error') || forced && contains(res.message_en, stopped)
    kind = 'error';
    next = sprintf(T.ui_card_error_next, T.project_about_report);
elseif isempty(res.trace)
    kind = 'not_started';
    names = tools('design_engine');
    next = sprintf(T.ui_card_start_next, names{:});
else
    kind = 'none';
    names = tools('design_engine', 'design_arch');
    next = sprintf(T.ui_card_fail_next, names{:});
    if forced                               % the other arrangements were not tried
        defs = gbd.params.definitions();
        label = defs(strcmp({defs.id}, 'architecture')).(['label_' lang]);
        next = sprintf(T.ui_card_fail_next_one, names{1}, label);
    end
end
keys = struct('error', 'ui_card_error_title', 'not_started', 'ui_card_start_title', 'none', 'ui_card_fail_title');
N = struct('kind', kind, 'title', T.(keys.(kind)), 'next', next);
end

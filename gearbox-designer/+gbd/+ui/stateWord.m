function w = stateWord(state, lang)
%STATEWORD The word of the state of a check, the same in every table of the app.
%   w = gbd.ui.stateWord(state, lang) is the word of state in lang, 'tr' or 'en':
%     'pass'            Uygun / Passed              (also true)
%     'finding'         Uygun değil / Failed        (also 'fail' and false)
%     'not_evaluated'   Değerlendirilemedi / Not evaluated
%   from the rows page_state_* of the dictionary, the one place these words are written:
%   the calculators, the calculation trace, the validation and the tables of the CAD
%   pages show a state with them. A check that is not evaluated never reads as passed.
%   Error gbd:ui:state for any other state.

if islogical(state) && isscalar(state)
    names = {'finding', 'pass'};
    state = names{state + 1};
elseif strcmp(state, 'fail')
    state = 'finding';
end
if ~any(strcmp(state, {'pass', 'finding', 'not_evaluated'}))
    error('gbd:ui:state', 'The state of a check is ''pass'', ''finding'' or ''not_evaluated''.');
end
w = gbd.ui.str(['page_state_' char(state)], lang);
end

function text = progressText(code, k, K, lang)
%PROGRESSTEXT What a run is doing, in words, for the window that shows its progress.
%   text = gbd.ui.progressText(code, k, K, lang): code, k and K are what the option 'Progress' of
%   gbd.run and the progress of gbd.size.settle and gbd.goal.withNear give. '' for the codes that only
%   the app itself words: a round of the settling and the search for a goal.

code = char(code);
[kind, arch] = strtok(code, '_');
switch kind
    case 'width'                            % the search over every face width: k designs so far
        text = sprintf(gbd.ui.str('width_progress', lang), arch(2:end), k);
    case 'weigh'                            % the lightest of them with their shafts: k designs so far
        text = sprintf(gbd.ui.str('width_weighed', lang), arch(2:end), k);
    case 'size'
        text = '';
        switch code
            case {'size_heat', 'size_grades'}
                text = sprintf(gbd.ui.str([code '_progress'], lang), k);
            case 'size_teeth'
                text = gbd.ui.str('size_teeth_progress', lang);
        end
    case 'near'                             % the designs of nearly equal mass: the one that is judged
        text = sprintf(gbd.ui.str('near_progress', lang), k);
    case 'goal'
        text = '';
    otherwise
        text = sprintf(gbd.ui.str('ui_progress_msg', lang), code, k, K);
end
end

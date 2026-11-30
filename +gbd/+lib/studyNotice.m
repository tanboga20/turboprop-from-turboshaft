function s = studyNotice(S, arch, lang)
%STUDYNOTICE The notice on the fixed assumptions of the T700 study, as the views show it.
%   s = gbd.lib.studyNotice(S, arch, lang)
%
%   S and arch are those of gbd.lib.differsFromStudy, lang 'tr' or 'en'. s is '' when the
%   case keeps the study (differsFromStudy false). Otherwise it is the dictionary text
%   note_study_fixed, which names each fixed load and layout assumption of the study
%   with the value the code uses, and, when MTOW_kg is above 8,618 kg, the sentence
%   note_study_mtow after it, with that mass in the number format of lang: the
%   gyroscopic manoeuvre of the study (2.5 rad/s yaw with 1.0 rad/s pitch and n_z 2.5,
%   CS 23.371(a)(2)) is a rule of CS 23, whose commuter category ends at a maximum
%   take-off mass of 8,618 kg (EASA CS-23, Amendment 4, CS 23.1(a)(2), PDF p. 8). The
%   summary card of the app and the HTML report show it.
%   Error gbd:ui:lang for another language.

T = gbd.ui.str(lang);                       % gbd:ui:lang unless 'tr' or 'en'
s = '';
if ~gbd.lib.differsFromStudy(S, arch)
    return
end
s = T.note_study_fixed;
cs23 = 8618;                                % kg, the largest MTOW of CS 23 (commuter category)
if isfield(S, 'MTOW_kg') && isscalar(S.MTOW_kg) && S.MTOW_kg > cs23
    s = [s ' ' sprintf(T.note_study_mtow, gbd.ui.fmt(S.MTOW_kg, lang))];
end
end

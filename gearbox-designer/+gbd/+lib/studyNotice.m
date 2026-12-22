function s = studyNotice(S, arch, lang, cs23Sentence)
%STUDYNOTICE The notice on the fixed assumptions of the T700 study, as the views show it.
%   s = gbd.lib.studyNotice(S, arch, lang)
%   s = gbd.lib.studyNotice(S, arch, lang, false) leaves the CS 23 sentence out, for a
%   view that shows it already as a warning (the cs23_mtow row of
%   gbd.report.designWarnings on the design result page).
%
%   S and arch are those of gbd.lib.differsFromStudy, lang 'tr' or 'en'. When the case
%   leaves the study (differsFromStudy true), s starts with the dictionary text
%   note_study_fixed, which names each fixed load and layout assumption of the study
%   with the value the code uses. When MTOW_kg is above 8,618 kg, the sentence
%   note_study_mtow follows it, or stands alone when every other input is the study's,
%   with that mass in the number format of lang: the
%   gyroscopic manoeuvre of the study (2.5 rad/s yaw with 1.0 rad/s pitch and n_z 2.5,
%   CS 23.371(a)(2)) is a rule of CS 23, whose commuter category ends at a maximum
%   take-off mass of 8,618 kg (EASA CS-23, Amendment 4, CS 23.1(a)(2), PDF p. 8). s is
%   '' when neither holds. The summary card of the app and the HTML report show it.
%   Error gbd:ui:lang for another language.

if nargin < 4
    cs23Sentence = true;
end
T = gbd.ui.str(lang);                       % gbd:ui:lang unless 'tr' or 'en'
parts = {};
if gbd.lib.differsFromStudy(S, arch)
    parts{end + 1} = T.note_study_fixed;
end
cs23 = 8618;                                % kg, the largest MTOW of CS 23 (commuter category)
if cs23Sentence && isfield(S, 'MTOW_kg') && isnumeric(S.MTOW_kg) && isscalar(S.MTOW_kg) && S.MTOW_kg > cs23
    parts{end + 1} = sprintf(T.note_study_mtow, gbd.ui.fmt(S.MTOW_kg, lang));
end
s = strjoin(parts, ' ');
end

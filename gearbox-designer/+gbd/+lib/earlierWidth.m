function [ratio, note] = earlierWidth(values)
%EARLIERWIDTH The face width ratio of a run made before it was an input.
%   [ratio, note] = gbd.lib.earlierWidth(values) for the inputs of a run, a project file or a
%   record of the history, a struct with one field per input id. Before face_width_ratio was
%   an input, every design had the ratio 0.8 (gbd.lib.studyCase); such a run has no field of
%   that name, while a run made since has it, NaN or empty when it was left blank. ratio is
%   0.8 for the first and [] for the second. note is a 1x1 struct with code, msg_tr and msg_en
%   that says the ratio it had and that the app now searches it, or a 1x0 one.

ratio = [];
note = reshape(struct('code', {}, 'msg_tr', {}, 'msg_en', {}), 1, 0);
if isfield(values, 'face_width_ratio') || ~isfield(values, 'n_prop_rpm')
    return
end
ratio = gbd.lib.studyCase().face_width_ratio;
says = @(lang) sprintf(gbd.ui.str('input_note_width', lang), gbd.ui.fmt(ratio, lang), gbd.ui.fmt(ratio, lang));
note = struct('code', 'width', 'msg_tr', says('tr'), 'msg_en', says('en'));
end

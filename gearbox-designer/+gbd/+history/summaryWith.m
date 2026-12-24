function s = summaryWith(fields)
%SUMMARYWITH The summary of a run in the history, with every field.
%   s = gbd.history.summaryWith(fields) is the summary of a run with the fields arch,
%   mode (text), ok (logical), teeth (text), N (a number, or the planet counts of
%   several stages as text, '3 + 5'), mass (kg) and message_tr, message_en: those of
%   the struct fields taken over, the others '' (text), false or NaN.

s = struct('arch', '', 'mode', '', 'ok', false, 'teeth', '', 'N', NaN, 'mass', NaN, ...
    'message_tr', '', 'message_en', '');
for f = reshape(fieldnames(s), 1, [])
    if isfield(fields, f{1})
        s.(f{1}) = fields.(f{1});
    end
end
end

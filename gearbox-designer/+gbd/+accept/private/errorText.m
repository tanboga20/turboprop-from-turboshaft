function t = errorText(err)
%ERRORTEXT What an error says, {tr, en}, with the place in the app it came from.

place = '';
if ~isempty(err.stack)
    place = sprintf(' (%s:%d)', err.stack(1).name, err.stack(1).line);
end
t = gbd.calc.shared.say('accept_why_error', [strtrim(regexprep(err.message, '\s+', ' ')) place]);
end

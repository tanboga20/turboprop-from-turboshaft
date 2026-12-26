function t = both(f)
%BOTH A text made for each language: {f('tr'), f('en')}, f a function of the language or the
%   id of a dictionary text.
if ~isa(f, 'function_handle')
    key = f;
    f = @(lang) gbd.ui.str(key, lang);
end
t = {f('tr'), f('en')};
end

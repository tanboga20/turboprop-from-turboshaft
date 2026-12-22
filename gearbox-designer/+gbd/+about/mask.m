function s = mask(text)
%MASK A text with the user's name and profile folder masked, for an error report.
%   s = gbd.about.mask(text) replaces in text the user profile folder (the USERPROFILE
%   environment variable, e.g. C:\Users\name) by <USERPROFILE>, whatever the case of
%   its letters and whether its parts are separated by \ or / (also doubled, as in
%   JSON text), and then the user name (USERNAME) standing as a word by <USER>, again
%   whatever its case. text is char or string; s is char. A variable that is not set
%   masks nothing.

s = char(text);
profile = getenv('USERPROFILE');
if ~isempty(profile)
    separator = '[/\\]+';                   % one or more of / and \
    parts = regexp(profile, separator, 'split');
    parts = parts(~cellfun(@isempty, parts));
    pattern = regexptranslate('escape', parts{1});     % not strjoin: it reads \ as escapes
    for k = 2:numel(parts)
        pattern = [pattern separator regexptranslate('escape', parts{k})]; %#ok<AGROW>
    end
    s = regexprep(s, ['(?i)' pattern '(?![^/\\\s"''<>:;,)\]])'], '<USERPROFILE>');
end
user = getenv('USERNAME');
if ~isempty(user)
    s = regexprep(s, ['(?i)(?<![A-Za-z0-9])' regexptranslate('escape', user) '(?![A-Za-z0-9])'], '<USER>');
end
end

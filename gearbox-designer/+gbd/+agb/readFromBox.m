function b = readFromBox(s)
%READFROMBOX What the source text of the distance to the propeller says about the accessory gearbox.
%   b = gbd.agb.readFromBox(s) reads a source text of gbd.agb.fromBox: is, whether it is one, push
%   [N·m, 1x2] and before, {value, source} of the distance entered before the box, {NaN, ''}
%   where there was none.

b = struct('is', startsWith(s, gbd.agb.fromBox()), 'push', [0 0], 'before', {{NaN, ''}});
if ~b.is
    return
end
t = regexp(s, pattern('src_agb_push', {'(\d+)', '(\d+)'}), 'tokens', 'once');
if ~isempty(t)
    b.push = str2double(t);
end
t = regexp(s, [pattern('src_agb_before', {'([\d.]+)', '(.*)'}) '$'], 'tokens', 'once');
if ~isempty(t)
    b.before = {str2double(t{1}), t{2}};
end
end

function p = pattern(id, groups)
% The expression that finds the numbers of the text id.
p = regexptranslate('escape', gbd.ui.str(id, 'tr'));
for g = groups
    k = regexp(p, '%[ds]|%g', 'once');
    p = [p(1:k - 1), g{1}, p(k + 2:end)];
end
end

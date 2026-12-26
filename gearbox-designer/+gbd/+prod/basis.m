function b = basis(source_tr)
%BASIS What a number of the production data rests on, from its Turkish source text.
%   b = gbd.prod.basis(source_tr) is 'assumption' for a text with 'uygulamanın varsayımı',
%   also where only a part of the row is assumed, 'missing' for one that starts with 'eksik:'
%   (a value nobody publishes and the user enters) and 'source' for any other. A list of
%   texts (string array or cellstr) gives a cellstr of its size.

s = string(source_tr);
b = repmat({'source'}, size(s));
b(contains(s, 'uygulamanın varsayımı', 'IgnoreCase', true)) = {'assumption'};
b(startsWith(strtrim(s), 'eksik:', 'IgnoreCase', true)) = {'missing'};
if isscalar(b)
    b = b{1};
end
end

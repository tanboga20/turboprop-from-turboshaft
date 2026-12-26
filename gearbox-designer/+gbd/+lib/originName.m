function s = originName(origin, lang)
%ORIGINNAME The origin of an engine value (gbd.lib.origins) in the words of the reader.
%   s = gbd.lib.originName(origin, lang) is one text in lang for one origin code,
%   'yayımlanmış veri' for 'published'. A code this version does not know comes back as it
%   is: a project file of another version may hold one.
s = char(origin);
known = {'published', 'family', 'study', 'assumed', 'estimate', 'bound', 'rule', 'design', 'agb', 'user', ...
    'continuous', 'left_out', 'none'};
if any(strcmp(s, known))
    s = gbd.ui.str(['engdata_origin_' s], lang);
end
end

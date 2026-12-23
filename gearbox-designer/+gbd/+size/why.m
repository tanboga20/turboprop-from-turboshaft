function s = why(cause, v, lang)
%WHY The sentence that says why a shaft was made larger.
%   s = gbd.size.why(cause, v, lang): cause is a condition of gbd.size.shafts ('deflection', 'tilt',
%   'bearing', 'core', 'nose', 'heat' or 'torsion'), v its [before after limit] and lang 'tr' or
%   'en'. The texts are the rows size_why_<cause> of data/strings/size.csv.

v = arrayfun(@(x) gbd.ui.fmt(x, lang, 'Significant', 4), v, 'UniformOutput', false);
if strcmp(cause, 'bearing')                 % without its limit, none
    v = v(1:2);
elseif strcmp(cause, 'heat')                % the life at the new diameter is on the bearing page
    v = v([1 3]);
end
s = sprintf(gbd.ui.str(['size_why_' cause], lang), v{:});
end

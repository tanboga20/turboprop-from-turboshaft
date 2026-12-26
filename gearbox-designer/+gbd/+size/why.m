function s = why(cause, v, lang)
%WHY The sentence that says why a shaft has other diameters than those of the search.
%   s = gbd.size.why(cause, v, lang): cause is a condition of gbd.size.shafts ('deflection', 'tilt',
%   'bearing', 'core', 'nose', 'box', 'heat', 'seat', 'torsion' or 'lighter'), v its [before after limit] and
%   lang 'tr' or 'en'. The texts are the rows size_why_<cause> of data/strings/size.csv.

if strcmp(cause, 'seat')                    % how loose the ring was: a loose ring has no hold
    v = -v(1);
end
if strcmp(cause, 'lighter')                 % the mass itself is that of the drawn parts
    v = {gbd.ui.fmt(v(1) - v(2), lang, 'Significant', 2)};
else
    v = arrayfun(@(x) gbd.ui.fmt(x, lang, 'Significant', 4), v, 'UniformOutput', false);
end
if strcmp(cause, 'bearing')                 % the limit is none
    v = v(1:2);
elseif strcmp(cause, 'heat')                % the life at the new diameter is on the bearing page
    v = v([1 3]);
end
s = sprintf(gbd.ui.str(['size_why_' cause], lang), v{:});
end

function c = reasons(t)
%REASONS What explains the new diameters of a shaft.
%   c = gbd.size.reasons(t): t has the fields causes and values of a row of the table of
%   gbd.size.shafts. c are the causes that the new diameters cured. One that still fails explains
%   nothing beside a cured one: gbd.size.sentences says it on its own. Where none is cured c is
%   every cause.

c = reshape(t.causes, 1, []);
fails = false(size(c));
for k = 1:numel(c)
    v = t.values.(c{k});
    if any(strcmp(c{k}, {'heat', 'seat'}))      % the value after is NaN once it is cured
        fails(k) = ~isnan(v(2));
    else                                        % 'lighter' has no limit
        fails(k) = v(2) > v(3);
    end
end
if ~all(fails)
    c = c(~fails);
end
end

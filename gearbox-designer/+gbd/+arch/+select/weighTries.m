function n = weighTries(of)
%WEIGHTRIES How many designs a search weighs while none of them holds.
%   n = gbd.arch.select.weighTries('first'), of all designs, from the lightest estimate on;
%   gbd.arch.select.weighTries('group'), of one group whose lightest design is only shown beside
%   the selected one. gbd.arch.select.weigh weighs them; gbd.arch.select.prunedSearch keeps as many.
%   Both numbers are choices of the app: sizing and drawing a design takes about half a second.

n = 30;
if strcmp(of, 'group')
    n = 3;
end
end

function [pct, bound] = band(quantity)
%BAND The band a compared quantity of the validation must keep.
%   [pct, bound] = gbd.validate.band(quantity)
%
%   pct is the largest deviation from the published value that passes [%]: 10 for a stage
%   ratio (ratio), 0 for a count (planets, paths), which must be the published one, and
%   NaN for a quantity that is compared but not scored. Both bands are the rule of the
%   app's own validation, not of a document.
%   bound is true for a quantity whose published value is only an upper bound (mass_bound):
%   it has no deviation and no verdict.

pct = NaN;
bound = false;
switch char(quantity)
    case 'ratio'
        pct = 10;
    case {'planets', 'paths'}
        pct = 0;
    case 'mass_bound'
        bound = true;
end
end

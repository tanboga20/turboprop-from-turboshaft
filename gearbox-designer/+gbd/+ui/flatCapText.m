function s = flatCapText(F, lang, digits)
%FLATCAPTEXT Why a recommended flat rating stops at the upper bound of the rating input.
%   s = gbd.ui.flatCapText(F, lang, digits) with F a flat rating whose recommendation is
%   capped (gbd.phys.flatRatingOf, F.capped) is the sentence in lang that names that
%   bound, with the rating written to digits significant digits rounded down, and the
%   power margin it leaves above the request: F.margin in kW rounded down and
%   F.marginPct, its share of the request, to three significant digits rounded down
%   (dictionary row flat_rec_capped). Without a margin (a request of zero or less,
%   which the request's own field rejects) only the bound (flat_rec_capped_bare).

T = gbd.ui.str(lang);
pct = gbd.ui.fmt(F.R.pct_rec, lang, 'Significant', digits, 'Round', 'down');
if isnan(F.margin)
    s = sprintf(T.flat_rec_capped_bare, pct);
else
    s = sprintf(T.flat_rec_capped, pct, gbd.ui.fmt(F.margin, lang, 'Round', 'down'), ...
        gbd.ui.fmt(F.marginPct, lang, 'Significant', 3, 'Round', 'down'));
end
end

function U = unfit(in)
%UNFIT The bearing types that cannot carry the load entered.
%   U = gbd.calc.bearing.unfit(in) is, for the inputs in of the page, a struct array with an
%   element per option the load rules out: choice (the id of the input, 'brg_type'), value (the
%   option), tr and en (why, in a sentence). The page writes it on the card of the option
%   (gbd.tools.CalcPage); the option can still be chosen, its check then says the same.
%   A cylindrical roller bearing (NU) carries no axial load at all: its inner ring slides along
%   the rollers.

U = struct('choice', {}, 'value', {}, 'tr', {}, 'en', {});
T = in.load_spectrum;
Fa = [T.Fa_N(T.share_pct > 0); reshape(in.Fa0_N, [], 1)];
if any(Fa > 0)
    U(end + 1) = struct('choice', 'brg_type', 'value', 'cyl_roller', ...
        'tr', gbd.ui.str('pick_unfit_none', 'tr'), 'en', gbd.ui.str('pick_unfit_none', 'en'));
end
end

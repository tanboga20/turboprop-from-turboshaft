function s = windowText(win, lang)
%WINDOWTEXT The ratio window of an architecture as the messages write it.
%   s = windowText(win, lang): win = [lo hi] with three decimals in the number format of
%   lang ('tr' or 'en'), rounded inward, lo up and hi down, as the parameter model and
%   the screening write the windows of gbd.arch.catalog ("6,933 – 37,156"): a ratio
%   entered as shown is inside the window. Used by gbd.arch.select.noSetMessage and
%   gbd.arch.select.causes.

s = [gbd.ui.fmt(win(1), lang, 'Decimals', 3, 'Round', 'up') ' – ' ...
     gbd.ui.fmt(win(2), lang, 'Decimals', 3, 'Round', 'down')];
end

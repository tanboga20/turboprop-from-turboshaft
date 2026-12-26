function s = ratioText(i, win, lang)
%RATIOTEXT A ratio outside a window, written so that it reads as outside it.
%   s = gbd.arch.ratioText(i, win, lang)
%
%   i is a ratio outside the window win = [lo hi], lang 'tr' or 'en'. s is i in the
%   number format of lang with two decimals; when that text would read as inside the
%   window as gbd.arch.windowText writes it (each end with three decimals rounded
%   inward), with as many more decimals as it takes to read as outside, at most six:
%   i = 4.003 against the window 2 – 4 is "4,003", not "4,00". A ratio inside the
%   window keeps its two decimals. The screening
%   (gbd.arch.screen) and the ratio hull of the parameter model (gbd.params.definitions)
%   write the target ratio with it.

shown = [ceil(win(1) * 1000 - 1e-9), floor(win(2) * 1000 + 1e-9)] / 1000;
d = 2;
while d < 6 && (i < win(1) || i > win(2))       % a ratio inside keeps two decimals
    r = round(i, d);
    if r < shown(1) || r > shown(2)
        break
    end
    d = d + 1;
end
s = gbd.ui.fmt(i, lang, 'Decimals', d);
end

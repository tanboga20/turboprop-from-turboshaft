function s = windowText(win, lang)
%WINDOWTEXT The ratio window of an architecture as the texts write it.
%   s = gbd.arch.windowText(win, lang)
%
%   win = [lo hi] in the number format of lang ('tr' or 'en'): each end with three
%   decimals, rounded inward, lo up and hi down, as the windows of gbd.arch.catalog are
%   given, so that a ratio entered as shown lies inside the window; an end that reads as
%   a whole number is written without its decimals ("6,587 – 100", "2.566 – 10"). The
%   screening (gbd.arch.screen), the ratio hull of the parameter model
%   (gbd.params.definitions) and the messages of gbd.arch.select write windows with it.

s = [endText(win(1), lang, 'up') ' – ' endText(win(2), lang, 'down')];
end

function s = endText(x, lang, way)
% One end of the window: three decimals rounded the way given, a whole one without them.
s = gbd.ui.fmt(x, lang, 'Decimals', 3, 'Round', way);
s = regexprep(s, ['\' gbd.ui.byLang(lang, ',', '.') '000$'], '');
end

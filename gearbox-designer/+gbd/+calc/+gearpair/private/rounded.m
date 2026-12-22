function t = rounded(x, direction)
%ROUNDED x in the number format of each language, rounded the safe way ('up' for a lower
%   bound, 'down' for an upper one), {tr, en}.
t = {gbd.ui.fmt(x, 'tr', 'Round', direction), gbd.ui.fmt(x, 'en', 'Round', direction)};
end

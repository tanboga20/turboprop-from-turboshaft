function t = roundedTo(x, way)
%ROUNDEDTO A limit in both languages, rounded 'up' or 'down' to three significant digits, so
%   that the value entered as shown is allowed.
t = {gbd.ui.fmt(x, 'tr', 'Significant', 3, 'Round', way), gbd.ui.fmt(x, 'en', 'Significant', 3, 'Round', way)};
end

function S = seat(side, d, load, type, PC)
%SEAT The tolerance class the makers recommend for a bearing seat.
%   S = gbd.calc.fits.seat(side, d, load, type, PC) for the seat of the bearing's
%   'bore' (the shaft) or 'outside' diameter (the housing) of nominal size d [mm]; load is
%   the load as the ring sees it: 'rotating' (it runs round the ring: the inner ring of a
%   shaft that turns under a load fixed in space, the outer ring in a planet) or
%   'stationary'; type 'ball' or 'roller'; PC the ratio P/C of the dynamic equivalent load
%   to the dynamic load rating (left out, NaN or []: the normal load). S has the fields
%     class        the class suggested, '' when the tables have none for the size
%     table_class  the class of the maker's table; class is its finer grade where the
%                  table's remark gives it for high accuracy (js5, k5, m5 and h5 for js6,
%                  k6, m6 and h6)
%     level        'light' (P/C <= 0.05), 'normal' (<= 0.10) or 'heavy'
%     exact        false when the tables have no row for a heavy load at this size and the
%                  row of the normal load is given (assumption of the app)
%     source       the pages it was read from
%   Sources (data/bearing_seats.csv, in each row): JTEKT, Table 9-4 (solid steel shafts,
%   housings of cast iron or steel), and NSK, CAT. No. E9010c. The two differ in the load
%   steps (NSK 0.06 and 0.13) and for a lightly loaded shaft up to 18 mm (h5 and js5):
%   the one that gives the tighter fit is taken.

persistent T
if isempty(T)
    file = fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), 'data', ...
        'bearing_seats.csv');
    T = gbd.lib.readLibrary(file, {'d_lo', 'd_hi'});
end
level = 'normal';
if nargin > 4 && ~isempty(PC) && ~isnan(PC)
    if PC <= 0.05
        level = 'light';
    elseif PC > 0.10
        level = 'heavy';
    end
end
S = struct('class', '', 'table_class', '', 'level', level, 'exact', true, 'source', '');
rows = T(T.side == string(side) & T.load == string(load) & T.type == string(type) ...
    & T.d_lo < d & d <= T.d_hi, :);
t = rows(rows.level == level, :);
if isempty(t) && strcmp(level, 'heavy')
    t = rows(rows.level == "normal", :);
    S.exact = isempty(t);
end
if ~isempty(t)
    S.class = char(t.class);
    S.table_class = char(t.table_class);
    S.source = char(t.source_url);
end
end

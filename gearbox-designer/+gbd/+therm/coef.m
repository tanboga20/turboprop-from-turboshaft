function c = coef(id)
%COEF A heat transfer coefficient of the thermal network, with its range.
%   c = gbd.therm.coef(id) for a row of data/thermal/coefficients.csv has the fields
%     id, lo, mid, hi, unit      the range of the coefficient and its middle value
%     name_tr, name_en           what it is (data/strings/therm.csv)
%     source_tr, source_en       where it comes from: a report that was read, or 'uygulamanın
%                                varsayımı: ...' / 'assumption of the app: ...' with the reason
%     source_url, read_date      '' for an assumption
%   T = gbd.therm.coef() is the whole table.
%   Error gbd:therm:coef for an unknown id.

T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), ...
    'data', 'thermal', 'coefficients.csv'), {'lo', 'mid', 'hi'});
if nargin == 0
    c = T;
    return
end
k = find(T.id == string(id));
if ~isscalar(k)
    error('gbd:therm:coef', 'Unknown heat transfer coefficient: %s.', char(id));
end
name = gbd.calc.shared.say(['therm_coef_' char(id)]);
url = T.source_url(k);
date = T.read_date(k);
if ismissing(url)
    [url, date] = deal("");
end
c = struct('id', char(id), 'lo', T.lo(k), 'mid', T.mid(k), 'hi', T.hi(k), 'unit', char(T.unit(k)), ...
    'name_tr', name{1}, 'name_en', name{2}, 'source_tr', char(T.source_tr(k)), 'source_en', char(T.source_en(k)), ...
    'source_url', char(url), 'read_date', char(date));
end

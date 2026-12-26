function s = steel(id, type, own)
%STEEL The steel a rolling bearing is made of and what it does to its fatigue life.
%   s = gbd.calc.bearing.steel(id, type, own): id is one of
%     'catalogue'   the steel of an ordinary catalogue bearing, which ISO 281 counts with
%     'cevm'        AISI 52100 or 9310, remelted in vacuum (CEVM)
%     'vimvar'      M50, melted and remelted in vacuum (VIM-VAR)
%     'own'         a steel with a life factor of the user's own, own
%   type is a bearing type of gbd.calc.bearing.factors().types or of a design (gbd.arch.parts:
%   'roller', 'QJ', 'ball'). s has the fields
%     id, name_tr, name_en   the steel
%     factor     its life factor against the air-melted steel of 1949, on which the ratings of the
%                catalogues stood then: 6 = 2 (steel) x 3 (melting) for 'cevm' and 12 for 'vimvar'
%                (NASA TM-87014, PDF p. 10-11, after the ASME design guide of 1971; Lynwander, Gear
%                Drive Systems, p. 162-163). NaN for 'catalogue' and 'own'
%     b_m, p     the part of it that the load rating C holds today (ISO 281:2007, Tables 1, 6) and
%                the exponent of the life
%     counted    b_m^p, the same part as a factor of the life
%     a          the factor that is left for the life: factor/b_m^p, 1 for 'catalogue', own as it is
%   s = gbd.calc.bearing.steel() gives the ids. gbd.calc.bearing.steelLife puts a into the life.

ids = {'catalogue', 'cevm', 'vimvar', 'own'};
if nargin == 0
    s = ids;
    return
end
id = char(id);
if ~any(strcmp(id, ids))
    error('gbd:calc:bearing:steel', 'steel: no bearing steel ''%s''.', id);
end
[b_m, p] = deal(1.3, 3);                    % a ball bearing without filling slots
if any(strcmp(type, {'roller', 'cyl_roller'}))
    [b_m, p] = deal(1.1, 10 / 3);
elseif strcmp(type, 'spherical_roller')
    [b_m, p] = deal(1.15, 10 / 3);
elseif ~any(strcmp(type, {'deep_groove', 'angular_40', 'four_point', 'QJ', 'ball'}))
    error('gbd:calc:bearing:steel', 'steel: no bearing type ''%s''.', type);
end
factor = NaN;
a = 1;
switch id
    case 'cevm'
        factor = 6;
    case 'vimvar'
        factor = 12;
    case 'own'
        a = own;
        if isempty(a)
            a = NaN;
        end
end
if ~isnan(factor)
    a = factor / b_m^p;
end
s = struct('id', id, 'name_tr', gbd.ui.str(['bearing_steel_' id], 'tr'), 'name_en', gbd.ui.str(['bearing_steel_' id], 'en'), ...
    'factor', factor, 'b_m', b_m, 'p', p, 'counted', b_m^p, 'a', a);
end

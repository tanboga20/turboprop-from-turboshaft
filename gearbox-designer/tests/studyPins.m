function P = studyPins(lang)
%STUDYPINS The pinned results of the T700 example, in one place.
%   P = studyPins() has the fields
%     drawn     the mass of the drawn parts of the selected design with its final shafts [kg],
%                designCase('M1'): the face widths 0.8 times the diameter
%     drawn_N   the same for the design chosen among those of 3, 4 and 5 planets
%     estimate, estimate_N   what the search estimates for the lightest design, and for the lightest
%                one of 3, 4 and 5 planets, before their shafts get their final sizes
%     designs, sets     the valid designs and the tooth sets of that search
%     free      the mass of the example as the app opens with it (every face width tried)
%     settled, settled_free    drawn and free after "Hesapla", with the running temperatures
%                (gbd.size.run)
%   studyPins(lang) has the masses as texts with two decimals.
%   The numbers are an alarm against changes nobody meant. They moved on 23 December 2026 from
%   76.88 kg: the mass is that of the drawn parts now, without the 6 kg of accessory drives and
%   the tenth for small parts, which are not drawn, and the design has its final shafts, flange,
%   splines, hubs and spacer rings, each shaft with the lightest section that holds.
%   On 24 December 2026 they moved again: the propeller shaft has its size before the designs are
%   compared, one that meets every condition comes before a lighter one, the shaft is checked below
%   its spline, and fits and liners are those of the running temperatures.

P = struct('drawn', 80.873878149, 'drawn_N', [85.301987899 80.873878149 87.853708636], ...
    'estimate', 84.741225416, 'estimate_N', [88.545004563 84.741225416 91.364056914], ...
    'designs', 5106, 'sets', 6367, 'free', 70.128945609, ...
    'settled', 80.873878149, 'settled_free', 76.870889925);
if nargin
    for f = {'drawn', 'estimate', 'free', 'settled', 'settled_free'}
        P.(f{1}) = gbd.ui.fmt(P.(f{1}), lang, 'Decimals', 2);
    end
end
end

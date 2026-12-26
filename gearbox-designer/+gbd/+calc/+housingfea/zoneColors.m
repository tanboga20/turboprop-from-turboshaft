function c = zoneColors(z)
%ZONECOLORS The colours in which a picture shows the zones of a housing.
%   c = gbd.calc.housingfea.zoneColors(z): numel(z) x 3, for the numbers of gbd.calc.housingfea.zoneNames; light, so that
%   black text can be read on them.

c = [0.74 0.84 0.94; 0.99 0.80 0.60; 0.78 0.90 0.72; 0.98 0.91 0.58; 0.95 0.70 0.70; 0.83 0.76 0.92; ...
    0.66 0.88 0.86; 0.85 0.85 0.85; 0.88 0.78 0.66];
c = c(z, :);
end

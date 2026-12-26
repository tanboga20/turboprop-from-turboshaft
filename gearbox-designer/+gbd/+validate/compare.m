function [dev, pass] = compare(quantity, app, published)
%COMPARE The deviation of one value of a design from the published value, and its verdict.
%   [dev, pass] = gbd.validate.compare(quantity, app, published)
%
%   quantity is the name of the value, as data/gearboxes.csv names it (ratio, planets,
%   paths, z_s, z_p, z_r, module, pressure_angle, face_width, helix_angle, ratio_total),
%   app the value of the design and published the published one; NaN where it is not
%   published. dev is the deviation in per cent, 100 (app - published)/published; NaN
%   (an empty cell of the record) when the published value is NaN or 0, as the helix
%   angle 0 of a spur stage, which has no relative deviation. pass is the verdict of a
%   scored quantity, 1 or 0, and NaN for a quantity that is not scored or not published:
%     ratio            a stage ratio passes within ±10 % of the published one, |dev| <= 10
%                      (10 % itself within: the bound takes 1e-9 % for rounding)
%     planets, paths   a count passes when it is the published one, app == published
%   The bands are those of gbd.validate.band. A published value that is only an upper bound
%   (mass_bound) has neither a deviation nor a verdict.
%   The tooth counts, the module, the pressure angle, the face width, the helix angle and
%   the overall ratio ratio_total are compared but not scored: the overall ratio follows
%   from the input speeds, and the rest says how near the design comes. The two runs of
%   the validation and what they score: gbd.validate.run.

[band, bound] = gbd.validate.band(quantity);
dev = NaN;
if ~isnan(published) && published ~= 0 && ~bound
    dev = 100 * (app - published) / published;
end
pass = NaN;
if isnan(published) || isnan(band)
    return
end
if band == 0
    pass = double(app == published);
else
    pass = double(abs(dev) <= band + 1e-9);
end
end

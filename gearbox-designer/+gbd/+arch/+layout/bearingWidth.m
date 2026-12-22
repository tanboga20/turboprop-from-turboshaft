function B = bearingWidth(d)
%BEARINGWIDTH The width of a rolling bearing of bore d in the app's rough mass model [mm].
%   B = gbd.arch.layout.bearingWidth(d) = 0.22 (1.6 d + 20), the width and outer diameter
%   legacy rgb_mass takes for a bearing of bore d [mm]; the four-point bearing of a
%   propeller shaft is 1.2 times as wide. The spans of a design are made of these widths
%   (gbd.arch.layout.stageSpan, overhang, propSpan).

B = 0.22 * (1.6 * d + 20);
end

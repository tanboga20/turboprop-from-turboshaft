function v = vMax()
% The pitch line speed limit of the stage [m/s]: a helical stage, NASA RP-1152, Table 1,
% PDF p. 9, footnote a (aircraft, high precision).
v = gbd.audit.limit('pitch_line_helical', 'N');
end

function w = rpm2rads(n_rpm)
%RPM2RADS Convert rotational speed from rpm to rad/s.
    w = n_rpm * 2 * pi / 60;
end

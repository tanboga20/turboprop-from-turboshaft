function L = withTilt(L, in)
%WITHTILT Puts the tilt and the clearance of the bearing page into the loads of gbd.calc.bearing.life.
%   L = gbd.calc.bearing.withTilt(L, in) with the inputs in of gbd.calc.bearing.spec: gap_um
%   (the clearance while the bearing runs), shaft_tilt_mrad (the tilt from the bending of the
%   shaft, at the largest load) and case_tilt_mrad (the tilt from the housing). When all three
%   are empty L stays as it is; when one is given an empty one counts as 0.

x = {in.gap_um, in.shaft_tilt_mrad, in.case_tilt_mrad};
if all(cellfun(@isempty, x))
    return
end
x(cellfun(@isempty, x)) = {0};
[L.gap, L.tilt_load, L.tilt_case] = deal(x{1} / 1000, x{2} / 1000, x{3} / 1000);
end

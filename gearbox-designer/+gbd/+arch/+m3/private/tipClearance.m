function c = tipClearance(s1, s2, g, d_in, d_prop)
% The clearances [c_2,prop, c_3,in, c_4,in] in modules between the tips of the gears and
% the parts at the axes they pass: an idler's gear (stage s1) against the propeller shaft
% (outer diameter d_prop) in the plane of the first stage, the gear's axis a_2 from the
% propeller axis; its pinion (stage s2) against the input shaft (d_in) in the plane of the
% second stage, a_1 from the input axis; and the output gear (stage s2) against the front
% bearing of the input shaft, the offset e of g away, whose outer diameter D_brg,in =
% 1.6 d_in + 20 (bearingOD) lies within the output gear's face in the axial layout. The
% tip circle is set against the shaft's outer diameter at the centre distance: the model
% has one diameter for each shaft, and the shoulders and the housings of the bearings are
% not modelled (an assumption of the app).
c = [(2 * s2.g.a - s1.g.da2 - d_prop) / (2 * s1.mn), (2 * s1.g.a - s2.g.da1 - d_in) / (2 * s2.mn), ...
    (2 * g.e - s2.g.da2 - bearingOD(d_in)) / (2 * s2.mn)];
end

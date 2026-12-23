function t = gearGrindTime(z, s, b, Qw)
%GEARGRINDTIME The grinding time of a gear, tooth space by tooth space with a profile wheel.
%   t = gbd.prod.gearGrindTime(z, s, b, Qw) = z s b/(60 Qw) [min]
%     z    number of teeth
%     s    the whole radial infeed of the wheel [mm]: the stock of a flank over sin(alpha_n)
%     b    length of a tooth [mm]
%     Qw   specific removal rate, radial infeed times feed speed [mm³/(mm s)]
%   The wheel grinds both flanks of a space at once. Idle strokes, indexing and dressing are
%   not in it.
%   Source: A. Türich and others, "Innovative Concepts for Grinding Wind Power Energy Gears",
%   Gear Technology 06/2009, Figure 2 and Table 1 (3 mm, 278 mm at 10 mm³/(mm s): 83.4 s per
%   space), https://ik.imagekit.io/agmamedia/gt/issues/0609x/turich.pdf (read 2026-12-22).

t = z * s * b / (60 * Qw);
end

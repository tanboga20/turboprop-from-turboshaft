function f = waveAt(m, spin, way)
%WAVEAT The frequency of a wave that runs around a turning gear, in the frame of the gear [Hz].
%   f = gbd.calc.gearbody.waveAt(m, spin, way): m is a mode of gbd.calc.gearbody.modes, spin the speed
%   of the gear [turns per second], an array. way: 1 for the wave that runs with the turning, -1 for the
%   one against it. A standing gear has both at the same frequency. The Coriolis force parts them.

f = way * m.g * spin + sqrt(max(0, m.f^2 + (m.B + m.g^2) * spin.^2));
end

function r = resolution()
%RESOLUTION The difference of the noise index below which two designs count as equal [dB].
%   r = gbd.calc.noise.resolution() is 5: where the indices of two gear pairs of NASA TM-106647
%   differ by more, the index names the quieter one in 57 of 58 cases (gbd.calc.noise.nasaPairs,
%   NoiseCalcTest); the same gears measured three times differ by 2 to 4 dB there, up to 7.8
%   after they were taken apart (NASA TM-106511, 4.3).

r = 5;
end

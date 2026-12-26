function T = steelLimit(steel)
%STEELLIMIT The highest temperature a bearing of this steel is made for [°C].
%   T = gbd.calc.bearing.steelLimit(steel): 150 for 'normal', the steel of a catalogue bearing, and 200
%   for 'S1', the same steel tempered hotter (SKF, Steel and heat treatment solutions, classes S0
%   and S1), 260 for 'M50', the steel of aircraft bearings (Lynwander, Gear Drive Systems, ch. 4).
%   Above it the rings grow for good and the clearance is no longer the ordered one.

T = [150 200 260];
T = T(strcmp({'normal', 'S1', 'M50'}, steel));
end

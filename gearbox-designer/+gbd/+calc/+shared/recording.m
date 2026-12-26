function tf = recording(tf)
%RECORDING Whether calculations write down which inputs they read (gbd.calc.shared.Reads).
%   tf = gbd.calc.shared.recording() is true, but after gbd.calc.shared.recording(false): the inputs are then
%   plain structs, and a change of any input calculates again what gets them. The tests compare the two.

persistent on
if isempty(on)
    on = true;
end
if nargin > 0
    on = tf;
end
tf = on;
end

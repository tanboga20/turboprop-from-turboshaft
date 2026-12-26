function last = shown(dry)
%SHOWN How long the drawings and the data follow a gearbox without oil.
%   last = shown(dry) in min for the result dry of gbd.calc.special.oilLoss: a third longer than
%   the longest of the three runs lasts, at least 3 and at most 120 minutes. What the network gives
%   later has no meaning: something has jammed or lost its strength by then.

last = min(120, max(3, 1.3 * dry.minutes(3)));
end

function d = ringPin(rim, r)
%RINGPIN The diameter of the pins that hold a ring gear in the housing [mm].
%   d = gbd.arch.layout.ringPin(rim, r): the widest pin of r.pins (gbd.arch.layout.drawnRules) half
%   of which takes no more than a third of the rim [mm], the ring outside its teeth, as
%   gbd.cad.plan.ringHold chooses it; rim may be an array.

d = 3;
for pin = r.pins
    d = max(d, pin * (pin / 2 <= rim / 3 + 1e-9));
end
end

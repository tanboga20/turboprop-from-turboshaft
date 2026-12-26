function front = frontOf(in, t, s, d)
%FRONTOF How thick the front plate of a planet carrier is and how high it stands.
%   front = gbd.cad.plan.frontOf(in, t, s, d): in the inputs of the run with in.cad.mount and .coupling, t and s the tooth
%   set and the stage, d the diameter of the shaft it drives [mm]. Fields t, the thickness of the plate, and
%   h, the height of the bosses with the seats of flexible pins (gbd.calc.housingfea.flexPin); with other
%   pins there are none and h = t [mm].

tc = gbd.cad.plan.carrierPlate(s);
front = struct('t', tc, 'h', tc);
if isfield(in, 'cad') && strcmp(in.cad.mount, 'flexpin') && ~gbd.arch.stage.isPlain(s.brg)
    p = gbd.calc.housingfea.flexPin(t, s, in, gbd.cad.plan.plateOf(d, ~strcmp(in.cad.coupling, 'diaphragm')));
    front = struct('t', p.plate_t, 'h', p.s_seat);
end
end

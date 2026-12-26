function d = driveOf(t, in, r)
%DRIVEOF The shaft of the drive gears of a take-off.
%   d = driveOf(t, in, r) for an element t of gbd.agb.site(res).takeoffs, the inputs of the
%   design in and the rules r (gbd.agb.rules) has the fields
%     root      least root diameter of a gear on it [mm]
%     bore      bore of the bearings the accessory gearbox gives it [mm], NaN for none
%     m_seats   least mass of those two bearings [kg], 0 for none
%     D_seat    their outer diameter [mm], 0 for none
%     r_shaft   radius of what turns there [mm]
%   'own': the drive shaft of the accessory gearbox, sized by its loads later on, from 20 mm.
%   'shaft': the shaft of the reducer carries the gear; the rim under the teeth is at least 1.2
%   tooth depths, the bound of Y_B = 1 of ISO 6336-3:2019, (68), for a module of 2 mm.
%   'sleeve': a sleeve with a wall of 5 mm at least about the floating shaft.

d = struct('root', NaN, 'bore', NaN, 'm_seats', 0, 'D_seat', 0, 'r_shaft', t.d_o / 2);
switch t.drive
    case 'own'
        [d.bore, d.m_seats, d.D_seat] = seats(in.shaft_d0_stage1);
        d.r_shaft = d.bore / 2;
        d.root = d.bore;
    case 'sleeve'
        [d.bore, d.m_seats, d.D_seat] = seats(t.d_o + 2 * r.wall);
        d.r_shaft = d.bore / 2;
        d.root = d.bore;
    otherwise
        d.root = t.d_o + 2 * 1.2 * 2.25 * 2;
end
end

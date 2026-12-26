function f = ownTilt(KHb, w, c, made)
%OWNTILT The misalignment that the K_Hβ of the sizing stands for.
%   f = gbd.calc.housingfea.ownTilt(KHb, w, c) [µm]: w the line load [N/mm], c the mesh stiffness c_γβ
%   [N/(mm µm)]. On teeth without a crown it gives the face load factor KHb by ISO 6336-1:2019, 7.5.1, (41) and (43).
%   f = gbd.calc.housingfea.ownTilt(KHb, w, c, made): made is the face load factor that making and mounting alone
%   give (load_spread of the table of the limits). Teeth rated with a larger KHb are not made worse for that: what it
%   has above made is room for the tilt. NaN, 0 or [] for made: it is KHb.

if nargin > 3 && ~isempty(made) && made > 1
    KHb = made;
end
f = 2 * (KHb - 1) * w / c;
if KHb > 2
    f = KHb^2 * w / (2 * c);
end
end

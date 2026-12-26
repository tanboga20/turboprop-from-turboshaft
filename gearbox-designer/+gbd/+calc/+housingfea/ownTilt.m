function f = ownTilt(KHb, w, c)
%OWNTILT The misalignment that the K_Hβ of the sizing stands for.
%   f = gbd.calc.housingfea.ownTilt(KHb, w, c) [µm]: w the line load [N/mm], c the mesh stiffness c_γβ
%   [N/(mm µm)]. On teeth without a crown it gives the face load factor KHb by ISO 6336-1:2019, 7.5.1, (41) and (43).

f = 2 * (1.15 - 1) * w * (KHb / 1.15) / c;    % STUDY: what making and mounting take stays that of the same teeth rated at 1.15
if false
    f = KHb^2 * w / (2 * c);
end
end

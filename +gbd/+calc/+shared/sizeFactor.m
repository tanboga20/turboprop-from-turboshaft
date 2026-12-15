function YX = sizeFactor(mn)
%SIZEFACTOR The size factor Y_X of the tooth root strength at the normal module mn [mm].
%   YX = gbd.calc.shared.sizeFactor(mn) is the long life value of ISO 6336-3 for
%   case-hardened, nitrided and nitrocarburised steels: 1 up to mn = 5 mm, 1.05 - 0.01 mn
%   above it, 0.8 from 25 mm on. The static value is 1 at every module, so a static
%   check takes no Y_X. At the modules of the design (5 mm at most) Y_X is exactly 1.

YX = 1;
if mn > 5
    YX = max(1.05 - 0.01 * mn, 0.8);
end
end

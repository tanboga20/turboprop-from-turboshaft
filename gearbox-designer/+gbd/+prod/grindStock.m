function S = grindStock(d, alpha_n, depth_lo)
%GRINDSTOCK The metal to leave on the flanks of a carburized gear for the grinding.
%   S = gbd.prod.grindStock(d, alpha_n, depth_lo): d the reference diameter [mm], alpha_n the
%   normal pressure angle [deg], depth_lo the least case depth after grinding [mm]. Fields of S,
%   all lengths normal to the flank unless it says otherwise [mm]:
%     growth   [lo hi] the diameter grows in the furnace: 0.001 d to 0.0015 d above 101.6 mm
%              (4 in); a smaller gear mostly shrinks a little, [0 0]
%     shift    the metal the middle growth adds to a flank of an external gear and takes from
%              one of an internal gear, unless the teeth are cut that much smaller. A tooth
%              that moves outwards by dr moves its flanks by dr sin(alpha_n)
%     spread   what stays unknown of it: half the width of the growth, on the flank
%     least    the stock that still cleans the flanks: 0.10 mm and the spread, up to the next
%              0.005 mm
%     most     the stock that leaves enough of the hard layer: 0.18 mm, at most a fifth of the
%              case depth before grinding, stock <= 0.2 (depth_lo + stock). From a depth of
%              2 mm on the fifth alone counts
%     take     the stock to leave: 0.15 mm, in steps of 0.01 mm less where most asks for it,
%              never below least. least > most: the layer is too thin for it;
%              gbd.prod.groundCase then asks for a deeper one
%   NaN for what depends on a depth that is not known; take is 0.15 mm then.
%   Sources: growth: US 8353739 B2, whose 12 in gear is cut smaller by a part of its growth.
%   0.10 to 0.15 mm: Gleason, Gear Technology Solutions, p. 69, there for bevel gears.
%   0.18 mm or 20 % of the case depth, whichever is less: Gear and Rack, "Distortion",
%   http://www.gearandrack.com/gear_information/gear_heat_treatment/distortion.html
%   (read 2026-12-22). That least is 0.10 mm and the spread is an assumption of the app: the
%   irregular distortion itself (run-out, helix, ovality) is not computed.

S.growth = [0, 0];
if d > 101.6
    S.growth = [0.001, 0.0015] * d;
end
S.shift = mean(S.growth) / 2 * sind(alpha_n);
S.spread = diff(S.growth) / 4 * sind(alpha_n);
S.least = ceil(200 * (0.10 + S.spread) - 1e-6) / 200;
S.most = depth_lo / 4;                     % s <= 0.2 (depth_lo + s)
if ~(depth_lo + S.most >= 2)
    S.most = min(S.most, 0.18, 'includenan');
end
S.take = max(floor(100 * min(0.15, S.most) + 1e-6) / 100, S.least);
end

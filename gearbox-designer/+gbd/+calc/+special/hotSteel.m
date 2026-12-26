function [r, HRC] = hotSteel(id, HRC_20, T)
%HOTSTEEL How much hardness and strength a hardened steel keeps when it is hot.
%   [r, HRC] = gbd.calc.special.hotSteel(id, HRC_20, T)
%     id       'p53' the gear steel Pyrowear 53, carburized; 'c9310' a carburized gear steel of low
%              alloy as AISI 9310; 'm50' the bearing steel M50; 's52100' the steel of standard
%              bearings
%     HRC_20   its hardness at room temperature [HRC]
%     T        temperatures [°C], an array
%   HRC is the hardness at these temperatures and r the strength that is left, the Vickers
%   hardness over that at room temperature. Both are NaN above the range of the measurements.
%     p53      read off the chart of the maker's data sheet, 61.7 at room temperature, 58.2 at 204,
%              54.4 at 316, 38.3 HRC at 538 °C (Carpenter Technology, Pyrowear 53, April 2025); the
%              curve is moved to HRC_20
%   and for the others HRC = HRC_20 - alpha (T - 21)^beta:
%     c9310    alpha 73e-5, beta 1.7, up to 316 °C: AISI 8620, carburized (NASA TN D-8031, 1975,
%              Table III). No such measurement of AISI 9310 was found. Both are carburizing steels
%              of low alloy tempered at 150 to 180 °C, whose hardness rests on the same iron
%              carbide: that they soften alike is an assumption of the app
%     m50      alpha 1.3e-3, beta 1.4, up to 538 °C (NASA TN D-6632, 1972, p. 5)
%     s52100   alpha 9.2e-4, beta 1.6, up to 260 °C (the same)
%   The reports give the short-term hardness within one point of HRC. That the strength of flank
%   and tooth root falls with the Vickers hardness is an assumption of the app: the hardness is
%   itself a measure of the stress at which the steel flows. What the steel loses for good when it
%   stays above its tempering temperature comes on top and is not calculated.

CHART = [27 93 149 204 260 316 371 427 482 538; 61.7 60.6 59.5 58.2 56.7 54.4 51.1 47.2 42.9 38.3];
switch id
    case 'p53'
        top = CHART(1, end);
        HRC = HRC_20 - CHART(2, 1) + interp1(CHART(1, :), CHART(2, :), max(T, CHART(1, 1)));
    case 'c9310'
        [alpha, beta, top] = deal(73e-5, 1.7, 316);
    case 'm50'
        [alpha, beta, top] = deal(1.3e-3, 1.4, 538);
    case 's52100'
        [alpha, beta, top] = deal(9.2e-4, 1.6, 260);
    otherwise
        error('gbd:special:steel', 'Unknown steel: %s.', char(id));
end
if ~strcmp(id, 'p53')
    HRC = HRC_20 - alpha * max(T - 21, 0).^beta;
end
HRC(T > top) = NaN;
r = gbd.prod.hrcToHv(HRC) / gbd.prod.hrcToHv(HRC_20);
r(HRC >= HRC_20) = 1;
end

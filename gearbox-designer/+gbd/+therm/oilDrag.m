function f = oilDrag(share)
%OILDRAG The drag of the oil in a rolling bearing that gets only a share of its oil.
%   f = gbd.therm.oilDrag(share) is the heat the oil makes in the bearing, over the heat it makes there
%   with all of its oil at the same temperature. share is the flow over the full one, 0 to 1.
%   NASA measured the heat of two bearings at several flows of oil: a ball bearing of 35 mm bore with 91
%   to 1900 cm³/min (TP-2275, 1984, Figure 4, page 6) and a roller bearing of 118 mm bore with 3.8 to
%   10.2 l/min (TP-1599, 1980, Figure 5, page 14). With less oil the bearing gets warmer and its oil
%   thinner: that is Palmgren's viscosity with the power 2/3, which the caller takes into account. What
%   remains goes with the flow to the power 0.15 to 0.25: derived by the app, which takes 0.2. Below the
%   smallest share measured, 91/1900, f stays as it is there.
%   https://ntrs.nasa.gov/citations/19840010586, https://ntrs.nasa.gov/citations/19800007150 (2026-12-24)

LEAST = 0.05;
POWER = 0.2;
f = min(1, max(LEAST, share)).^POWER;
end

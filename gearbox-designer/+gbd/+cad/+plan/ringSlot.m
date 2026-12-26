function s = ringSlot(D, t, gap)
%RINGSLOT The retaining slot in the outer ring of a bearing and the pin that goes into it.
%   s = gbd.cad.plan.ringSlot(D, t)
%   s = gbd.cad.plan.ringSlot(D, t, gap): D [mm] the outer diameter of the ring, t [mm] the wall
%   of the liner round it, gap [mm] the room between the two (gbd.cad.plan.ringGap), 0 without it.
%
%   The slot cuts the edge between the face and the outside of the ring at 45°, height deep on
%   both. A pin along a radius, through the wall of the liner beside the shoulder, reaches into
%   it. PLAY from the face, it finds height - PLAY - pin of depth there, and keeps PLAY to the
%   bottom. The bore of the housing closes its hole, so that it cannot come out. Where the longest
%   pin of a usual length reaches less than REACH into the ring, the next one is ground off to the
%   longest half millimetre that fits.
%   Fields, lengths in mm: width, height, pin (its diameter), at (from the face of the ring to
%   its middle), L (the pin to ISO 8734), from (the length it is ground off from, L where it is
%   not), reach (how far it reaches into the ring at least, L - t - gap), source_tr and source_en:
%   the row of data/cad/ring_slots.csv for this size (the last one beyond the table).

PLAY = 0.3;                                % mm, app assumption
REACH = 0.5;                               % mm, app assumption
LENGTHS = [3 4 5 6 8 10 12 14 16 18 20];   % mm, usual lengths of dowel pins to ISO 8734
if nargin < 3
    gap = 0;
end
T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), ...
    'data', 'cad', 'ring_slots.csv'), {'D_over', 'D_upto', 'width_mm', 'height_mm', 'pin_mm'});
k = find(T.D_over < D & T.D_upto >= D, 1);
if isempty(k)
    k = height(T);
end
d = T.pin_mm(k);
most = t + gap + T.height_mm(k) - d - 2 * PLAY + 1e-9;
L = max(LENGTHS(LENGTHS <= most));
from = L;
if L - t - gap < REACH
    [L, from] = deal(floor(2 * most) / 2, min(LENGTHS(LENGTHS > most)));
end
s = struct('width', T.width_mm(k), 'height', T.height_mm(k), 'pin', d, 'at', PLAY + d / 2, 'L', L, ...
    'from', from, 'reach', L - t - gap, ...
    'source_tr', char(T.source_tr(k)), 'source_en', char(T.source_en(k)));
end

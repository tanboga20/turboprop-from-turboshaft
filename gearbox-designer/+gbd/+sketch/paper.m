function [M, msg] = paper(M, a)
%PAPER The sheet of paper a drawing comes out on, and the rule for the height of its texts.
%   P = gbd.sketch.paper() is the paper of a new drawing. Its fields:
%     size      'A4' to 'A0' (gbd.sketch.paperSize)
%     upright   true for a sheet that stands on its short side (false)
%     scale     mm on the paper for a mm of the drawing: 0.5 is 1:2 (1)
%     frame     with the frame and the title block (true)
%     color     in the colours of the layers instead of black (false)
%     at        the lower left corner of the paper in the drawing [x y]; [] for a paper that
%               is always centred on the drawing
%     title, number, author, material, revision, date      texts of the title block; an
%               empty date is that of the day on which the drawing is put out
%   [M, msg] = gbd.sketch.paper(M, a) is the drawing M with the fields of a changed. msg
%   (gbd.sketch.refusal) says which of them cannot be; M stays as it was then.
%
%   The rule for the texts: every height in a drawing (text, dimension, sign) is the height
%   on the paper. At 1:2 a text of 3.5 mm is therefore drawn 7 mm high beside the part, so
%   that 3.5 mm come out (gbd.sketch.prims). Another scale changes the look of the texts in
%   the drawing and nothing else. The distance of hatch lines follows the same rule.
%   A tolerance frame is as wide as its letters, so its leader goes along with its edge.

if nargin == 0
    M = struct('size', 'A4', 'upright', false, 'scale', 1, 'frame', true, 'color', false, 'at', [], ...
        'title', '', 'number', '', 'author', '', 'material', '', 'revision', '', 'date', '');
    return
end
no = @gbd.sketch.refusal;
msg = no();
P = M.paper;
old = P;
for f = reshape(intersect(fieldnames(a), fieldnames(P), 'stable'), 1, [])
    v = a.(f{1});
    switch f{1}
        case 'size'
            ok = any(strcmp(v, fieldnames(gbd.sketch.paperSize())));
            key = 'paper_size';
        case {'upright', 'frame', 'color'}
            ok = isscalar(v) && (islogical(v) || isnumeric(v)) && isfinite(v);
            v = ok && v ~= 0;
            key = 'number';
        case 'scale'
            ok = isnumeric(v) && isscalar(v) && isreal(v) && v >= 1e-3 && v <= 1e3;
            key = 'paper_scale';
        case 'at'
            v = reshape(double(v), 1, []);
            ok = isempty(v) || (numel(v) == 2 && all(isfinite(v)));
            if isempty(v)
                v = [];
            end
            key = 'number';
        otherwise
            v = strtrim(char(v));
            ok = size(v, 1) <= 1 && numel(v) <= 120 && all(v >= 32);
            if isempty(v)
                v = '';
            end
            key = 'paper_text';
    end
    if ~ok
        msg = no(key);
        return
    end
    P.(f{1}) = v;
end
if ~isempty(P.at) && isequal(P.at, old.at)          % a fixed sheet keeps its middle
    P.at = old.at + (gbd.sketch.paperSize(old) / old.scale - gbd.sketch.paperSize(P) / P.scale) / 2;
end
N = M;
N.paper = P;
if P.scale ~= old.scale
    for k = find(strcmp({M.entities.type}, 'gdt'))
        L = M.entities(k).geom.leader;
        if isempty(L)
            continue
        end
        [b, c] = deal(boxOf(M, k), boxOf(N, k));
        side = 1 + 2 * (abs(L(end, 1) - b(3)) < abs(L(end, 1) - b(1)));
        N.entities(k).geom.leader(end, :) = [c(side), c(2) + (L(end, 2) - b(2)) / (b(4) - b(2)) * (c(4) - c(2))];
    end
end
M = N;
end

function b = boxOf(M, k)
% The box of a tolerance frame without its leader.
e = M.entities(k);
e.geom.leader = zeros(0, 2);
b = gbd.cad.drw.bounds(gbd.sketch.prims(M, e, 'tr'));
end

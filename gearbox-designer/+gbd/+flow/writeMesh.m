function writeMesh(G, file, say)
%WRITEMESH The mesh as a text file that Fluent reads (.msh).
%   gbd.flow.writeMesh(G, file) for the result G of gbd.flow.mesh; writeMesh(G, file, say) calls
%   say(share) with the share done. Sections by the Fluent User's Guide, appendix "Mesh File
%   Format": 2 dimension, 10 nodes, 12 cells, 13 faces, 45 names; whole numbers hexadecimal.
%   Fluent wants the nodes of a face right-handed round the direction towards its first cell (its
%   /mesh/check calls the other way left-handed): the order of G backwards.
%   The two sides of the sector stand in the file as walls; the journal makes them a pair.
if nargin < 3
    say = @(~) [];
end
f = fopen(file, 'w', 'n', 'UTF-8');
if f < 0
    error('gbd:flow:file', 'Cannot write "%s".', file);
end
done = onCleanup(@() fclose(f));
n = size(G.inner, 1);
all_ = n + sum(arrayfun(@(z) size(z.F, 1), G.zones));
fprintf(f, '(0 "one blade of a propeller, m")\n(2 3)\n(10 (0 1 %x 0 3))\n(12 (0 1 %x 0 0))\n(13 (0 1 %x 0 0))\n', ...
    G.nodes, G.cells, all_);
fprintf(f, '(10 (1 1 %x 1 3)(\n', G.nodes);
pieces('%.12g %.12g %.12g\n', G.X);
fprintf(f, '))\n(12 (2 1 %x 1 4))\n(12 (3 %x %x 1 4))\n', G.turning, G.turning + 1, G.cells);
from = 0;
in = sum(G.inner(:, 5:6) > G.turning, 2);           % how many of the two cells stand still
for i = 1:3
    F = G.inner(in == i - 1, [4 3 2 1 5 6]);
    fprintf(f, '(13 (%x %x %x 2 4)(\n', 3 + i, from + 1, from + size(F, 1));
    pieces('%x %x %x %x %x %x\n', F);
    fprintf(f, '))\n');
    from = from + size(F, 1);
end
for i = 1:numel(G.zones)
    F = G.zones(i).F;
    fprintf(f, '(13 (%x %x %x %x 4)(\n', 6 + i, from + 1, from + size(F, 1), G.zones(i).code);
    fprintf(f, '%x %x %x %x %x 0\n', F(:, [4 3 2 1 5])');
    fprintf(f, '))\n');
    from = from + size(F, 1);
end
fprintf(f, '(45 (2 fluid air)())\n(45 (3 fluid outer)())\n');
fprintf(f, '(45 (4 interior inside)())\n(45 (5 interior between)())\n(45 (6 interior outside)())\n');
for i = 1:numel(G.zones)
    fprintf(f, '(45 (%d %s %s)())\n', 6 + i, G.zones(i).kind, G.zones(i).name);
end

    function pieces(form, A)                        % long tables in pieces, for the memory
        for k = 1:50000:size(A, 1)
            fprintf(f, form, A(k:min(k + 49999, end), :)');
            say(k / size(A, 1));
        end
    end
end

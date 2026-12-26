function data = placeTable(at, steps)
%PLACETABLE The table of a product: which part stands where, and in which colour.
%   data = gbd.cad.vbs.placeTable(at): at the instances of a product (gbd.cad.assemblyPlan), data
%   the text of the table beside its script (gbd.cad.vbs.table) with a row for each: its name,
%   the file of its part, the directions of its X, Y and Z axes in the product, its position
%   [mm], its colour (0 to 255) and its opacity (255: solid), nothing where the plan has NaN. The
%   pieces of gbd.cad.fastenerPlan have two columns more, their standard and size.
%   data = gbd.cad.vbs.placeTable(at, S) has a column more for each step of S
%   (gbd.cad.assemblySequence): 'new' for an instance that comes in with the step, 'there' for one
%   that is in place, nothing for one that is not to be seen.

axis = {'X axis', 'Y axis', 'Z axis'};
head = {'instance', 'part'};
for a = axis
    head = [head, strcat(a{1}, {' x', ' y', ' z'})]; %#ok<AGROW>
end
head = [head, {'x [mm]', 'y [mm]', 'z [mm]', 'red', 'green', 'blue', 'opacity'}];
rows = [{at.name}', {at.file}', num2cell([vertcat(at.M), vertcat(at.color), vertcat(at.opacity)])];
rows(cellfun(@(x) isnumeric(x) && isnan(x), rows)) = {''};
if isfield(at, 'standard')
    head = [head, {'standard', 'size'}];
    rows = [rows, {at.standard}', {at.size}'];
end
if nargin > 1
    for s = steps
        seen = repmat({''}, numel(at), 1);
        seen(ismember({at.name}, s.prev)) = {'there'};
        seen(ismember({at.name}, s.moves)) = {'new'};
        rows = [rows, seen]; %#ok<AGROW>
        head{end + 1} = sprintf('step %d', s.k); %#ok<AGROW>
    end
end
data = gbd.cad.vbs.table(head, rows);
end

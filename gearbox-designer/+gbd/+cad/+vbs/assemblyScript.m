function txt = assemblyScript(X)
%ASSEMBLYSCRIPT The CATIA script that puts the parts of a design together.
%   txt = gbd.cad.vbs.assemblyScript(X): X a product of gbd.cad.assemblyPlan (its field
%   normal, exploded or motion), txt the text of <X.file>.vbs, ASCII with CR LF line ends.
%
%   The script stops before it touches CATIA when one of the CATParts is not in the folder
%   CAD. Else it adds every instance from its CATPart, gives it its name and place, sets the
%   constraints on the published references of the parts and updates the product. A
%   constraint CATIA does not take or cannot meet is taken out again and its instance fixed
%   where the plan has it, so the product is always whole; the report says so. The places
%   after the update, what became of each constraint and the parts that run into each other
%   (X.clashes) are read back into GeriOkuma\<file>.csv, the product is saved as CAD\<file>.CATProduct (see catlib.vbs).
%
%   The moving assembly (gbd.cad.motionPlan) gets a mechanism in place of the constraints:
%   its ties, its joints with their commands and the formula of each angle in the time of the
%   simulation, with the tooth counts as a fraction. The places at the times X.check_s are
%   read back from the mechanism, and the clashes looked for at the last of them.

lit = @gbd.cad.vbs.lit;
num = @gbd.cad.vbs.num;
parts = unique({X.instances.file}, 'stable');
line = {gbd.cad.vbs.loadLibrary(sprintf('%s.vbs - %s', X.file, X.name_en))
    sprintf('StartReport %s, %s', lit(X.file), lit(['CAD\' X.file '.CATProduct']))
    sprintf('NeedParts %s', list(cellfun(lit, parts, 'UniformOutput', false)))
    'Connect'
    'On Error Resume Next'};
add('NewProduct', sprintf('NewProduct %s, %s', lit(X.file), lit(X.name_tr)));
for q = X.instances
    add(q.name, sprintf('AddInstance %s, %s, %s', lit(q.file), lit(q.name), ...
        list(arrayfun(num, q.M, 'UniformOutput', false))));
end
look = [vertcat(X.instances.color), vertcat(X.instances.opacity)];
[looks, ~, of] = unique(look, 'rows', 'stable');
add('Colours', '');
for k = 1:size(looks, 1)
    names = cellfun(lit, {X.instances(of == k).name}, 'UniformOutput', false);
    line = [line; {sprintf('PaintInstances %s, %d, %d, %d, %d', list(names), looks(k, :)); 'Check'}]; %#ok<AGROW>
end
for c = X.constraints
    switch c.type
        case 'fix'
            call = sprintf('FixInstance %s, %s', lit(c.name), lit(c.instance));
        case 'coincidence'
            call = sprintf('AxisOnAxis %s, %s, %s, %s', lit(c.name), lit(c.instance), lit(c.a), lit(c.b));
        case 'offset'
            call = sprintf('PlaneFromPlane %s, %s, %s, %s, %s', lit(c.name), lit(c.instance), lit(c.a), ...
                lit(c.b), num(c.value));
    end
    add(c.name, call);
end
if isfield(X, 'joints')
    add('Mechanism', sprintf('NewMechanism %s', lit(X.ground)));
    for c = X.ties
        add(c.name, sprintf('TieInstance %s, %s, %s', lit(c.name), lit(c.instance), lit(c.onto)));
    end
    for c = X.joints
        add(c.name, sprintf('TurnInstance %s, %s, %s, %s, %s, %s', lit(c.name), lit(c.instance), ...
            lit(c.onto), lit(c.axis), num(c.offset), ...
            lit(sprintf('%sdeg * (%d.0) / %d.0', num(360 / X.turn_s), c.turns))));
    end
    add('CheckMotion', sprintf('CheckMotion %s', list(arrayfun(num, X.check_s, 'UniformOutput', false))));
else
    add('Update', 'SettleConstraints');
    if X.clashes
        add('Clashes', 'MeasureClashes');
    end
end
add('ListInstances', 'ListInstances');
add('Save', 'SaveProduct');
txt = strrep(strjoin([line; {''; 'EndReport'; ''}], newline), newline, sprintf('\r\n'));

    function add(step, call)
        line = [line; {''; ['BeginStep ' lit(step)]}];
        if ~isempty(call)
            line = [line; {call; 'Check'}];
        end
    end
end

function s = list(items)
% An Array of the expressions, broken into lines of 6.
s = '';
for k = 1:numel(items)
    s = [s items{k}]; %#ok<AGROW>
    if k < numel(items)
        s = [s ', ']; %#ok<AGROW>
        if mod(k, 6) == 0
            s = [s '_' newline '    ']; %#ok<AGROW>
        end
    end
end
s = ['Array(' s ')'];
end

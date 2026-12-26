function [txt, data] = assemblyScript(X)
%ASSEMBLYSCRIPT The CATIA script that puts the parts of a design together, and its table.
%   [txt, data] = gbd.cad.vbs.assemblyScript(X): X a product of gbd.cad.assemblyPlan (its field
%   normal, exploded or motion), txt the text of <X.file>.wsf (gbd.cad.vbs.scriptFile), data that
%   of <X.file>.csv, the places and colours of the instances (gbd.cad.vbs.placeTable).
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
line = {''; ''' The report of this run. A product that is already there is left as it is.'
    sprintf('StartReport %s, %s', lit(X.file), lit(['CAD\' X.file '.CATProduct']))
    ''; ''' Every part of the table must have been built before.'
    'NeedParts PartsListed'
    'Connect'
    'On Error Resume Next'};
add('A new, empty product', 'NewProduct', sprintf('NewProduct %s, %s', lit(X.file), lit(X.name_tr)));
add('Every instance of the table, from its part, at its place', 'Instances', 'AddListed');
add('The colours of the table; the parts keep theirs', 'Colours', 'PaintListed');
for c = X.constraints
    switch c.type
        case 'fix'
            add([c.instance ' stays where it is'], c.name, sprintf('FixInstance %s, %s', lit(c.name), lit(c.instance)));
        case 'coincidence'
            add(sprintf('The axis of %s on that of %s', c.instance, owner(c.b)), c.name, ...
                sprintf('AxisOnAxis %s, %s, %s, %s', lit(c.name), lit(c.instance), lit(c.a), lit(c.b)));
        case 'offset'
            add(sprintf('The end face of %s, %s mm from that of %s', c.instance, sprintf('%.6g', c.value), owner(c.b)), ...
                c.name, sprintf('PlaneFromPlane %s, %s, %s, %s, %s', lit(c.name), lit(c.instance), lit(c.a), ...
                lit(c.b), num(c.value)));
    end
end
if isfield(X, 'joints')
    add('A mechanism; this instance stands still in it', 'Mechanism', sprintf('NewMechanism %s', lit(X.ground)));
    for c = X.ties
        add(sprintf('%s moves with %s', c.instance, c.onto), c.name, ...
            sprintf('TieInstance %s, %s, %s', lit(c.name), lit(c.instance), lit(c.onto)));
    end
    for c = X.joints
        add(sprintf('%s turns in %s, at the speed the numbers of teeth give (degrees per second)', c.instance, c.onto), ...
            c.name, sprintf('TurnInstance %s, %s, %s, %s, %s, %s', lit(c.name), lit(c.instance), ...
            lit(c.onto), lit(c.axis), num(c.offset), ...
            lit(sprintf('%sdeg * (%d.0) / %d.0', num(360 / X.turn_s), c.turns))));
    end
    add('The places of the parts at these times [s] of the motion, read back', 'CheckMotion', ...
        sprintf('CheckMotion Array(%s)', strjoin(arrayfun(num, X.check_s, 'UniformOutput', false), ', ')));
else
    add('The constraints carried out; one that CATIA cannot meet is taken out again', 'Update', 'SettleConstraints');
    if X.clashes
        add('The parts that run into each other', 'Clashes', 'MeasureClashes');
    end
end
add('The places CATIA has for the instances', 'ListInstances', 'ListInstances');
add('The product saved in the folder CAD', 'Save', 'SaveProduct');
txt = gbd.cad.vbs.scriptFile([X.file '.wsf'], sprintf('builds %s, %s. The places stand in %s.csv', ...
    X.file, X.name_en, X.file), [line; {''; 'EndReport'}]);
data = gbd.cad.vbs.placeTable(X.instances);

    function add(about, name, call)
        line = [line; gbd.cad.vbs.step(about, name, call)];
    end
end

function s = owner(ref)
% The instance of a reference '<instance>/<reference>'.
s = strtok(ref, '/');
end

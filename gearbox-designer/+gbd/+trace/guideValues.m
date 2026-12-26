function V = guideValues(inputs, outputs)
%GUIDEVALUES The values of the rows of a trace entry, by name, for the relations of its guide.
%   V = gbd.trace.guideValues(inputs, outputs)
%
%   inputs and outputs are the tables of a trace entry (gbd.trace.inTable,
%   gbd.trace.outTable) or the cells they are built from (nx4: name, value, unit, source;
%   nx3: name, value, unit). V is a containers.Map from the name of each row with a
%   numeric or logical value to a struct with the fields x (the value, double) and u (its
%   unit). A name that both tables hold keeps the output's value. gbd.trace.guideCalc
%   reads the operands of a relation from V and adds the quantities it computes to it (V
%   is a handle), so a later relation may use them.

V = containers.Map('KeyType', 'char', 'ValueType', 'any');
for t = {inputs, outputs}
    rows = t{1};
    if istable(rows)
        rows = [rows.name, rows.value, rows.unit];
    end
    for r = 1:size(rows, 1)
        x = rows{r, 2};
        if (isnumeric(x) || islogical(x)) && ~isempty(x)
            V(char(rows{r, 1})) = struct('x', double(x), 'u', char(rows{r, 3}));
        end
    end
end
end

function N = network()
%NETWORK An empty thermal network.
%   N = gbd.therm.network()
%
%   A network is a set of nodes, each with one temperature, joined by links that conduct heat
%   and by oil streams that carry it. gbd.therm.addNode, addLink and addStream fill it,
%   gbd.therm.solve gives its steady temperatures and gbd.therm.march those over time. The
%   method is that of Changenet, Ville and Velex, Gear Technology, January/February 2016.
%   Temperatures in °C, heats in W. Fields:
%     id       names of the nodes, a cellstr column
%     C        heat capacity of each node [J/K], 0 for a node that stores nothing
%     Q        heat made in each node [W]
%     T        temperature of a node that is held at it [°C], NaN for one to be found
%     link     from, to (numbers of nodes), G [W/K], kind and coef (cellstr columns)
%     stream   from, to, part (numbers of nodes, part 0 for none), mcp [W/K], hA [W/K],
%              share [-] and id (cellstr column)

N = struct('id', {cell(0, 1)}, 'C', zeros(0, 1), 'Q', zeros(0, 1), 'T', zeros(0, 1), ...
    'link', struct('from', zeros(0, 1), 'to', zeros(0, 1), 'G', zeros(0, 1), ...
        'kind', {cell(0, 1)}, 'coef', {cell(0, 1)}), ...
    'stream', struct('id', {cell(0, 1)}, 'from', zeros(0, 1), 'to', zeros(0, 1), 'part', zeros(0, 1), ...
        'mcp', zeros(0, 1), 'hA', zeros(0, 1), 'share', zeros(0, 1)));
end

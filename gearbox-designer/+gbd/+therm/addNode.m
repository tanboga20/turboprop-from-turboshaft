function N = addNode(N, id, C_JK, Q_W, T_C)
%ADDNODE A node of a thermal network.
%   N = gbd.therm.addNode(N, id, C_JK, Q_W)       a node whose temperature is to be found
%   N = gbd.therm.addNode(N, id, [], [], T_C)     a node held at T_C [°C]
%   C_JK is its heat capacity m c_p [J/K] ([] or 0: it stores nothing) and Q_W the heat made
%   in it [W] ([]: none).
%   Errors: gbd:therm:node for a name that is taken, or for a number that is not finite or a
%   capacity below zero.

id = char(id);
if any(strcmp(N.id, id))
    error('gbd:therm:node', 'The thermal network already has a node %s.', id);
end
if nargin < 5 || isempty(T_C)
    T_C = NaN;
elseif ~isfinite(T_C)
    error('gbd:therm:node', 'The temperature of the node %s is not a finite number.', id);
end
if nargin < 4 || isempty(Q_W)
    Q_W = 0;
end
if nargin < 3 || isempty(C_JK)
    C_JK = 0;
end
if ~(isfinite(C_JK) && C_JK >= 0 && isfinite(Q_W))
    error('gbd:therm:node', 'The node %s needs a heat capacity of zero or more and a finite heat.', id);
end
N.id{end + 1, 1} = id;
N.C(end + 1, 1) = C_JK;
N.Q(end + 1, 1) = Q_W;
N.T(end + 1, 1) = T_C;
end

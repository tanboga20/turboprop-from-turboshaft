function [D, stock] = groundCase(q, d, alpha_n)
%GROUNDCASE The hard layer of a carburized gear together with the stock its flanks are ground by.
%   [D, stock] = gbd.prod.groundCase(q, d, alpha_n): q the input of gbd.prod.caseDesign (its
%   stock is not used), d the reference diameter [mm] and alpha_n the normal pressure angle
%   [deg]. D is the layer of gbd.prod.caseDesign with the stock [mm] of gbd.prod.grindStock.
%
%   The furnace has to give the finished depth plus the stock, and the grinding may take at most
%   a fifth of it. The stock follows from the finished depth. Where the distortion needs more
%   than that fifth, the finished depth is raised, as far as the module and the tooth tip allow.
%   Where they do not allow enough, the stock stays at the fifth, below what the distortion
%   needs, and gbd.prod.heat reports it with what to change.

q.stock = 0;
D = gbd.prod.caseDesign(q);
stock = gbd.prod.grindStock(d, alpha_n, D.depth_lo).take;
q.stock = stock;
D = gbd.prod.caseDesign(q);
S = gbd.prod.grindStock(d, alpha_n, D.depth_lo);
if S.least > S.most + 0.005 + 1e-9         % the layer cannot be made deep enough
    stock = floor(200 * S.most + 1e-6) / 200;
    q.stock = stock;
    D = gbd.prod.caseDesign(q);
end
end

function res = engineOf(ctx)
%ENGINEOF What the accessory pages know of the design: its result, else its inputs.
%   res = gbd.agb.engineOf(ctx) for the context of a page is the design result shown, or,
%   before one, a struct with ok false and params, the values of the inputs entered so far
%   (their engine and speeds are what gbd.agb.list reads). [] when there is neither.

res = designResult(ctx);
if ~isempty(res) && isfield(res, 'params') && ~isempty(fieldnames(res.params))
    return
end
c = metaclass(ctx);                         % the window hides this method, so ismethod says no
if any(strcmp({c.MethodList.Name}, 'inputModel'))
    M = inputModel(ctx);
    res = struct('ok', false, 'params', M.Reg.toStruct());
end
end

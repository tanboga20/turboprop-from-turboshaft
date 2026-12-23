function [res, L] = libraryRuns(engine)
%LIBRARYRUNS The designs of a library engine whose finite element results come with the app.
%   [res, L] = gbd.fea.libraryRuns(engine) calculates the example of that engine
%   (gbd.lib.applyExample) as "Örnek yükle" gives it, once for its own requirement on the
%   shafts and once with every layout allowed, so that the page can show each layout that
%   gives a gearbox for the engine. res is the second result (gbd.run), L its layouts
%   (gbd.fea.layoutsOf) with two fields more
%     chosen     true for the layout the search chooses for the example itself
%     compared   true for a layout that gives a design but does not meet the example's own
%                requirement on the shafts; the reasons then say which requirement
%   The two searches take one to two minutes.

[own, res] = deal(run(engine, false), run(engine, true));
L = gbd.fea.layoutsOf(res);
first = {own.candidates.code};
for k = 1:numel(L)
    L(k).chosen = own.ok && strcmp(L(k).arch, own.arch);
    c = own.candidates(strcmp(first, L(k).arch));
    L(k).compared = L(k).ok && ~isempty(c) && strcmp(c.status, 'screened');
    if L(k).compared
        L(k).reason_tr = c.reason_tr;
        L(k).reason_en = c.reason_en;
    end
end
end

function res = run(engine, every)
reg = gbd.params.Registry(gbd.params.definitions());
gbd.lib.applyExample(reg, engine);
if every
    reg.set('architecture', 'auto');
    reg.set('axis_layout', 'any');
    reg.set('prop_rotation', 'any');
end
res = gbd.run(reg);
end

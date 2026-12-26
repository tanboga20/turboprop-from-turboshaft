function [res, L] = libraryRuns(engine)
%LIBRARYRUNS The designs of a library engine whose finite element results come with the app.
%   [res, L] = gbd.fea.libraryRuns(engine) calculates the example of that engine
%   (gbd.lib.applyExample) as "Örnek yükle" and "Hesapla" give it (gbd.size.run): the gearbox the
%   app shows, its shafts, bearings and oil settled for its temperatures. Its other layouts are
%   those the search found, as the finite element page opens them for that result. A second
%   search with every layout allowed adds those that do not meet the example's own requirement on
%   the shafts, so that the page can show each layout that gives a gearbox for the engine.
%   res is that result with every layout in its candidates; without a gearbox for the example
%   itself it is the one of the second search, settled too. L are its layouts
%   (gbd.fea.layoutsOf) with two fields more
%     chosen     true for the layout the search chooses for the example itself
%     compared   true for a layout that gives a design but does not meet the example's own
%                requirement on the shafts; the reasons then say which requirement
%   It takes about two minutes.

own = gbd.size.run(example(engine, false));
if own.ok
    res = own;
    every = gbd.run(example(engine, true));
    for k = find(~strcmp({own.candidates.status}, 'ranked'))
        c = every.candidates(strcmp({every.candidates.code}, own.candidates(k).code));
        if ~isempty(c) && ismember(c.status, {'ranked', 'failed'})     % tried: its design, or why it has none
            res.candidates(k) = c;
        end
    end
else
    res = gbd.size.run(example(engine, true));
end
L = gbd.fea.layoutsOf(res);
for k = 1:numel(L)
    L(k).chosen = own.ok && strcmp(L(k).arch, own.arch);
    c = own.candidates(strcmp({own.candidates.code}, L(k).arch));
    L(k).compared = L(k).ok && ~isempty(c) && strcmp(c.status, 'screened');
    if L(k).compared
        L(k).reason_tr = c.reason_tr;
        L(k).reason_en = c.reason_en;
    end
end
end

function reg = example(engine, every)
% The inputs of the example, with every layout allowed or with its own requirement.
reg = gbd.params.Registry(gbd.params.definitions());
gbd.lib.applyExample(reg, engine);
if every
    reg.set('architecture', 'auto');
    reg.set('axis_layout', 'any');
    reg.set('prop_rotation', 'any');
end
end

function [tr, en] = costLabel(L, opts)
%COSTLABEL Where the prices of cost lines come from, in both languages.
%   [tr, en] = gbd.prod.costLabel(L, opts) for the lines L of a part or of all parts of a plan
%   and the options of gbd.prod.cost:
%     general model
%     general model + user            a price of the user counts before a fee of the model
%     shop table
%     shop table (2 items from the general model)      rows copied from it, each item once

opts = costOptions(opts);
items = unique({L.item});
origin = cell(size(items));
for k = 1:numel(items)
    [~, ~, origin{k}] = priceOf(items{k}, {'', ''}, opts);
end
n = nnz(strcmp(origin, 'general'));
if strcmp(opts.rate_mode, 'shop')
    t = gbd.calc.shared.say('cost_label_shop');
    if n > 0
        t = gbd.calc.shared.say('cost_label_shop_general', n);
    end
elseif any(strcmp(origin, 'user'))
    t = gbd.calc.shared.say('cost_label_general_user');
else
    t = gbd.calc.shared.say('cost_label_general');
end
[tr, en] = t{:};
end

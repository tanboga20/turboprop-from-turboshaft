function [price, from, origin] = priceOf(item, name, opts)
%PRICEOF The price of an item and where it comes from.
%   [price, from, origin] = priceOf(item, name, opts): opts of costOptions, name {tr, en}.
%     price    NaN when it is missing
%     from     its source {tr, en}; for a missing one what is missing and where to enter it
%     origin   'general' (the general model, or its row copied into the shop's list), 'user' or
%              'missing'
%   A row of the price list with the price and the source of the general model is a copy of it.
%   Without a finite price, 0 or above, a row counts as empty.

say = @gbd.calc.shared.say;
T = gbd.prod.data('rates');
g = table2struct(T(T.item == item, :));
own = opts.rates(string(opts.rates.item) == item, :);
own = own(isfinite(own.price) & own.price >= 0, :);
shop = strcmp(opts.rate_mode, 'shop');
[price, origin] = deal(NaN, 'missing');

if ~isempty(own)
    source = string(own.source(1));
    copied = ~isempty(g) && isequal(own.price(1), g.price) && any(source == [g.source_tr, g.source_en]);
    if ~copied
        [price, origin] = deal(own.price(1), 'user');
        from = say('cost_source_user');
        if ~ismissing(source) && source ~= "" && (isempty(g) || ~any(source == [g.source_tr, g.source_en]))
            from = say('cost_source_user_text', char(source));
        end
        return
    end
end
known = ~isempty(g) && ~isnan(g.price) && (~shop || ~isempty(own));
if known && strcmp(opts.currency, 'TRY')
    [price, origin] = deal(g.price, 'general');
    from = {char(g.source_tr), char(g.source_en)};
elseif known
    from = say('cost_missing_currency', opts.currency, name);
elseif shop
    from = say('cost_missing_shop', name);
elseif ~isempty(g)
    from = say('cost_missing_price', {char(g.source_tr), char(g.source_en)}, name);
else
    from = say('cost_missing_price', say('cost_missing_public'), name);
end
end

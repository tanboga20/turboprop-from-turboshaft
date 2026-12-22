function A = duties(acc, in)
%DUTIES What the accessories in the train ask of it, with their quills and pads.
%   A = gbd.agb.duties(acc, in) for the accessories acc of gbd.agb.list and the inputs of the
%   design in (gbd.arch.baseInputs) is a 1xK struct array of the active ones:
%     k, id, kind, name_tr, name_en, vital   the element of acc and its names
%     starter     true for a starter: it drives the train while the engine starts, and loads
%                 it only then
%     n, n_lo, n_hi   the speed aimed at, the middle of the window, and the window [rpm]
%     T           torque the train is rated at [N·m] at the speed n: the continuous one, or
%                 T_over/1.5 where that is more. The second load case (1.5 times T without
%                 end) then covers the short overload too
%     P           power [W] where the torque follows from it (T = P/omega), else NaN
%     q           its quill with the shear neck (gbd.agb.quill)
%     T_train     static torque the train has to hold when the accessory jams [N·m]
%     pad         its standard pad (gbd.agb.pads), [] when no pad is known and none fits
%     pad_assumed true when nobody named the pad and the smallest that carries it was taken
%     D_pad       diameter of the pad [mm]; the pad with the largest flange of the same bolt
%                 circle stands for one whose size is not published
%     D, L        envelope of the accessory [mm]: D_pad and NaN where they are not known;
%     D_known     whether D is known
%     side, rotation, m   as in acc
%     M_over      its overhung moment at 1 g [N·m], else the limit of the pad
%     d_min       least outer diameter of its shaft [mm]: the hub of the quill's spline
%   A static torque that nobody gave is five times the rated one, twice for a starter
%   (MS3325 and MS3326, note 2).

PADS = gbd.agb.pads();
A = struct('k', {}, 'id', {}, 'kind', {}, 'name_tr', {}, 'name_en', {}, 'vital', {}, 'starter', {}, 'n', {}, ...
    'n_lo', {}, 'n_hi', {}, 'T', {}, 'P', {}, 'q', {}, 'T_train', {}, 'pad', {}, 'pad_assumed', {}, ...
    'D_pad', {}, 'D', {}, 'L', {}, 'D_known', {}, 'side', {}, 'rotation', {}, 'M_over', {}, 'm', {}, 'd_min', {});
for k = find([acc.active])
    a = acc(k);
    starter = any(strcmp(a.kind, {'starter', 'starter_generator'}));
    T = max(a.T, a.T_over / 1.5);           % max leaves out a NaN
    Ts = a.T_static;
    if isnan(Ts) && starter
        Ts = 2 * a.T;
    end
    id = a.pad;
    if isempty(id)
        id = smallestPad(PADS, a);
    end
    pad = [];
    if ~isempty(id)
        pad = gbd.agb.pads(id);
    end
    q = gbd.agb.quill(gbd.agb.neck(T, Ts), pad);
    if isnan(a.M_over) && ~isempty(pad)
        a.M_over = pad.M_over_Nm;           % nobody gave it: the most the pad may carry
    end
    D_pad = padSize(pad, PADS, a.D);
    D = a.D;
    if isnan(D)
        D = D_pad;
    end
    d_min = q.d_hub;
    if isnan(d_min)
        d_min = q.d_body + 5;               % the spline is not known: the bar and a wall
    end
    A(end + 1) = struct('k', k, 'id', a.id, 'kind', a.kind, 'name_tr', a.name_tr, 'name_en', a.name_en, ...
        'vital', a.vital, 'starter', starter, 'n', (a.n_lo + a.n_hi) / 2, 'n_lo', a.n_lo, 'n_hi', a.n_hi, ...
        'T', T, 'P', a.P, 'q', q, 'T_train', q.neck.T_train, 'pad', pad, 'pad_assumed', isempty(a.pad), ...
        'D_pad', D_pad, 'D', D, 'L', a.L, 'D_known', ~isnan(a.D), 'side', a.side, ...
        'rotation', a.rotation, 'M_over', a.M_over, 'm', a.m, 'd_min', d_min); %#ok<AGROW>
end
end

function D = padSize(pad, PADS, D_acc)
% The diameter of a pad [mm]; without any pad that of the accessory, else 80 mm.
D = min([D_acc, 80]);
if ~isempty(pad)
    D = pad.outline_mm;
    if isnan(D)
        D = max(PADS.outline_mm(PADS.bolt_circle_mm == pad.bolt_circle_mm));
    end
    if isempty(D) || isnan(D)
        D = 1.2 * max(pad.bolt_circle_mm, 60);
    end
end
end

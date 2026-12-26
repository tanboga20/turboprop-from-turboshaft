function A = duties(acc, in)
%DUTIES What the accessories in the train ask of it, with their quills and pads.
%   A = gbd.agb.duties(acc, in) for the accessories acc of gbd.agb.list and the inputs of the
%   design in (gbd.arch.baseInputs) is a 1xK struct array of the active ones:
%     k, id, kind, name_tr, name_en, vital   the element of acc and its names
%     starter     true for a starter: it drives the train while the engine starts, and loads
%                 it only then
%     starts      true for a starter and for a starter-generator: it drives the train while the
%                 engine starts. A starter-generator loads it afterwards too, as a generator
%     n, n_lo, n_hi   the speed aimed at, the middle of the window, and the window [rpm]
%     T           torque the train is rated at [N·m] at the speed n: the continuous one, or
%                 T_over/1.5 where that is more. The second load case (1.5 times T without
%                 end) then covers the short overload too
%     P           power [W] where the torque follows from it (T = P/omega), else NaN
%     T_max       the largest torque of the accessory in service [N·m]: T_over where it is known
%                 and more than the continuous torque. The neck is made for it
%     q           its quill with the shear neck (gbd.agb.quill), with its shape: rows, cut and V
%                 [mm3] of gbd.agb.quillShape
%     T_train     static torque the train has to hold when the accessory jams [N·m]
%     pad         its standard pad (gbd.agb.pads), [] when no pad is known and none fits
%     pad_assumed true when nobody named the pad and the smallest that carries it was taken
%     D_pad       diameter of the pad [mm]; the pad with the largest flange of the same bolt
%                 circle stands for one whose size is not published
%     D, L        envelope of the accessory [mm]: D_pad and NaN where they are not known;
%     D_known     whether D is known
%     side, rotation, m   as in acc
%     M_over      its overhung moment at 1 g [N·m], else the limit of the pad
%     face        the face of its pad, or of one that stands in for it (gbd.agb.padFace)
%     d_min       least outer diameter of its shaft [mm]: the hub of the quill's spline, and at
%                 a pad after MS3335(AS) the mouth of the bore that standard asks for
%   A static torque that nobody gave is five times the rated one, for a starter twice the
%   largest one (MS3325 and MS3326, note 2). A starter-generator is held to the first rule: it
%   runs with the engine, and can jam while it runs.

PADS = gbd.agb.pads();
A = struct('k', {}, 'id', {}, 'kind', {}, 'name_tr', {}, 'name_en', {}, 'vital', {}, 'starter', {}, 'starts', {}, 'n', {}, ...
    'n_lo', {}, 'n_hi', {}, 'T', {}, 'T_max', {}, 'P', {}, 'q', {}, 'T_train', {}, 'pad', {}, 'pad_assumed', {}, ...
    'D_pad', {}, 'D', {}, 'L', {}, 'D_known', {}, 'side', {}, 'rotation', {}, 'M_over', {}, 'm', {}, 'd_min', {}, 'face', {});
for k = find([acc.active])
    a = acc(k);
    starter = strcmp(a.kind, 'starter');
    T = max(a.T, a.T_over / 1.5);           % max leaves out a NaN
    T_max = max(a.T, a.T_over);
    Ts = a.T_static;
    if isnan(Ts)
        Ts = 5 * T;
        if starter
            Ts = 2 * T_max;
        end
    end
    id = a.pad;
    if isempty(id)
        id = smallestPad(PADS, a);
    end
    pad = [];
    if ~isempty(id)
        pad = gbd.agb.pads(id);
    end
    q = gbd.agb.quill(gbd.agb.neck(T_max, Ts, [], T), pad);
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
    face = gbd.agb.padFace(struct('pad', pad, 'T', T, 'n', (a.n_lo + a.n_hi) / 2));
    d_min = max(d_min, face.d_end);
    [q.rows, q.cut, q.V] = gbd.agb.quillShape(q, face);
    A(end + 1) = struct('k', k, 'id', a.id, 'kind', a.kind, 'name_tr', a.name_tr, 'name_en', a.name_en, ...
        'vital', a.vital, 'starter', starter, 'starts', starter || strcmp(a.kind, 'starter_generator'), 'n', (a.n_lo + a.n_hi) / 2, 'n_lo', a.n_lo, 'n_hi', a.n_hi, ...
        'T', T, 'T_max', T_max, 'P', a.P, 'q', q, 'T_train', q.neck.T_train, 'pad', pad, 'pad_assumed', isempty(a.pad), ...
        'D_pad', D_pad, 'D', D, 'L', a.L, 'D_known', ~isnan(a.D), 'side', a.side, ...
        'rotation', a.rotation, 'M_over', a.M_over, 'm', a.m, 'd_min', d_min, 'face', face); %#ok<AGROW>
end
end

function D = padSize(pad, PADS, D_acc)
% The diameter of a pad [mm]; without any pad that of the accessory, else 80 mm.
D = D_acc;
if isnan(D)
    D = 80;
end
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

function S = seals(B)
%SEALS The kind of seal at every shaft that leaves the accessory gearbox.
%   S = gbd.agb.seals(B) for the result B of gbd.agb.run (duties, W, takeoff) is a struct array,
%   the shafts at the pads first, then the shaft of the reducer where it runs through the box:
%     id               the id of the accessory, or 'drive'
%     name_tr, name_en
%     d, v             diameter [mm] and speed [m/s] of the shaft under the seal
%     kind             'lip'   a rubber lip seal, up to the rule seal_speed (SKF, HMS5 and HMSA10,
%                              p. 2; Lynwander, Gear Drive Systems, ch. 4, p. 204, names 18.3 m/s,
%                              NASA CR-120997 20.3 m/s: the lowest of the three counts)
%                      'face'  a carbon face seal, up to the rule seal_face_speed (NASA CR-120997,
%                              summary; Lynwander, pp. 204 and 211: the seal for high speeds)
%                      'none'  faster than both
%     limit            the speed this kind stands [m/s]
%   The app chooses the kind and does not size the seal.

r = gbd.agb.rules();
S = struct('id', {}, 'name_tr', {}, 'name_en', {}, 'd', {}, 'v', {}, 'kind', {}, 'limit', {});
for k = 1:numel(B.duties)
    a = B.duties(k);
    s = B.W.shafts(find([B.W.shafts.acc] == k, 1));
    one(a.id, a.name_tr, a.name_en, s.d, a.n);
end
t = B.takeoff;
if ~strcmp(t.drive, 'own')
    name = gbd.calc.shared.say(['agb_t_' t.id]);
    one('drive', name{:}, t.d_o, t.n);
end

    function one(id, tr, en, d, n)
        v = pi * d * n / 60000;
        kind = 'none';
        limit = r.seal_face_speed;
        if v <= r.seal_speed
            [kind, limit] = deal('lip', r.seal_speed);
        elseif v <= r.seal_face_speed
            kind = 'face';
        end
        S(end + 1) = struct('id', id, 'name_tr', tr, 'name_en', en, 'd', d, 'v', v, 'kind', kind, 'limit', limit);
    end
end

# encoding: utf-8
"""tablo.py - puts the results of the app beside those of ANSYS, started by the two .bat files.

It reads veri/uygulama.csv (the app) and sonuc/mapdl.csv or sonuc/workbench.csv (ANSYS) and writes
sonuc/karsilastirma_mapdl.txt or sonuc/karsilastirma_workbench.txt. The two files have the same rows:
the kind of the number, the load set, the seat or the zone, then up to six numbers.
"""
import csv
import math
import os
import sys

WORDS = {
    'tr': {
        'title': 'Gövde: uygulamanın sonuçları ve ANSYS',
        'mapdl': 'ANSYS %s, uygulamanın kendi ağı: %s düğüm, %s eleman.',
        'workbench': 'ANSYS %s, %s: %s düğüm, %s eleman.',
        'geometry': ['uygulamanın ağı', "CATIA'dan gelen geometri"],
        'load': 'YÜK DURUMU %d: %s',
        'largest': 'En büyük yer değiştirme [mm]',
        'seats': 'Yuvaların yer değiştirmesi ve eğilmesi',
        'stress': 'En yüksek gerilme (von Mises) [MPa]',
        'reaction': 'Motora bağlanan kenarın tepkisi',
        'app': 'uygulama', 'ansys': 'ANSYS', 'diff': 'fark %', 'allowed': 'izin verilen', 'used': 'kullanılan %',
        'move': 'yer değiştirme [µm]', 'tilt': 'eğilme [mrad]',
        'force': 'kuvvet', 'moment': 'moment',
        'notes': ['Fark, ANSYS sonucunun uygulamanın sonucundan yüzde kaç büyük olduğunu gösterir.',
                  'Sütunundaki en büyük değerin yüzde 2\'sinden küçük değerler için fark yazılmaz (-).',
                  'Gerilme, keskin iç köşelerden uzakta okunur. Köşenin dibinde ağ inceldikçe gerilme durmadan büyür.',
                  'İzin verilen gerilmede dökümün katsayısı, duvarın ince çıkması ve kopma için 1,5 katı yük vardır.'],
        'route': {
            'mapdl': ['Ağ ve yükler uygulamanınkiyle aynıdır, bu yüzden yer değiştirmeler de aynı çıkar.',
                      'Gerilmede küçük bir fark kalır. Bir düğümde birçok elemanın gerilmesi buluşur ve ortalaması alınır.',
                      'ANSYS düz ortalama alır, uygulama büyük elemana daha çok ağırlık verir.'],
            'workbench': ['Bir yuvanın yükü burada yuvanın bütün çevresine yayılır.',
                          'Uygulama makaralı rulmanın yükünü yuvanın bastırılan yarısına verir. Farkın bir bölümü bundan gelir.',
                          'Bu en çok burnun ucundaki halkada görülür. Halka için uygulamanın değerini esas al.']},
        'end': 'Tablo hazır: ', 'worst': 'Limit yükte en büyük fark: yer değiştirme %s, gerilme %s.',
    },
    'en': {
        'title': 'Housing: the results of the app and of ANSYS',
        'mapdl': 'ANSYS %s, the mesh of the app itself: %s nodes, %s elements.',
        'workbench': 'ANSYS %s, %s: %s nodes, %s elements.',
        'geometry': ['the mesh of the app', 'the geometry from CATIA'],
        'load': 'LOAD SET %d: %s',
        'largest': 'Largest displacement [mm]',
        'seats': 'Displacement and tilt of the seats',
        'stress': 'Highest stress (von Mises) [MPa]',
        'reaction': 'Reaction of the rim at the engine',
        'app': 'app', 'ansys': 'ANSYS', 'diff': 'diff. %', 'allowed': 'allowed', 'used': 'used %',
        'move': 'displacement [µm]', 'tilt': 'tilt [mrad]',
        'force': 'force', 'moment': 'moment',
        'notes': ['The difference tells by how many per cent the result of ANSYS is larger than that of the app.',
                  'A value below 2 per cent of the largest in its column gets no difference (-).',
                  'The stress is read away from sharp inner corners. Right in a corner it keeps growing with a finer mesh.',
                  'The allowed stress holds the casting factor, a wall cast too thin and 1.5 times the load for rupture.'],
        'route': {
            'mapdl': ['Mesh and loads are those of the app, so the displacements are the same too.',
                      'A small difference of the stress stays. The stresses of many elements meet at a node and are averaged.',
                      'ANSYS takes the plain average, the app gives a large element more weight.'],
            'workbench': ['The load of a seat is spread here round the whole seat.',
                          'The app puts the load of a roller bearing on the pressed half of its seat. A part of the difference comes from this.',
                          'It shows most in the ring at the end of the nose. Go by the value of the app there.']},
        'end': 'The table is ready: ', 'worst': 'Largest difference at the limit load: displacement %s, stress %s.',
    }}

HOME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def read(*path):
    """Rows of a file as {(kind, load, item): [numbers]}, and the names in the last column."""
    rows, names = {}, {}
    with open(os.path.join(HOME, *path), encoding='utf-8-sig', newline='') as file:
        for row in csv.DictReader(file):
            key = (row['kind'], int(row['load']), int(row['item']))
            rows[key] = [float(row[c]) for c in '123456' if row.get(c)]
            names[key] = row.get('name') or ''
    return rows, names


def main(route):
    with open(os.path.join(HOME, 'veri', 'dil.txt')) as file:
        language = file.read().strip()
    words = WORDS['tr' if language == 'tr' else 'en']
    app, names = read('veri', 'uygulama.csv')
    ansys, _ = read('sonuc', route + '.csv')

    def number(value, digits):
        text = '%.*f' % (digits, value)
        return text.replace('.', ',') if language == 'tr' else text

    def count(value):
        return '{:,}'.format(int(value)).replace(',', '.' if language == 'tr' else ',')

    def difference(mine, theirs, largest):
        if abs(mine) < 0.02 * largest or mine == 0:
            return '-'
        value = 100 * (theirs / mine - 1)
        return ('+' if value > 0.005 else '') + number(value, 2 if abs(value) < 10 else 0).replace('-0,00', '0,00').replace('-0.00', '0.00')

    lines = []
    model = ansys['model', 0, 0]
    version = '20%d R%d' % divmod(round(10 * model[0]), 10)
    if route == 'mapdl':
        about = words['mapdl'] % (version, count(model[1]), count(model[2]))
    else:
        about = words['workbench'] % (version, words['geometry'][int(model[3])], count(model[1]), count(model[2]))
    lines += [words['title'], names['design', 0, 0], about, '']

    worst = [0, 0]
    loads = sorted(k[1] for k in app if k[0] == 'load' and ('displacement', k[1], 0) in ansys)
    for load in loads:
        name = words['load'] % (load, names['load', load, 0])
        lines += ['', name, '=' * len(name)]

        mine, theirs = app['displacement', load, 0][0], ansys['displacement', load, 0][0]
        lines += ['', '%-58s%12s%12s%10s' % ('', words['app'], words['ansys'], words['diff']),
                  '%-58s%12s%12s%10s' % (words['largest'], number(mine, 4), number(theirs, 4), difference(mine, theirs, mine))]

        # the seats: the size of the displacement and of the tilt out of their components
        items = sorted(k[2] for k in app if k[0] == 'seat' and k[1] == load and k in ansys)
        rows = []
        for item in items:
            both = [data['seat', load, item] for data in (app, ansys)]
            rows.append([1000 * math.sqrt(sum(c * c for c in q[a:b])) for a, b in ((0, 3), (3, 5)) for q in both])
        top = [max(r[c] for r in rows) for c in (0, 2)]
        lines += ['', '%-58s%34s%34s' % (words['seats'], words['move'], words['tilt']),
                  '%-58s' % '' + ('%12s%12s%10s' % (words['app'], words['ansys'], words['diff'])) * 2]
        for item, r in zip(items, rows):
            lines.append('%-58s' % ('%2d) %s' % (item, names['place', 0, item])) + ''.join(
                '%12s%12s%10s' % (number(r[c], d), number(r[c + 1], d), difference(r[c], r[c + 1], top[c // 2]))
                for c, d in ((0, 2), (2, 4))))

        # the stress zone by zone
        zones = sorted(k[2] for k in app if k[0] == 'stress' and k[1] == load and k in ansys)
        lines += ['', '%-58s%12s%12s%10s%14s%14s' % (words['stress'], words['app'], words['ansys'], words['diff'],
                                                    words['allowed'], words['used'])]
        for zone in zones:
            (mine, allowed), theirs = app['stress', load, zone][:2], ansys['stress', load, zone][0]
            lines.append('%-58s%12s%12s%10s%14s%14s' % (names['zone', 0, zone], number(mine, 2), number(theirs, 2),
                         difference(mine, theirs, mine), number(allowed, 1), number(100 * theirs / allowed, 0)))
            if load == 2:
                worst[1] = max(worst[1], abs(theirs / mine - 1), key=abs)
        if load == 2:
            worst[0] = max(abs(r[1] / r[0] - 1) for r in rows if r[0] >= 0.02 * top[0])

        # the reactions hold the loads: the same size, the other way round
        lines += ['', '%-58s%12s%12s%10s' % (words['reaction'], words['app'], words['ansys'], words['diff'])]
        mine, theirs = app['reaction', load, 0], ansys['reaction', load, 0]
        for c, (axis, unit) in enumerate([(a, u) for u in ('N', 'Nm') for a in 'xyz']):
            size = 1 if c < 3 else 1000
            top = max(abs(v) for v in mine[3 * (c // 3):3 * (c // 3) + 3])
            word = words['force' if c < 3 else 'moment']
            lines.append('%-58s%12s%12s%10s' % ('%s %s [%s]' % (word, axis, unit), number(mine[c] / size, 1),
                         number(theirs[c] / size, 1), difference(mine[c], theirs[c], top)))

    lines += ['', ''] + words['route'][route] + words['notes']
    file = os.path.join('sonuc', 'karsilastirma_%s.txt' % route)
    with open(os.path.join(HOME, file), 'w', encoding='utf-8-sig', newline='\r\n') as out:
        out.write('\n'.join(line.rstrip() for line in lines) + '\n')
    if 2 in loads:
        shown = ['%' + number(100 * w, 1) if language == 'tr' else number(100 * w, 1) + ' %' for w in worst]
        print(words['worst'] % tuple(shown))
    print(words['end'] + file)


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    main(sys.argv[1])

# encoding: utf-8
"""tablo.py - puts the results of the app beside those of ANSYS, started by the .bat files.

It reads veri/uygulama.csv (the app) and sonuc/mapdl.csv or sonuc/workbench.csv (ANSYS) and writes
sonuc/karsilastirma_mapdl.txt or sonuc/karsilastirma_workbench.txt. The two files have the same rows:
the kind of the number, the load set, the seat or the zone, then up to six numbers.
For the heat it is veri/isi_uygulama.csv and sonuc/isil.csv or sonuc/isil_workbench.csv, for the housing with the
propeller shaft veri/pervane_uygulama.csv and sonuc/pervane.csv.
"""
import csv
import math
import os
import sys
import textwrap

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
        'heat': {
            'title': 'Gövdenin sıcaklığı ve ısıl şekil değiştirmesi: uygulamanın sonuçları ve ANSYS',
            'temperature': 'Sıcaklıklar [°C]',
            'mean': 'gövdenin ortalaması', 'most': 'gövdenin en sıcak yeri', 'least': 'gövdenin en soğuk yeri',
            'seats': 'Yuvaların ısıyla yer değiştirmesi, eğilmesi ve büyümesi',
            'grow': 'çapın büyümesi [µm]',
            'stress': 'En yüksek ısıl gerilme (von Mises) [MPa]', 'stress_row': 'keskin köşelerden uzakta',
            'film': 'Yağın ısı geçişi değişirse: ANSYS sıcaklıkları [°C]',
            'film_row': 'içeride ısı geçişi [W/(m²·K)]', 'low': 'düşük', 'page': 'uygulamadaki', 'high': 'yüksek',
            'other': 'Uygulama da bu üç değerle hesapladı. İki program arasındaki en büyük fark: %s °C.',
            'notes': ['Fark, ANSYS sonucunun uygulamanın sonucundan yüzde kaç büyük olduğunu gösterir.',
                      'Sütunundaki en büyük değerin yüzde 2\'sinden küçük değerler için fark yazılmaz (-).',
                      'Yağın ısı geçişi bir varsayımdır. Son üç sütun, sıcaklıkların ona ne kadar bağlı olduğunu gösterir.',
                      'Bu üç hesapta yalnız bu değer değişir. Yağın sıcaklığı ve rulmanların ısısı aynı kalır.'],
            'route': {
                'isil': ['Bu yol, uygulamanın ısı denklemlerini doğru çözdüğünü ve ısıyı doğru yere verdiğini sınar.',
                         'Isı geçişinin, rulmanların ısısının ve sade biçimin doğru olduğunu göstermez. Bunlar uygulamadan gelir.'],
                'isil_workbench': ['Biçim CATIA\'dan, ağ ANSYS\'ten gelir. Bu yol uygulamanın sade biçimini ve ağını da sınar.',
                                   'Isı geçişi ve rulmanların ısısı yine uygulamadan gelir. Bu yol onları sınamaz.']}},
        'shaft': {
            'title': 'Gövde, pervane mili ve dönen pervane: uygulamanın sonuçları ve ANSYS',
            'given': 'ANSYS\'E VERİLEN KUVVETLER',
            'teeth': 'Dişliden mile, anma torkunda: T = %s N·m, d = %s mm, α = %s°, β = %s°',
            'teeth_2': '  teğet F_t = 2·T/d = %s N, radyal F_r = F_t·tan α/cos β = %s N, eksenel F_a = F_t·tan β = %s N',
            'carrier': 'Mili bir planet taşıyıcı döndürür. Taşıyıcının planetleri simetriktir, mile yalnız tork gelir.',
            'propeller': 'pervaneden mile', 'over': 'tork katsayısı', 'nz': 'ağırlık katsayısı', 'thrust': 'itme [N]',
            'torque': 'tork [N·m]', 'moment': 'moment [N·m]',
            'force': 'Rulmanların gövdeye verdiği kuvvet [N]',
            'slope': 'Milin rulmandaki eğimi [mrad]', 'other': 'Milin yer değiştirmesi ve eğimi',
            'tip': 'pervanenin yeri, yana kayma [mm]', 'tip_tilt': 'pervanenin yeri, eğim [mrad]', 'drive': 'milin döndürüldüğü yer, eğim [mrad]',
            'housing': 'esneyen gövde', 'stress': 'En yüksek gerilme (von Mises) [MPa]',
            'critical': 'Kritik devir [d/dk]: mil bu devirde kendi titreşimiyle aynı hızda döner', 'rigid': 'rijit rulman', 'springs': 'esnek rulman',
            'forward': 'pervaneyle aynı yönde', 'backward': 'pervaneye ters yönde', 'none': 'yok', 'above': '> %s',
            'modes': 'Esneyen gövdede titreşim frekansları [Hz]', 'speed': 'devir [d/dk]', 'once': '1 × devir', 'blade': '%d × devir',
            'back': 'ters yönde', 'ahead': 'aynı yönde', 'unknown': 'Kanat sayısı bilinmiyor, bu yüzden kanat geçiş frekansı yazılmadı.',
            'bearings': 'Rulmanların rijitliği (ISO 16281:2025)', 'count': 'adet', 'ball': 'çap [mm]', 'length': 'boy [mm]', 'k': 'k [N/µm]',
            'notes': ['Rulman kuvvetlerini ANSYS kendisi bulur. Mil iki makaralı rulmanda durduğu için bu kuvvetler dengeden çıkar.',
                      'Bu yüzden milin ve gövdenin esnemesi kuvvetleri değiştirmez. Küçük fark, milin ve dişlinin kendi ağırlığıdır.',
                      'Esneme, eğimi ve kritik devri değiştirir. Sütunlar bunu adım adım gösterir. İlk ikisinde gövde serttir.',
                      'Uygulama eğimi rijit rulmanla ve yalnız eğilmeden bulur. ANSYS kesme kuvvetinin etkisini de katar, kısa ve kalın bir milde bu büyüktür.',
                      'Uygulama kritik devri esnek rulmanla ve sert gövdeyle bulur. Onu "esnek rulman" sütunuyla karşılaştır.',
                      'Pervanenin göbeği burada esnemez. Uygulama ise mili pervanenin ortasına kadar uzatır, bu onun kritik devrini düşürebilir.',
                      'Makaralı rulman yuvanın yüklü yarısına daha çok basar. Bu dağılımı uygulama verir, 1_MAPDL.bat da aynısını kullanır.',
                      'Kuvvetin büyüklüğünü ve yönünü ise ANSYS bulur.',
                      'Rulmanda boşluk ve ön yük yoktur. Bilyaların boyu, ölçüsü benzer bir makaralı rulmandan alınır.',
                      'Diğer millerin kütlesi modelde yoktur.',
                      'Bu tablo pervanenin havayla birlikte sallanmasını (whirl flutter) kapsamaz. Onun için hava kuvvetleri de gerekir.']},
        'shaft_worst': 'Limit yükte fark: rulman kuvveti en çok %s, gövdenin en yüksek gerilmesi %s.',
        'end': 'Tablo hazır: ', 'heat_worst': 'En büyük fark: sıcaklık %s, eğilme %s.',
        'worst': 'Limit yükte en büyük fark: yer değiştirme %s, gerilme %s.',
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
        'heat': {
            'title': 'Temperature and thermal deformation of the housing: the results of the app and of ANSYS',
            'temperature': 'Temperatures [°C]',
            'mean': 'mean of the housing', 'most': 'hottest place of the housing', 'least': 'coldest place of the housing',
            'seats': 'Displacement, tilt and growth of the seats from the heat',
            'grow': 'growth of the diameter [µm]',
            'stress': 'Highest thermal stress (von Mises) [MPa]', 'stress_row': 'away from sharp corners',
            'film': 'If the oil transfers less or more heat: temperatures of ANSYS [°C]',
            'film_row': 'heat transfer inside [W/(m²·K)]', 'low': 'low', 'page': 'as in the app', 'high': 'high',
            'other': 'The app calculated with these three values too. Largest difference between the two programs: %s °C.',
            'notes': ['The difference tells by how many per cent the result of ANSYS is larger than that of the app.',
                      'A value below 2 per cent of the largest in its column gets no difference (-).',
                      'The heat transfer of the oil is an assumption. The last three columns show how much the temperatures hang on it.',
                      'Only this value changes in the three runs. The oil temperature and the heat of the bearings stay.'],
            'route': {
                'isil': ['This way tests that the app solves the heat equations and puts the heat in the right place.',
                         'It does not show that the heat transfer, the heat of the bearings and the plain shape are right. They come from the app.'],
                'isil_workbench': ['The shape comes from CATIA and the mesh from ANSYS. So this way tests the plain shape and mesh of the app too.',
                                   'The heat transfer and the heat of the bearings still come from the app. This way does not test them.']}},
        'shaft': {
            'title': 'Housing, propeller shaft and turning propeller: the results of the app and of ANSYS',
            'given': 'FORCES GIVEN TO ANSYS',
            'teeth': 'From the gear to the shaft at the rated torque: T = %s N·m, d = %s mm, α = %s°, β = %s°',
            'teeth_2': '  tangential F_t = 2·T/d = %s N, radial F_r = F_t·tan α/cos β = %s N, axial F_a = F_t·tan β = %s N',
            'carrier': 'A planet carrier turns the shaft. Its planets are symmetric, so it gives the shaft a torque only.',
            'propeller': 'from the propeller to the shaft', 'over': 'torque factor', 'nz': 'weight factor', 'thrust': 'thrust [N]',
            'torque': 'torque [N·m]', 'moment': 'moment [N·m]',
            'force': 'Force of the bearings on the housing [N]',
            'slope': 'Slope of the shaft in the bearing [mrad]', 'other': 'Displacement and slope of the shaft',
            'tip': 'at the propeller, sideways [mm]', 'tip_tilt': 'at the propeller, slope [mrad]', 'drive': 'where the shaft is driven, slope [mrad]',
            'housing': 'real housing', 'stress': 'Highest stress (von Mises) [MPa]',
            'critical': 'Critical speed [rpm]: the shaft turns as fast as it vibrates by itself', 'rigid': 'rigid bearing', 'springs': 'real bearing',
            'forward': 'the way of the propeller', 'backward': 'against the propeller', 'none': 'none', 'above': '> %s',
            'modes': 'Frequencies of vibration in the real housing [Hz]', 'speed': 'speed [rpm]', 'once': '1 × speed', 'blade': '%d × speed',
            'back': 'against', 'ahead': 'with it', 'unknown': 'The number of blades is not known, so the blade passing frequency is left out.',
            'bearings': 'Stiffness of the bearings (ISO 16281:2025)', 'count': 'number', 'ball': 'diameter [mm]', 'length': 'length [mm]', 'k': 'k [N/µm]',
            'notes': ['ANSYS finds the forces of the bearings by itself. The shaft rests on two roller bearings, so they follow from the balance.',
                      'So the give of shaft and housing does not change them. The small difference is the weight of the shaft and its gear.',
                      'The give changes the slope and the critical speed. The columns show this step by step. In the first two the housing is stiff.',
                      'The app takes the slope from bending alone, on rigid bearings. ANSYS adds the effect of the shear force, which is large in a short thick shaft.',
                      'The app takes the critical speed with real bearings and a stiff housing. Compare it with the column "real bearing".',
                      'The hub of the propeller does not bend here. The app lets the shaft go on to the middle of the propeller, which can lower its critical speed.',
                      'A roller bearing presses more on the loaded half of its seat. The app gives this distribution, and 1_MAPDL.bat uses the same one.',
                      'The size and the direction of the force are a result of ANSYS.',
                      'The bearings have no clearance and no preload. The size of the balls is that of a similar roller bearing.',
                      'The masses of the other shafts are not in the model.',
                      'This table does not cover a propeller that swings with the air (whirl flutter). That needs the forces of the air too.']},
        'shaft_worst': 'Difference at the limit load: force of a bearing at most %s, highest stress of the housing %s.',
        'end': 'The table is ready: ', 'heat_worst': 'Largest difference: temperature %s, tilt %s.',
        'worst': 'Largest difference at the limit load: displacement %s, stress %s.',
    }}

HOME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


with open(os.path.join(HOME, 'veri', 'dil.txt')) as first:
    LANGUAGE = 'tr' if first.read().strip() == 'tr' else 'en'


def read(*path):
    """Rows of a file as {(kind, load, item): [numbers]}, and the names in the last column."""
    rows, names = {}, {}
    with open(os.path.join(HOME, *path), encoding='utf-8-sig', newline='') as file:
        for row in csv.DictReader(file):
            key = (row['kind'], int(row['load']), int(row['item']))
            rows[key] = [float(row[c]) for c in '1234567' if row.get(c)]
            names[key] = row.get('name') or ''
    return rows, names


def kind_of(route, model):
    """The lines under the title: what kind of comparison it is, and for another model what still comes from the app."""
    with open(os.path.join(HOME, 'veri', 'etiket.txt'), encoding='utf-8-sig') as file:
        words = dict(line.rstrip().split(';', 1) for line in file if ';' in line)
    if route == 'pervane' or len(model) > 3 and model[3]:      # shaft and bearings of ANSYS, or its mesh on the shape from CATIA
        return textwrap.wrap('%s. %s' % (words['own_model'], words[route]), 128)
    return [words['same_inputs'] + '.']


def number(value, digits):
    text = '%.*f' % (digits, value)
    return text.replace('.', ',') if LANGUAGE == 'tr' else text


def count(value):
    return '{:,}'.format(int(value)).replace(',', '.' if LANGUAGE == 'tr' else ',')


def difference(mine, theirs, largest):
    if abs(mine) < 0.02 * largest or mine == 0:
        return '-'
    value = 100 * (theirs / mine - 1)
    return ('+' if value > 0.005 else '') + number(value, 2 if abs(value) < 10 else 0).replace('-0,00', '0,00').replace('-0.00', '0.00')


def per_cent(share):
    return '%' + number(100 * share, 1) if LANGUAGE == 'tr' else number(100 * share, 1) + ' %'


def about(words, model):
    """What ANSYS solved: its version and the size of the mesh."""
    version = '20%d R%d' % divmod(round(10 * model[0]), 10)
    if len(model) < 4:
        return words['mapdl'] % (version, count(model[1]), count(model[2]))
    return words['workbench'] % (version, words['geometry'][int(model[3])], count(model[1]), count(model[2]))


def write(route, lines):
    file = os.path.join('sonuc', 'karsilastirma_%s.txt' % route)
    with open(os.path.join(HOME, file), 'w', encoding='utf-8-sig', newline='\r\n') as out:
        out.write('\n'.join(line.rstrip() for line in lines) + '\n')
    return file


def heat(route):
    words = WORDS[LANGUAGE]
    own = words['heat']
    app, names = read('veri', 'isi_uygulama.csv')
    ansys, _ = read('sonuc', route + '.csv')
    both = (app, ansys)
    lines = [own['title']] + kind_of(route, ansys['model', 0, 0]) + [names['design', 0, 0], about(words, ansys['model', 0, 0]), names['load', 1, 0], '']
    seats = sorted(k[2] for k in app if k[0] == 'place')
    heads = '%12s%12s%10s' % (words['app'], words['ansys'], words['diff'])
    seat = lambda i: '%2d) %s' % (i, names['place', 0, i])

    # the temperatures; a difference in per cent of the value in degrees Celsius
    lines += ['%-72s' % own['temperature'] + heads]
    places = [(own[w], ('heat', 1, 0), c) for c, w in enumerate(('mean', 'most', 'least'))]
    places += [(seat(i), ('warm', 1, i), 0) for i in seats]
    worst = [0, 0]
    for name, key, c in places:
        mine, theirs = (data[key][c] for data in both)
        lines.append('%-72s%12s%12s%10s' % (name, number(mine, 2), number(theirs, 2), difference(mine, theirs, abs(mine))))
        worst[0] = max(worst[0], abs(theirs / mine - 1))

    # the seats: the size of the displacement and of the tilt out of their components, and the growth
    rows = [[1000 * math.sqrt(sum(c * c for c in data['seat', 1, i][a:b])) for a, b in ((0, 3), (3, 5)) for data in both]
            + [1000 * data['grow', 1, i][0] for data in both] for i in seats]
    top = [max(abs(r[c]) for r in rows) for c in (0, 2, 4)]
    lines += ['', '%-72s%34s%34s%34s' % (own['seats'], words['move'], words['tilt'], own['grow']), '%-72s' % '' + heads * 3]
    for i, r in zip(seats, rows):
        lines.append('%-72s' % seat(i) + ''.join('%12s%12s%10s' % (number(r[c], d), number(r[c + 1], d), difference(r[c], r[c + 1], top[c // 2]))
                                                 for c, d in ((0, 2), (2, 4), (4, 2))))
        if r[2] >= 0.02 * top[1]:
            worst[1] = max(worst[1], abs(r[3] / r[2] - 1))

    (mine, allowed), theirs = app['hot', 1, 0][:2], ansys['hot', 1, 0][0]
    lines += ['', '%-72s' % own['stress'] + heads + '%14s%14s' % (words['allowed'], words['used']),
              '%-72s%12s%12s%10s%14s%14s' % (own['stress_row'], number(mine, 2), number(theirs, 2), difference(mine, theirs, mine),
                                             number(allowed, 1), number(100 * theirs / allowed, 0))]

    # less and more heat transfer of the oil
    if ('heat', 3, 0) in ansys:
        order = (2, 1, 3)
        lines += ['', '%-72s%14s%14s%14s' % (own['film'], own['low'], own['page'], own['high']),
                  '%-72s' % own['film_row'] + ''.join('%14s' % number(app['film', k, 0][0], 0) for k in order)]
        apart = 0
        for name, (kind, _, item), c in places:
            lines.append('%-72s' % name + ''.join('%14s' % number(ansys[kind, k, item][c], 1) for k in order))
            apart = max([apart] + [abs(ansys[kind, k, item][c] - app[kind, k, item][c]) for k in order])
        lines += [own['other'] % number(apart, 2)]

    lines += ['', ''] + own['route'][route] + own['notes']
    file = write(route, lines)
    print(words['heat_worst'] % tuple(per_cent(w) for w in worst))
    print(words['end'] + file)


def main(route):
    words = WORDS[LANGUAGE]
    app, names = read('veri', 'uygulama.csv')
    ansys, _ = read('sonuc', route + '.csv')
    lines = [words['title']] + kind_of(route, ansys['model', 0, 0]) + [names['design', 0, 0], about(words, ansys['model', 0, 0]), '']

    worst = [0, 0]
    loads = sorted(k[1] for k in app if k[0] == 'load' and ('displacement', k[1], 0) in ansys)
    for load in loads:
        name = words['load'] % (load, names['load', load, 0])
        lines += ['', name, '=' * len(name)]

        mine, theirs = app['displacement', load, 0][0], ansys['displacement', load, 0][0]
        lines += ['', '%-72s%12s%12s%10s' % ('', words['app'], words['ansys'], words['diff']),
                  '%-72s%12s%12s%10s' % (words['largest'], number(mine, 4), number(theirs, 4), difference(mine, theirs, mine))]

        # the seats: the size of the displacement and of the tilt out of their components
        items = sorted(k[2] for k in app if k[0] == 'seat' and k[1] == load and k in ansys)
        rows = []
        for item in items:
            both = [data['seat', load, item] for data in (app, ansys)]
            rows.append([1000 * math.sqrt(sum(c * c for c in q[a:b])) for a, b in ((0, 3), (3, 5)) for q in both])
        top = [max(r[c] for r in rows) for c in (0, 2)]
        lines += ['', '%-72s%34s%34s' % (words['seats'], words['move'], words['tilt']),
                  '%-72s' % '' + ('%12s%12s%10s' % (words['app'], words['ansys'], words['diff'])) * 2]
        for item, r in zip(items, rows):
            lines.append('%-72s' % ('%2d) %s' % (item, names['place', 0, item])) + ''.join(
                '%12s%12s%10s' % (number(r[c], d), number(r[c + 1], d), difference(r[c], r[c + 1], top[c // 2]))
                for c, d in ((0, 2), (2, 4))))

        # the stress zone by zone
        zones = sorted(k[2] for k in app if k[0] == 'stress' and k[1] == load and k in ansys)
        lines += ['', '%-72s%12s%12s%10s%14s%14s' % (words['stress'], words['app'], words['ansys'], words['diff'],
                                                    words['allowed'], words['used'])]
        for zone in zones:
            (mine, allowed), theirs = app['stress', load, zone][:2], ansys['stress', load, zone][0]
            lines.append('%-72s%12s%12s%10s%14s%14s' % (names['zone', 0, zone], number(mine, 2), number(theirs, 2),
                         difference(mine, theirs, mine), number(allowed, 1), number(100 * theirs / allowed, 0)))
            if load == 2:
                worst[1] = max(worst[1], abs(theirs / mine - 1), key=abs)
        if load == 2:
            worst[0] = max(abs(r[1] / r[0] - 1) for r in rows if r[0] >= 0.02 * top[0])

        # the reactions hold the loads: the same size, the other way round
        lines += ['', '%-72s%12s%12s%10s' % (words['reaction'], words['app'], words['ansys'], words['diff'])]
        mine, theirs = app['reaction', load, 0], ansys['reaction', load, 0]
        for c, (axis, unit) in enumerate([(a, u) for u in ('N', 'Nm') for a in 'xyz']):
            size = 1 if c < 3 else 1000
            top = max(abs(v) for v in mine[3 * (c // 3):3 * (c // 3) + 3])
            word = words['force' if c < 3 else 'moment']
            lines.append('%-72s%12s%12s%10s' % ('%s %s [%s]' % (word, axis, unit), number(mine[c] / size, 1),
                         number(theirs[c] / size, 1), difference(mine[c], theirs[c], top)))

    lines += ['', ''] + words['route'][route] + words['notes']
    file = write(route, lines)
    if 2 in loads:
        print(words['worst'] % tuple(per_cent(w) for w in worst))
    print(words['end'] + file)


def whirls(ansys, case, turn, mass):
    """The modes of one speed in which the propeller swings sideways: [(frequency, 1 with it, -1 against it, 0 to and fro)].

    A mode is a motion with two parts a quarter of a turn apart. The energy of the propeller tells how much of it goes
    sideways, the order of the two parts which way round it goes."""
    m, across, along = mass
    found = []
    for (kind, load, item), first in ansys.items():
        if kind != 'mode' or load != case or ('mode_2', load, item) not in ansys:
            continue
        second = ansys['mode_2', load, item]
        f = max(abs(first[0]), abs(second[0]))
        a, b = first[1:], second[1:]
        weight = (m, m, m, across, across, along)
        energy = [w * (p * p + q * q) for w, p, q in zip(weight, a, b)]
        sideways = energy[0] + energy[1] + energy[3] + energy[4]
        if f < 0.1 or sideways < 0.5 * sum(energy):
            continue
        round_ = 2 * (m * (a[0] * b[1] - a[1] * b[0]) + across * (a[3] * b[4] - a[4] * b[3])) / sideways
        found.append((f, 0 if abs(round_) < 0.05 else int(math.copysign(1, -round_ * turn))))
    return sorted(found)


def crossing(speeds, tones):
    """The speed [rpm] at which the shaft turns as fast as it vibrates, by a parabola between the speeds; None: no crossing."""
    gap = [60 * f - n if f else None for n, f in zip(speeds, tones)]
    for i in range(1, len(speeds)):
        if gap[i] is None or gap[i - 1] is None or gap[i] > 0:
            continue
        near = [j for j in range(max(0, i - 2), min(len(speeds), i + 2)) if gap[j] is not None][-3:]
        low, high = speeds[i - 1], speeds[i]
        for _ in range(60):
            x = (low + high) / 2
            y = 0
            for j in near:
                part = gap[j]
                for k in near:
                    part *= (x - speeds[k]) / (speeds[j] - speeds[k]) if k != j else 1
                y += part
            low, high = (x, high) if y > 0 else (low, x)
        return low
    return None


def propeller(route):
    words = WORDS[LANGUAGE]
    own = words['shaft']
    app, names = read('veri', 'pervane_uygulama.csv')
    housing, places = read('veri', 'uygulama.csv')
    ansys, _ = read('sonuc', route + '.csv')
    lines = [own['title']] + kind_of(route, ansys['model', 0, 0]) + [places['design', 0, 0], about(words, ansys['model', 0, 0]), '']
    size = lambda v: math.sqrt(sum(c * c for c in v))
    bearings = sorted(k[2] for k in app if k[0] == 'bearing')
    loads = sorted(k[1] for k in app if k[0] == 'load')
    cell = lambda v, digits: '%14s' % ('-' if v is None else number(v, digits))
    label = lambda i: '%2d) %s' % (i, names['bearing', 0, i])
    axial = {i: app['bearing', 0, i][4] == 1 for i in bearings}
    lines += [own['given'], '=' * len(own['given'])]
    teeth = sorted(k for k in app if k[0] == 'teeth')
    for key in teeth:
        T, d, alpha, beta, tangential, radial = app[key]
        lines += [own['teeth'] % (number(T, 1), number(d, 2), number(alpha, 2), number(beta, 2)),
                  own['teeth_2'] % (number(tangential, 0), number(radial, 0), number(tangential * math.tan(math.radians(beta)), 0))]
    if not teeth:
        lines.append(own['carrier'])
    lines += ['', '%-72s' % own['propeller'] + ''.join('%18s' % own[w] for w in ('over', 'nz', 'thrust', 'torque', 'moment'))]
    for load in loads:
        over, nz, thrust, torque, moment = app['load', load, 0]
        lines.append('%-72s' % names['load', load, 0] + ''.join('%18s' % number(v, digits) for v, digits in (
            (over, 2), (nz, 2), (thrust, 0), (torque / 1000, 1), (moment / 1000, 1))))

    worst, highest = 0, [0, 0]                        # of the forces; the highest stress of the app and of ANSYS
    for load in loads:
        name = words['load'] % (load, names['load', load, 0])
        lines += ['', '', name, '=' * len(name), '',
                  '%-72s%14s%14s%14s' % (own['force'], words['app'], words['ansys'], words['diff'])]
        forces = [(size(app['force', load, i]), size(ansys['bearing', 300 + load, i][:3])) for i in bearings]
        for i, (mine, theirs) in zip(bearings, forces):
            lines.append('%-72s' % label(i) + cell(mine, 0) + cell(theirs, 0) + '%14s' % difference(mine, theirs, mine))
            if load < 3 and mine:
                worst = max(worst, abs(theirs / mine - 1))

        lines += ['', '%-72s%14s%14s%14s%14s' % (own['slope'], words['app'], own['rigid'], own['springs'], own['housing'])]
        for i in bearings:
            if axial[i]:
                continue
            mine = app.get(('slope', load, i))
            lines.append('%-72s' % label(i) + cell(mine and 1000 * mine[0], 3)
                         + ''.join(cell(1000 * size(ansys['bearing', model + load, i][3:5]), 3) for model in (100, 200, 300)))
        lines += ['', '%-72s%14s%14s%14s%14s' % (own['other'], words['app'], own['rigid'], own['springs'], own['housing'])]
        for word, item, a, b, scale in (('tip', 1, 0, 2, 1), ('tip_tilt', 1, 3, 5, 1000), ('drive', 2, 3, 5, 1000)):
            lines.append('%-72s' % own[word] + cell(None, 0)
                         + ''.join(cell(scale * size(ansys['place', model + load, item][a:b]), 3) for model in (100, 200, 300)))

        lines += ['', '%-72s%14s%14s%14s%14s%14s' % (own['stress'], words['app'], words['ansys'], words['diff'], words['allowed'], words['used'])]
        for zone in sorted(k[2] for k in app if k[0] == 'peak' and k[1] == load):
            (mine, allowed), theirs = app['peak', load, zone], ansys['stress', load, zone][0]
            lines.append('%-72s' % places['zone', 0, zone] + cell(mine, 2) + cell(theirs, 2) + '%14s' % difference(mine, theirs, mine)
                         + cell(allowed, 1) + cell(100 * theirs / allowed, 0))
            if load < 3:
                highest = [max(highest[0], mine), max(highest[1], theirs)]

    # the turning shaft: where a frequency meets the speed, on rigid bearings, on the real ones and in the housing
    n, n_max, blades = (app['speed', 0, 0] + [None])[:3]
    turn, speeds = app['turn', 0, 0][0], app['speeds', 0, 0] + app['speeds', 0, 1]
    tones = {model: [whirls(ansys, 100 * model + j, turn, app['mass', 0, 0]) for j in range(1, len(speeds) + 1)] for model in (1, 2, 3)}
    lowest = lambda model, way: [next((f for f, w in found if w in (way, 0)), None) for found in tones[model]]
    lines += ['', '', own['critical'], '%-72s%14s%14s%14s%14s' % ('', words['app'], own['rigid'], own['springs'], own['housing'])]
    limit = own['above'] % number(speeds[-1], 0)
    kept = ['kind,load,item,1,name']                  # for the page of the app
    for word, way, c in (('forward', 1, 0), ('backward', -1, 1)):
        mine = app['critical', 0, 0][c]
        found = [crossing(speeds, lowest(model, way)) for model in (1, 2, 3)]
        kept.append('critical,3,%d,%s,"%s"' % (c + 1, 'Inf' if found[2] is None else '%.9g' % found[2], own[word]))
        lines.append('%-72s%14s' % (own[word], own['none'] if math.isinf(mine) or math.isnan(mine) else number(mine, 0))
                     + ''.join('%14s' % (limit if v is None else number(v, 0)) for v in found))
    heads = [own['once']] + ([own['blade'] % blades] if blades else [])
    lines += ['', own['modes'], '%14s' % own['speed'] + ''.join('%14s' % h for h in heads + [own['back'], own['ahead']] * 2)]
    for j, speed in enumerate(speeds):
        pairs = [[f for f, w in tones[3][j] if w in (way, 0)] for way in (-1, 1)]
        if speed == 0:                                # at standstill nothing tells the two apart
            pairs = [[f for f, _ in tones[3][j]][k::2] for k in (0, 1)]
        row = [speed / 60] + ([blades * speed / 60] if blades else [])
        row += [pairs[k][i] if i < len(pairs[k]) else None for i in (0, 1) for k in (0, 1)]
        lines.append('%14s' % number(speed, 0) + ''.join(cell(v, 1) for v in row))
    if not blades:
        lines.append(own['unknown'])

    lines += ['', '%-72s%14s%14s%14s%14s' % (own['bearings'], own['count'], own['ball'], own['length'], own['k'])]
    for i in bearings:
        found, d_w, l_w = app['bearing', 0, i][:3]
        lines.append('%-72s' % label(i) + cell(found, 0) + cell(d_w, 2) + cell(l_w or None, 2)
                     + cell(ansys['bearing', 200 + loads[-1], i][5] / 1000, 0))

    with open(os.path.join('sonuc', 'pervane_devir.csv'), 'w', encoding='utf-8') as f:
        f.write('\n'.join(kept) + '\n')
    lines += ['', ''] + [line for note in own['notes'] for line in textwrap.wrap(note, 128)]
    file = write(route, lines)
    print(words['shaft_worst'] % (per_cent(worst), per_cent(abs(highest[1] / highest[0] - 1))))
    print(words['end'] + file)


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    way = {'isil': heat, 'isil_workbench': heat, 'pervane': propeller}
    way.get(sys.argv[1], main)(sys.argv[1])

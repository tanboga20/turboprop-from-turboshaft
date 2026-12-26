# {{tool cad.ansys}}

## Ne işe yarar

ANSYS, parçaların gerilmesini hesaplayan yaygın bir programdır. Bu sayfa, gövdeyi ANSYS’te çözen hazır bir klasör yazar. Klasördeki dosyaya çift tıklarsın, gerisini o yapar. Sonunda ANSYS’in sonuçları uygulamanınkiyle yan yana bir tabloda durur.

Böylece gövdenin hesabını bağımsız bir programla sınamış olursun.

Paket yalnız gövdeyi kapsar. Miller, dişliler ve planet taşıyıcıları sonraki bir sürümde eklenecek.

## Ne zaman kullanılır

Gövdeyi {{tool cad.mounts}} sayfasında boyutlandırdıktan sonra kullan. CATIA gerekmez. Paketi yazmak için ANSYS de gerekmez: klasörü ANSYS olan bir bilgisayara taşıyabilirsin.

ANSYS 2023 R1 ya da daha yeni olmalı ve lisansı bulunmalı.

## Girdiler

| Alan, düğme ya da sütun | Ne yapar? |
| --- | --- |
| {{ui cadpages_go_design}} | Güncel bir tasarım yoksa görünür ve seni tasarımı hesaplayacağın sayfaya götürür. |
| {{ui ansyspack_tab_write}} | Paketin ne içerdiğini gösteren ve onu yazdıran sekmedir. |
| {{ui cadpages_folder}} | Paketin yazılacağı yerdir. |
| {{ui ui_out_choose}} | Bu yeri seçtirir. |
| {{ui ansyspack_write}} | Gövdeyi bir kez daha çözer ve klasörü yazar. |
| {{ui ansyspack_open}} | Yazılan son paketin klasörünü açar. |
| {{ui ansyspack_tab_results}} | ANSYS’in sonuçlarını gösteren sekmedir. |
| {{ui ansyspack_results}} | Paketin klasörünü seçtirir ve sonuçları okur. |
| {{ui ansyspack_results}} düğmesinin yanındaki iki liste | İlki kimin sonucunu göreceğini seçer: `1_MAPDL.bat` ya da `2_WORKBENCH.bat`. İkincisi yük durumunu seçer. |
| {{ui ansyspack_head_what}}, {{ui ansyspack_head_where}} | Neyin karşılaştırıldığını ve gövdenin neresi olduğunu söyler. |
| {{ui ansyspack_head_app}}, {{ui ansyspack_head_ansys}} | İki programın bulduğu değerlerdir. |
| {{ui ansyspack_head_diff}} | ANSYS sonucunun yüzde kaç büyük olduğunu gösterir. |
| {{ui ansyspack_head_allowed}} | O yerde izin verilen en yüksek gerilmedir. |
| {{ui cadpages_tab_guide}} | Bu sayfanın kısa kullanımını gösteren sekmedir. |

{{shot cad_ansys_page}}

## Adım adım

1. {{ui ui_out_choose}} düğmesiyle (1) bir klasör seç.
2. {{ui ansyspack_write}} düğmesine (2) bas. İş bir iki dakika sürebilir.
3. {{ui ansyspack_open}} düğmesine (3) bas ve `BENI_OKU.txt` dosyasını oku.
4. `1_MAPDL.bat` dosyasına çift tıkla. ANSYS gövdeyi pencere açmadan çözer.
5. Gövdeye ANSYS’te bakmak istersen `2_WORKBENCH.bat` dosyasına da çift tıkla. Projeyi kurar, çözer ve kaydeder.
6. Bu sayfada {{ui ansyspack_tab_results}} sekmesine geç, {{ui ansyspack_results}} düğmesine bas ve klasörü seç.

## Sonucu okumak

İki dosya iki ayrı şeyi sınar:

| Dosya | Neyi çözer? | Neyi sınar? |
| --- | --- | --- |
| `1_MAPDL.bat` | Uygulamanın kendi ağını | Uygulamanın denklemleri doğru çözüp çözmediğini |
| `2_WORKBENCH.bat` | CATIA’daki gövdeyi, montajın STEP dosyası varsa | Uygulamanın sadeleştirdiği biçimin yeterli olup olmadığını |

`1_MAPDL.bat` yer değiştirmeleri ve tepkileri aynı bulmalı. Gerilmeler birkaç yüzde ayrılabilir, çünkü iki program komşu elemanların gerilmesini farklı ortalar.

`2_WORKBENCH.bat` dosyasında farklar daha büyüktür. STEP dosyası varsa yeni bir ağ kurar. Bir yuvanın yükünü de yuvanın bütün çevresine yayar. Uygulama ise makaralı rulmanın yükünü yuvanın bastırılan yarısına verir. Bu yüzden ANSYS rulman göbeklerinde daha düşük bir gerilme bulabilir. Fark en çok burnun ucundaki halkada görülür. Orada uygulamanın değerini esas al.

M601E’nin CATIA’da çizilen gövdesi bir örnektir. Limit yükte kaburgalardaki en yüksek gerilme uygulamada 89,9 MPa, ANSYS’te 82,7 MPa çıktı. En büyük yer değiştirme uygulamada 0,217 mm, ANSYS’te 0,162 mm oldu.

Kırmızı bir değer izin verilen gerilmeyi aşar. Önce onun hangi yük durumunda ve nerede olduğuna bak.

Montajın STEP dosyasını {{tool cad.export}} sayfası yazar. Dosya varsa paket onu kendiliğinden alır.

## Örnek

CT7-9 tasarımını {{ref start_first}} bölümündeki gibi hesapla ve bu sayfayı aç. {{ui ansyspack_write}} düğmesine bas ve klasörü aç. ANSYS varsa `1_MAPDL.bat` dosyasını çalıştır. Bitince sonuc klasöründeki `karsilastirma_mapdl.txt` dosyasında yer değiştirmelerin farkı sıfıra yakın olmalı.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Pencere ANSYS’i bulamadığını yazıyor | Bu bilgisayarda ANSYS 2023 R1 ya da daha yenisi yoktur. | Klasörü ANSYS olan bir bilgisayara taşı. |
| Pencere lisans sorunu yazıyor | Lisans yoktur ya da lisansa ulaşılamıyordur. | ANSYS’in kendisini aç ve bir çözüm dene. |
| Düğüm sayısı sınırı aşılıyor | Ücretsiz öğrenci sürümü en çok 128.000 düğüm çözer. Gövdenin ağı çoğu zaman daha büyüktür. | Tam lisanslı bir ANSYS kullan. CATIA’daki gövdeyi daha seyrek bir ağla da çözebilirsin. Bunun için betik klasöründeki `kur.py` dosyasında SIZES satırının ilk sayısını 15 yap. |

- Gövde, motora bağlandığı kenarda sabit tutulur. Cıvatalar ve contalar modelde yoktur.
- Gövdenin kendi ağırlığı ve sıcaklık farkları yük olarak verilmez.
- Tasarım değişirse paketi yeniden yaz.

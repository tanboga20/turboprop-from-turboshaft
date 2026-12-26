# {{tool cad.link}}

## Ne işe yarar

Bu sayfa uygulamanın CATIA ile bağını kontrol eder. Son işte ne kurulduğunu ve karşılaştırmanın ne çıktığını da tek yerde gösterir.

## Ne zaman kullanılır

CATIA ile ilk kez çalışmadan önce kullan. Bağlantı burada kuruluyorsa diğer CATIA sayfalarında da kurulur.

Bir iş yarıda kaldığında da önce buraya bak. Hangi betiğin nerede durduğu burada yazar. Başka bir bilgisayarda çalıştırdığın bir işi de bu sayfadan okuyabilirsin.

## Girdiler

| Alan, düğme ya da sütun | Ne yapar? |
| --- | --- |
| {{ui cadpages_go_design}} | Güncel bir tasarım yoksa görünür ve seni tasarımı hesaplayacağın sayfaya götürür. |
| {{ui cadrun_tab_link}} | Bağlantının durumunu gösteren sekmedir. |
| {{ui cadpages_check}} | CATIA’nın açık olup olmadığına ve yanıt verip vermediğine bakar. |
| {{ui cadpages_compare}} | Başka bir bilgisayarda kurulmuş bir işi okur ve tasarımla karşılaştırır. |
| {{ui cadpages_folder}} | Yeni işlerin yazılacağı yerdir. |
| {{ui ui_out_choose}} | Bu yeri seçtirir. |
| {{ui cadpages_open_folder}} | Son işin klasörünü açar. |
| {{ui cadrun_tab_job}} | Parçaların, montajın ve yazılan dosyaların sonucunu tek tabloda toplar. |
| {{ui cadrun_tab_runs}} | Bu işte çalışan her betiği bir satırda gösterir. |
| {{ui cadrun_col_when}} | Betiğin ne zaman çalıştığını yazar. |
| {{ui cadrun_col_script}} | Betiğin adıdır. |
| {{ui cadrun_col_result}} | Betiğin düzgün bitip bitmediğini söyler. |
| {{ui cadrun_col_seconds}} | Betiğin kaç saniye sürdüğünü gösterir. |
| {{ui cadrun_col_step}} | Yarıda kalan bir betiğin hangi adımda durduğunu söyler. |
| {{ui cadpages_tab_guide}} | Bu sayfanın kısa kullanımını gösteren sekmedir. |

{{shot cad_link_page}}

## Adım adım

1. CATIA V5’i normal kullanıcıyla aç. Uygulama onu başlatmaz, açık olana bağlanır.
2. {{ui cadpages_check}} düğmesine (1) bas. Pencerenin en altındaki CATIA düğmesi de aynı işi yapar.
3. Düğmenin yanındaki yazıyı oku. Bağlantı yoksa ne yapacağını orada görürsün.
4. Parçaları {{tool cad.parts}}, bütün kutuyu {{tool cad.assembly}} sayfasında kur.
5. {{ui cadrun_tab_job}} sekmesine geç ve kırmızı bir satır olup olmadığına bak.

### Başka bir bilgisayardaki işi okumak

1. Betikleri çalıştırdığın iş klasörünü bütünüyle bu bilgisayara kopyala.
2. {{ui cadpages_compare}} düğmesine (2) bas.
3. Klasördeki `job.json` dosyasını seç.

## Sonucu okumak

Kontrol sonunda dört durumdan biri çıkar:

| Durum | Anlamı | Ne yapmalısın? |
| --- | --- | --- |
| Bağlı | CATIA açık ve yanıt veriyor. | Diğer CATIA sayfalarına geç. |
| Açık değil | CATIA çalışmıyor. | CATIA’yı aç ve yeniden kontrol et. |
| Yanıt vermiyor | CATIA meşgul ya da bir penceresi açık kalmış. | Pencereyi kapat, süren komutun bitmesini bekle. |
| Betikler çalışmıyor | Windows bu bilgisayarda betiklere izin vermiyor. | Bilgisayarın yöneticisinden Windows Script Host’u açmasını iste. |

{{ui cadrun_tab_runs}} sekmesinde sonuçlar şöyle okunur:

| Sonuç | Anlamı |
| --- | --- |
| {{ui cadrun_run_ok}} | Betik işini tamamladı. |
| {{ui cadrun_run_script_error}} | CATIA bir adımı yapamadı. Son sütun adımı gösterir. |
| {{ui cadrun_run_timeout}} | Betik kendisine tanınan sürede bitmedi. Çoğu zaman bir pencere yanıt bekler. |
| {{ui cadrun_run_no_catia}} | CATIA o anda açık değildi. |
| {{ui cadrun_run_no_cscript}} | Windows betiği başlatamadı. |

## Örnek

CT7-9 tasarımını {{ref start_first}} bölümündeki gibi hesapla. CATIA’yı kapat, bu sayfayı aç ve {{ui cadpages_check}} düğmesine bas. Sayfa CATIA’nın açık olmadığını söyler. Şimdi CATIA’yı aç ve düğmeye yeniden bas. Yazı değişir ve CATIA’nın sürümünü gösterir.

Henüz bir iş başlatmadıysan {{ui cadrun_tab_job}} sekmesi boştur. İlk parçalar kurulunca dolar.

## Sınırlar ve sık sorunlar

- CATIA’yı yönetici olarak açma. Windows o zaman uygulamanın ona ulaşmasına izin vermez.
- Uygulama CATIA V5 R19 ile denendi. Başka bir sürümde önce tek bir parça kurup sonucuna bak.
- CATIA açılırken bir süre yanıt vermez. Açılması bitince yeniden kontrol et.
- İş sırasında CATIA geçici bir klasörde çalışır, çünkü her klasör yolunu kabul etmez. Dosyalar iş bitince senin klasörüne kopyalanır.
- Uygulamayı kapatırsan {{ui cadrun_tab_job}} sekmesi boşalır. Dosyaların klasöründe kalır.

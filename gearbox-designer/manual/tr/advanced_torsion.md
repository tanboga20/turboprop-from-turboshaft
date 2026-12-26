# {{tool advanced.torsion}}

## Ne işe yarar

Motorun türbini, dişliler ve pervane uzun bir hat oluşturur. Bu hattın milleri ve dişleri birer yay gibi esner. Hat düzenli olarak itilirse burularak ileri geri sallanabilir.

İtmenin temposu hattın kendi temposuna denk gelirse sallanma çok büyür. Buna rezonans denir ve milleri yorar. Bu sayfa hattın kendi frekanslarını bulur ve itmelerden yeterince uzak olup olmadığını söyler. Türbinin aniden durduğu durumu da hesaplar.

## Ne zaman kullanılır

- Düzeni, milleri ve pervaneyi seçtikten sonra kullan.
- Pervanenin pal sayısını, pervane devrini ya da bir milin çapını değiştirdiğinde yeniden kullan.
- Motorun ani duruşunda pervane milinin dayanıp dayanmadığını görmek için kullan.

Bu hesap gövdenin titreşimi değildir. Gövdenin frekansları {{tool advanced.housingfea}} sayfasındadır. Bir milin eğilerek titremesi için de {{tool calc.shaft}} sayfasını kullan.

## Girdiler

{{inputs advanced.torsion}}

### Tasarımdan gelen değerler

{{ui page_from_design}} düğmesi bütün hattı iki tabloya yazar. {{ui torsion_in_rotors}} tablosunda dönen parçalar vardır. {{ui torsion_in_links}} tablosunda onları birleştiren miller ve diş kavramaları vardır.

Tasarım motorun içini bilmez. Türbinin ataleti ve giriş hattının rijitliği bu yüzden boş gelebilir. İkisini de motorun üreticisinden iste. {{ui torsion_in_torsion_engine}} listesinde o zaman {{ui choice_torsion_engine_own}} seçeneği durmalıdır.

Pervanenin ataleti hattın en büyük ataletidir. Pervanenin veri sayfasında yazar. Bu değer olmadan hiçbir frekans bulunamaz.

### Atalet ve rijitlik

Atalet, bir parçayı hızlandırmanın ne kadar zor olduğudur. Rijitlik, bir mili burmanın ne kadar zor olduğudur. Ağır ve yumuşak bir hat yavaş sallanır. Hafif ve sert bir hat hızlı sallanır.

## Adım adım

1. {{ui page_from_design}} düğmesine bas ve hattı al.
2. Boş gelen hücreleri motorun ve pervanenin belgelerinden doldur.
3. Motorun sürekli çalıştığı devir aralığını gir.
4. {{ui page_compute}} düğmesine bas.
5. Rezonansa uzaklığı oku. Sonra Campbell diyagramına bak.
6. Ani duruş ve ani tork artışı kontrollerini oku.
7. Bir kontrol uygun değilse uyarıda adı geçen mili değiştir ve yeniden hesapla.

{{shot advanced_torsion_page}}

## Sonucu okumak

| Kontrol | Ne sorar? | Uygun değilse ne yapmalısın? |
| --- | --- | --- |
| {{ui torsion_check_resonance}} | Hat, sürekli çalışmada rezonansa girer mi? | Uyarıda yazan milin boyunu ya da çapını değiştir. |
| {{ui torsion_check_stop_torque}} | Türbin sıkışırsa pervane mili bozulur mu? | Mili kalınlaştır. Duruş süresi bir varsayımsa gerçek süreyi motorun üreticisinden iste. |
| {{ui torsion_check_step_factor}} | Motorun torku birden artarsa hat ne kadar zorlanır? | Torkun daha yavaş yükselmesini iste. |

Campbell diyagramında yatay çizgiler hattın kendi frekanslarıdır. Eğik çizgiler devirle hızlanan itmelerdir. İki çizginin kesiştiği devirde rezonans olur. Kesişme, gri şeridin dışındaysa kutu o devirden yalnız kısa süre geçer.

Pal sayısı güçlü bir araçtır. Pervane hattı her pal geçişinde iter. Pal sayısı değişince bu itmenin frekansı da değişir ve rezonans başka bir devire kayar. Uçak için pervane henüz seçilmediyse mili kalınlaştırmadan önce bunu dene.

Mil değiştirirken bir şeyi unutma. Kalın bir mil frekansı yükseltir, ince bir mil düşürür. İnce milin torku taşıyıp taşımadığını {{tool calc.shaft}} sayfasında yeniden kontrol et.

### Formüller

{{panel advanced.torsion formulas}}

## Örnek

Örnek dişli kutusunun hattını tasarımdan alalım. Türbin {{value line.in.n1_rpm}} ile döner ve pervanenin {{value line.in.blades}} palı vardır.

{{results advanced.torsion line headline}}

{{results advanced.torsion line checks}}

{{drawing advanced.torsion line 1}}

Diyagramda gri şeridin içine bak. Yatay bir çizgi renkli bir kutudan geçiyorsa hat o devirde uzun süre çalışmamalıdır.

Ana sonucun altındaki yazı en yakın uyarmayı adıyla söyler. Ne deneyeceğin buna bağlıdır:

- Uyarma pervaneden geliyorsa pal sayısını bir artır ve yeniden hesapla. Hattın kendi frekansları değişmez, çünkü miller aynıdır. Yalnız pervanenin itmesi başka bir frekansa kayar.
- Uyarma türbinden geliyorsa pal sayısını değiştirmek işe yaramaz. {{ui torsion_in_links}} tablosunda bir milin {{ui torsion_col_k}} değerini değiştir ve yeniden hesapla. Bu kez hattın kendi frekansları kayar.

Her denemeden sonra uzaklığın büyüyüp büyümediğine bak.

## Sınırlar ve sık sorunlar

{{panel advanced.torsion scope}}

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Hiçbir frekans bulunamadı | Pervanenin ya da türbinin ataleti eksiktir. | {{ui torsion_in_rotors}} tablosunda boş hücreyi doldur. |
| Hattın tek parça olmadığı yazıyor | Bir rotor hiçbir bağa bağlı değildir. | {{ui torsion_in_links}} tablosuna eksik bağı ekle. |
| Bir kontrol değerlendirilemedi | Devir aralığı ya da duruş süresi boştur. | Değeri motorun belgesinden gir ya da üreticiden iste. |

# {{tool design.compare}}

## Ne işe yarar

Bu sayfa iki hesabı yan yana koyar ve sonucun neden değiştiğini anlatır. Değişen girdiden başlar, adım adım yeni kütleye kadar gider.

Bir girdiyi değiştirince kütlenin arttığını zaten görürsün. Önemli olan, arada ne olduğudur. Yük mü büyüdü, bir kontrol mü sınırı aştı, yoksa başka bir düzen mi seçildi? Bu sayfa bunları ayırır.

## Ne zaman kullanılır

- Yeni sonuç seni şaşırttığında kullan.
- Bir değişikliğin kaç kilograma mal olduğunu birine anlatırken kullan.
- Birden çok girdiyi birlikte değiştirdiysen kullan. Sayfa her birinin payını ayrı ayrı bulabilir.

Bu sayfaya {{tool design.result}} sayfasındaki {{ui comparepage_line_button}} düğmesiyle de gelirsin. O düğme son hesabı bir öncekiyle karşılaştırır.

{{tool design.audit}} sayfasındaki {{ui audit_gear_try}} düğmesi de seni buraya getirir. O zaman üstte bir tablo durur. Tabloda iki tasarımın kütlesi, koşulları ve dişli gövdelerinin titreşimi yan yanadır. Üstündeki cümle bütün koşulların hâlâ sağlanıp sağlanmadığını söyler. {{ui comparepage_trial_keep}} düğmesi yeni tasarımı geçerli yapar. Fikrini değiştirirsen {{ui comparepage_trial_return}} düğmesi eskisini kontrolleriyle geri getirir. Bu düğme, girdileri değiştirmediğin sürece durur. {{ui comparepage_trial_back}} düğmesi baştan eskisini bırakır.

## Girdiler

**{{ui comparepage_old}} ve {{ui comparepage_new}}.** Geçmişteki hesapların listeleridir. Başta son iki hesap seçilidir. Satırı numarasından, saatinden ve kütlesinden tanırsın. Aradaki düğme ikisinin yerini değiştirir.

Hangisinin eski olduğu yalnız anlatımın yönünü değiştirir. “Kütle arttı” cümlesi yer değiştirince “kütle azaldı” olur.

## Adım adım

1. {{tool design.engine}} sayfasında tek bir girdiyi değiştir ve yeniden hesapla. Birkaçını birden değiştirirsen nedeni ayırmak zorlaşır.
2. Bu sayfayı aç. Listelerde doğru iki hesabın durduğunu kontrol et.
3. {{ui comparepage_compare}} düğmesine bas. Hesaplardan biri önceki bir oturumda yapıldıysa uygulama önce onu yeniden hesaplar. Süreyi düğmenin yanında yazar.
4. Üstteki sonuç cümlesini oku. Altındaki kutular girdiden sonuca giden yolu gösterir.
5. {{ui comparepage_steps}} başlığının altındaki soruları sırayla oku. Her yanıt bir öncekinin üstüne kurulur.
6. Birkaç girdi değiştiyse {{ui comparepage_share}} düğmesine bas. Uygulama her girdiyi tek başına değiştirip yeniden arar. {{ui comparepage_cancel}} düğmesiyle yarıda kesebilirsin.

{{shot design_compare_page}}

## Sonucu okumak

En çok şey söyleyen soru, eski tasarımın yeni koşullara uyup uymadığıdır:

- **Uymuyorsa** değişiklik zorunludur. Sayfa hangi kontrolün sınırı aştığını yazar. Kütleyi geri kazanmak için o kontrole bak.
- **Uyuyorsa** eski tasarımı da kullanabilirdin. Uygulama yeni koşullarda ondan daha iyisini bulmuştur.

Her yanıtın altında, uygulamanın bunu nasıl anladığı yazar. Bir kısmı iki sonucun yan yana konmasıyla, bir kısmı eski tasarımın yeni koşullarda yeniden hesaplanmasıyla bulunur.

Aşağıdaki tablolar aynı şeyi sayılarla gösterir:

| Tablo | Ne ararsın? |
| --- | --- |
| {{ui diff_table_inputs}} | Beklemediğin bir girdi de değişmiş mi? |
| {{ui diff_table_loads}} | Tork mu, devir mi değişti? |
| {{ui diff_table_design}} | Dişler mi büyüdü, yalnız genişlik mi? |
| {{ui diff_table_masses}} | Kütle farkı hangi parçadan geliyor? |
| {{ui diff_table_checks}} | Yeni tasarım hangi sınıra yakın? |
| {{ui diff_table_candidates}} | Düzenlerin sırası değişti mi? |

Payların toplamı kütle farkına tam eşit çıkmayabilir. İki girdi birlikte, tek başlarına yaptıklarından farklı bir etki yapabilir.

## Örnek

Örnek dişli kutusunda {{param SH_min}} değeri {{value study.in.SH_min}} iken kütle {{value study.mass}} çıkar. Bu sınırı {{value safer.in.SH_min}} yapıp yeniden hesaplayalım. Yeni kütle {{value safer.mass}} olur.

Motor değişmedi, bu yüzden dişlilere gelen yük aynıdır. Değişen, diş yüzeyinden istediğin güvenliktir. Sayfada eski tasarımın yeni sınıra uyup uymadığını oku. Sonra {{ui diff_table_masses}} tablosunda farkın hangi parçalardan geldiğine bak.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Listelerde yazı var, düğme kapalı | Geçmişte en az iki hesap yoktur ya da iki listede aynı hesap seçilidir. | Bir girdiyi değiştirip yeniden hesapla ya da başka bir hesap seç. |
| Yeniden yapılan hesap kayıttan farklı çıktı | Uygulama o hesaptan sonra güncellenmiştir. | Karşılaştırma bugünkü sonucu kullanır. Eski raporunu da yenile. |
| Nedenlerin bir kısmı eksik | Yeniden hesaplamayı yarıda durdurdun. | {{ui comparepage_compare}} düğmesine bir kez daha bas. |

- Sayfa yalnız geçmişteki hesapları karşılaştırır. Sildiğin bir hesap burada görünmez.
- Karşılaştırma açık tasarımını ve girdilerini değiştirmez. Tek istisna, bir denemenin sonunda {{ui comparepage_trial_keep}} düğmesine basmandır.

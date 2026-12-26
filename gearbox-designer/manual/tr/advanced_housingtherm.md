# {{tool advanced.housingtherm}}

## Ne işe yarar

Dişli kutusu çalışırken ısınır. Gövdenin rulmanlara yakın yerleri sıcak, hava alan yüzleri daha serindir. Her yer aynı ölçüde genleşmez, bu yüzden gövde biraz çarpılır.

Çarpılan gövdede miller artık birbirine paralel durmaz. Bu sayfa gövdenin sıcaklığını nokta nokta hesaplar. Sonra millerin ne kadar eğildiğini ve bunun dişlere zarar verip vermediğini söyler.

## Ne zaman kullanılır

- Yağlamayı ve ısıyı hesapladıktan sonra kullan.
- Kutunun bir yanı motora yakın ve sıcak, öteki yanı hava akımında ise kullan.
- Gövdeyi inceltmek istediğinde, ince duvarın ısıyı ne kadar kötü dağıttığını görmek için kullan.

Rulmanların ve dişlerin ısınınca değişen boşluğu için önce {{tool calc.thermal}} sayfasını kullan. O sayfa basit ve hızlıdır, bütün gövdeyi tek sıcaklıkta sayar.

## Girdiler

{{inputs advanced.housingtherm}}

### Tasarımdan gelen değerler

{{ui page_from_design}} düğmesi gövdenin ölçülerini, yuvalarını, bütün duvar kalınlıklarını ve kaburgalarını getirir. Her rulmanın ürettiği ısı da birlikte gelir. Bu ısı, azami sürekli güçte uzun süre çalışan bir kutunun ısısıdır.

### Sonucu en çok değiştiren girdiler

- **{{ui housingtherm_in_Tin_C}}:** Kutunun içinde savrulan yağın sıcaklığıdır. Değeri elle giriyorsan {{tool calc.thermal}} sayfasından al.
- **{{ui housingtherm_in_Tair_C}}:** Motor kaportasının içindeki havanın sıcaklığıdır, dışarıdaki havanın değil. Kaportanın içi daha sıcaktır.
- **{{ui housingtherm_in_hin}}, {{ui housingtherm_in_hout}}:** Isının yağdan gövdeye ve gövdeden havaya ne kadar kolay geçtiğini anlatır. İkisi de tam bilinmez. Bir düşük, bir yüksek değer dene.

## Adım adım

1. {{ui page_from_design}} düğmesine bas ve gövdeyi al.
2. Yağın ve havanın sıcaklığını kendi uçağına göre yaz.
3. {{ui page_compute}} düğmesine bas.
4. Ana sonucu oku. Eğilme için ayrılan payın ne kadarının kullanıldığını söyler.
5. İlk çizimde en sıcak ve en soğuk yeri bul.
6. En soğuk ve en sıcak hava için hesabı yinele. Kötü olan sonucu kullan.

{{shot advanced_housingtherm_page}}

## Sonucu okumak

Ana sonuç bir yüzdedir. Yüz değerini aşarsa dişler, boyutlandırılırken düşünülenden daha eğik çalışır. Yük dişin bir ucunda toplanır.

| Kontrol | Ne sorar? | Uygun değilse ne yapmalısın? |
| --- | --- | --- |
| {{ui housingtherm_check_tilt}} | Miller paralel kalıyor mu? | Sıcak yuvaya daha çok yağ ver. |
| {{ui housingtherm_check_stress}} | Sıcaklık farkı gövdeyi zorluyor mu? | Ani kalınlık değişimlerini yumuşat, duvarı kalınlaştır. |
| {{ui housingtherm_check_heat_balance}} | Giren ısı çıkan ısıya eşit mi? | Isı geçişi değerlerini kontrol et. |
| {{ui housingtherm_check_mesh_convergence}} | Ağ yeterince ince mi? | {{ui housingtherm_in_h_mm}} değerini küçült. |

Gövdenin sıcak olması kendi başına kötü değildir. Her yeri aynı sıcaklıktaysa yalnız büyür ve miller paralel kalır. Asıl sorun, bir yerin ötekinden sıcak olmasıdır. Bu yüzden önce farkı küçült, sonra ortalamayı düşün.

İkinci çizim, ayrıntılı hesabı basit bağıntıyla karşılaştırır. Çubuklar yakınsa sonraki denemelerde basit hesap sana yeter.

### Formüller

{{panel advanced.housingtherm formulas}}

## Örnek

Örnek dişli kutusunun gövdesini tasarımdan alalım. Yağın sıcaklığı {{value warm.in.Tin_C}}, havanın sıcaklığı {{value warm.in.Tair_C}}.

{{results advanced.housingtherm warm headline}}

{{results advanced.housingtherm warm checks}}

{{drawing advanced.housingtherm warm 1}}

Aynı uçak çok soğuk havada da uçar. {{ui housingtherm_in_Tair_C}} alanına {{value cold.in.Tair_C}} yazalım:

{{results advanced.housingtherm cold headline}}

İki yüzdeyi karşılaştır. Hava soğuyunca gövdenin dışı soğur ama içindeki yağ sıcak kalır. Aradaki fark büyüdüğü için eğilme de değişir. Rapora iki durumu da yaz ve kötü olana göre karar ver.

## Sınırlar ve sık sorunlar

{{panel advanced.housingtherm scope}}

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Bir yuvanın ısısının eksik olduğu yazıyor | O rulmanın kaybı tasarımdan gelmemiştir. | Isıyı gir. Rulman gövdeye ısı vermiyorsa sıfır yaz. |
| Gövde elemanlara bölünemedi | Bir yuva dış hattan taşar ya da iki yuva iç içe girer. | {{ui page_from_design}} düğmesiyle değerleri yeniden al. |
| Eğilme hesaplanmadı | Kutuda iki ayrı mili birleştiren bir dişli çifti yoktur. | Bir şey yapma. Yalnız sıcaklıkları ve gerilmeyi oku. |

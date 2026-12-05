# Fabrika – ayrı üretim hatları

Bu klasör oyun1'in parçası değildir. Her fikir veya oyun için VPS'te ayrı bir Linux kullanıcısı ("hat") açan araçları içerir. oyun1 ajanı bu klasöre dokunmaz.

## Yeni hat açma
```bash
sudo bash yeni-hat.sh <hat-adı> <şablon>
```
Şablonlar `sablonlar/` altında. Şu an var olan: `fikir` (oyun fikri üretme ve puanlama hattı).

Her hat:
- Kendi kullanıcısı ve klasörü (`/home/<hat-adı>/hat`) ile gelir; diğer hatların dosyalarını göremez.
- Şifresi ve SSH girişi yoktur; dev kullanıcısından `sudo -iu <hat-adı>` ile girilir.
- Kendi Claude Code kurulumuna sahiptir. Kullanım limiti aynı Claude hesabını paylaşır.

## Plan
1. oyun1 yayınlanana kadar devam eder (hat 1).
2. `fikir` hattı boşta fikir üretir ve puanlar (az limit harcar).
3. oyun1 yayınlanınca ortak iskelet `oyun` şablonu olarak buraya çıkarılır; en yüksek puanlı fikir 2. oyun hattı olarak açılır.

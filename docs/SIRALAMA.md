# Dünya Sıralaması Kurulumu (isteğe bağlı)

Oyun her zaman **yerel** sıralamayı tutar (cihazdaki en iyi 100 run). **Dünya** sekmesi için ücretsiz bir
[Supabase](https://supabase.com) projesi yeterli; sunucu kodu yazmak gerekmez. Ayar boşken Dünya sekmesi
"kapalı" yazar, oyunun geri kalanı etkilenmez.

## 1. Proje oluştur
1. supabase.com → yeni proje (ücretsiz plan).
2. **Project Settings → API**: `Project URL` ve `anon public` anahtarını kopyala.

## 2. Tabloyu oluştur
**SQL Editor**'de çalıştır:

```sql
create table public.scores (
  id      bigint generated always as identity primary key,
  name    text    not null check (char_length(name) between 1 and 18),
  "char"  text    not null check (char_length("char") <= 24),
  danger  int     not null check (danger between 0 and 5),
  wave    int     not null check (wave between 1 and 1000),
  kills   int     not null check (kills between 0 and 10000000),
  bosses  int     not null check (bosses between 0 and 1000),
  score   bigint  not null check (score between 0 and 2000000000),
  time    bigint  not null,
  ver     text,
  created_at timestamptz not null default now()
);
create index scores_score_idx on public.scores (score desc);
create index scores_char_idx on public.scores ("char", score desc);

-- Herkes okuyabilir ve skor ekleyebilir; kimse silemez/değiştiremez.
alter table public.scores enable row level security;
create policy "skorlari herkes okur" on public.scores for select to anon using (true);
create policy "skor eklenir" on public.scores for insert to anon with check (true);
```

## 3. Oyuna bağla
`data/online/leaderboard.cfg`:

```ini
[supabase]
url="https://PROJE_KODU.supabase.co"
key="anon public anahtarı"
```

Commit + push → CI yeni Web/APK sürümünü üretir. `anon` anahtarı herkese açık olacak şekilde tasarlanmıştır
(yalnızca yukarıdaki RLS kurallarının izin verdiğini yapabilir); **service_role** anahtarını asla koyma.

## Notlar
- Skor formülü: `(dalga × 1000 + öldürme + boss × 2500 + 20 sonrası her dalga × 2000) × (1 + 0,25 × (tehlike − 1))`.
- Gönderilemeyen skorlar cihazda kuyrukta bekler (`online_pending`), sıralama ekranı açılınca yeniden denenir.
- Skorlar istemciden gönderildiği için hileye kapalı değildir; ciddi bir rekabet için ileride sunucu tarafı doğrulama
  (ör. Supabase Edge Function ile run özetinin kontrolü) eklenebilir.
- Web sürümü (GitHub Pages) Supabase'e doğrudan erişebilir (CORS açık).
